# Processing Data Stream Using Spark Streaming

Once we have a streaming DataFrame connected to a source, we need to transform it, aggregate it, and write the results somewhere useful. The good news: most of what we already know about Spark DataFrames applies directly. The differences are around stateful operations, output sinks, and fault tolerance.

## Stateless Transformations

Any transformation that processes each row independently — without needing to remember anything from previous rows — is **stateless**. These work identically to their batch counterparts.

```scala
import org.apache.spark.sql.functions._

// Filter, project, and derive new columns
val processed = streamDF
  .filter(col("amount") > 0)
  .select(
    col("order_id"),
    col("customer_id"),
    col("amount"),
    col("order_time"),
    (col("amount") * 0.08).as("tax"),
    upper(col("customer_id")).as("customer_id_upper")
  )
  .withColumn("processing_time", current_timestamp())
```

Other common stateless operations: `map`, `flatMap`, `select`, `withColumn`, `drop`, `filter`, `where`, `explode`, `selectExpr`, and UDFs.

Stateless transformations are cheap — no state store, no memory accumulation, and they support all three output modes.

## Aggregations

**Aggregations** are stateful. The engine maintains running totals, counts, or other accumulated values in the state store and updates them each micro-batch.

### Non-Windowed Aggregations

A simple global aggregation over the entire stream:

```scala
val totalByCustomer = streamDF
  .groupBy("customer_id")
  .agg(
    count("*").as("order_count"),
    sum("amount").as("total_spent"),
    avg("amount").as("avg_order_value")
  )
```

This keeps a running aggregate per customer. Since the result is never "final" (a customer could always place another order), this query only supports **complete** and **update** output modes — not append.

### Windowed Aggregations

Adding a time window lets us bucket results and eventually finalize them:

```scala
val hourlyRevenue = streamDF
  .withWatermark("order_time", "15 minutes")
  .groupBy(
    window(col("order_time"), "1 hour"),
    col("region")
  )
  .agg(
    sum("amount").as("revenue"),
    countDistinct("customer_id").as("unique_customers")
  )
```

With the watermark in place, this query supports **append** mode — windows are emitted once they're finalized (1 hour + 15 minutes past the window end).

## Joins

### Stream-Static Joins

Joining a stream against a static (batch) DataFrame is straightforward and very common — enriching events with dimension data:

```scala
val customersDF = spark.read.parquet("/data/customers")

val enriched = streamDF.join(customersDF, "customer_id")
```

The static DataFrame is loaded on the driver and broadcast to executors. It doesn't change during the query's lifetime unless we restart the query. This supports all output modes.

### Stream-Stream Joins

Joining two streams requires the engine to buffer records from both sides until a match arrives. We must define watermarks and a time constraint so the engine knows when to stop waiting:

```scala
val orders = orderStream
  .withWatermark("order_time", "10 minutes")

val payments = paymentStream
  .withWatermark("payment_time", "10 minutes")

val matched = orders.join(payments,
  orders("order_id") === payments("order_id") &&
    payments("payment_time").between(
      orders("order_time"),
      orders("order_time") + expr("INTERVAL 1 HOUR")
    ),
  "inner"
)
```

The time range condition (`between`) tells the engine the maximum time gap between matching events. Without it, the engine would buffer everything forever.

Stream-stream joins support inner and left/right outer joins. Outer joins emit null-padded rows once the watermark passes the time constraint.

## Deduplication

Duplicate messages are common in streaming (producer retries, Kafka rebalances). We can drop duplicates using a unique identifier:

```scala
val deduplicated = streamDF
  .withWatermark("event_time", "30 minutes")
  .dropDuplicates("event_id")
```

The watermark bounds how long the engine remembers seen IDs. Without it, the state store would grow without limit.

## Arbitrary Stateful Processing

When built-in aggregations aren't enough, `flatMapGroupsWithState` gives us full control over state management:

```scala
import org.apache.spark.sql.streaming.{GroupState, GroupStateTimeout}

case class SessionState(startTime: Long, eventCount: Int, totalValue: Double)
case class SessionOutput(userId: String, startTime: Long, eventCount: Int,
                         totalValue: Double, durationMs: Long)

def updateSession(
    userId: String,
    events: Iterator[Event],
    state: GroupState[SessionState]
): Iterator[SessionOutput] = {

  if (state.hasTimedOut) {
    val s = state.get
    state.remove()
    return Iterator(SessionOutput(userId, s.startTime, s.eventCount,
                                  s.totalValue, System.currentTimeMillis - s.startTime))
  }

  val current = state.getOption.getOrElse(
    SessionState(System.currentTimeMillis, 0, 0.0))

  var count = current.eventCount
  var total = current.totalValue
  events.foreach { e =>
    count += 1
    total += e.value
  }

  val updated = SessionState(current.startTime, count, total)
  state.update(updated)
  state.setTimeoutDuration("15 minutes")

  Iterator.empty
}

val sessions = eventDS
  .groupByKey(_.userId)
  .flatMapGroupsWithState(
    OutputMode.Append,
    GroupStateTimeout.ProcessingTimeTimeout
  )(updateSession)
```

This is the escape hatch for complex session logic, custom windowing, or any pattern where we need full control over when state is created, updated, and expired.

## Output Sinks

Once we've transformed and aggregated, we write results to a **sink**. Structured Streaming provides several built-in sinks.

### Console Sink

For development and debugging:

```scala
query.writeStream
  .outputMode("complete")
  .format("console")
  .option("truncate", false)
  .option("numRows", 50)
  .start()
```

### File Sink

Write results to Parquet, JSON, CSV, or ORC files:

```scala
query.writeStream
  .outputMode("append")
  .format("parquet")
  .option("path", "/output/orders")
  .option("checkpointLocation", "/checkpoints/orders")
  .partitionBy("region", "date")
  .start()
```

The file sink only supports append mode — each micro-batch writes new files. This is the standard pattern for building a streaming data lake.

### Kafka Sink

Write results back to Kafka (useful for stream-to-stream pipelines):

```scala
val outputDF = resultDF
  .selectExpr("CAST(order_id AS STRING) as key",
              "to_json(struct(*)) as value")

outputDF.writeStream
  .format("kafka")
  .option("kafka.bootstrap.servers", "broker:9092")
  .option("topic", "processed-orders")
  .option("checkpointLocation", "/checkpoints/processed-orders")
  .start()
```

The output DataFrame must have `key` (optional) and `value` columns, both as strings or binary.

### Delta Lake Sink

Delta Lake is a popular choice for streaming writes because it supports ACID transactions and handles exactly-once semantics natively:

```scala
query.writeStream
  .outputMode("append")
  .format("delta")
  .option("checkpointLocation", "/checkpoints/orders-delta")
  .toTable("catalog.schema.orders")
```

### foreach / foreachBatch Sinks

For custom output logic — writing to a database, calling an API, or any destination without a built-in connector:

```scala
// foreachBatch gives us a regular DataFrame per micro-batch
query.writeStream
  .foreachBatch { (batchDF: DataFrame, batchId: Long) =>
    batchDF.write
      .format("jdbc")
      .option("url", "jdbc:postgresql://db:5432/analytics")
      .option("dbtable", "order_metrics")
      .option("user", "spark")
      .option("password", "secret")
      .mode("append")
      .save()
  }
  .start()
```

`foreachBatch` is extremely flexible. We can write to multiple sinks, perform complex batch operations, or call any Spark batch API. The tradeoff: we're responsible for idempotency if we want exactly-once guarantees.

## Checkpointing

**Checkpointing** is how Structured Streaming achieves fault tolerance. The checkpoint directory stores:

- **Offset log** — which source offsets have been processed in each micro-batch.
- **Commit log** — which micro-batches have been fully completed.
- **State data** — snapshots of the state store for stateful operations.

```scala
query.writeStream
  .option("checkpointLocation", "/checkpoints/my-query")
  .start()
```

Checkpointing rules:

- Every streaming query **must** have a unique checkpoint location in production. Without it, the query can't recover from failures.
- The checkpoint location must be on a durable, shared file system (HDFS, S3, ADLS, GCS) — not a local disk, unless running in local mode for development.
- **Do not share** checkpoint directories between different queries. Each query manages its own offsets and state.
- **Do not delete** the checkpoint directory unless we intentionally want to reprocess from scratch.

## Fault Tolerance and Exactly-Once

The combination of checkpointing and replayable sources (like Kafka) gives us **exactly-once processing**:

1. The engine reads offsets from the source and records them in the offset log *before* processing.
2. The micro-batch executes.
3. If the batch succeeds, the engine writes a commit entry.
4. If the engine crashes mid-batch, on restart it reads the offset log, sees the batch was not committed, and replays it.

This guarantees each record is processed exactly once *within the engine*. End-to-end exactly-once also requires the sink to be idempotent or transactional:

- **File and Delta sinks** — inherently idempotent because rewritten files overwrite the same paths.
- **Kafka sink** — supports idempotent writes when the producer is configured with `enable.idempotence=true`.
- **foreachBatch** — we must handle idempotency ourselves, typically by using the `batchId` as a deduplication key.

## Putting It All Together

A realistic streaming pipeline that reads from Kafka, enriches, aggregates, and writes to Delta:

```scala
val spark = SparkSession.builder
  .appName("OrderMetrics")
  .getOrCreate()

import spark.implicits._

// Read from Kafka
val rawOrders = spark.readStream
  .format("kafka")
  .option("kafka.bootstrap.servers", "broker:9092")
  .option("subscribe", "orders")
  .option("startingOffsets", "latest")
  .option("maxOffsetsPerTrigger", 50000)
  .load()

// Deserialize JSON
val orderSchema = new StructType()
  .add("order_id", StringType)
  .add("customer_id", StringType)
  .add("region", StringType)
  .add("amount", DoubleType)
  .add("order_time", TimestampType)

val orders = rawOrders
  .selectExpr("CAST(value AS STRING) as json")
  .select(from_json(col("json"), orderSchema).as("data"))
  .select("data.*")
  .filter(col("order_id").isNotNull)

// Enrich with customer dimension
val customers = spark.read.parquet("/data/customers")
val enriched = orders.join(customers, "customer_id")

// Windowed aggregation
val metrics = enriched
  .withWatermark("order_time", "15 minutes")
  .groupBy(
    window(col("order_time"), "1 hour"),
    col("region"),
    col("customer_tier")
  )
  .agg(
    count("*").as("order_count"),
    sum("amount").as("revenue"),
    avg("amount").as("avg_order_value")
  )

// Write to Delta
val query = metrics.writeStream
  .outputMode("append")
  .format("delta")
  .option("checkpointLocation", "/checkpoints/order-metrics")
  .trigger(Trigger.ProcessingTime("1 minute"))
  .toTable("analytics.order_metrics_hourly")

query.awaitTermination()
```

This pipeline processes continuously, handles late data up to 15 minutes, enriches with dimension data, and writes finalized hourly metrics to a Delta table — with exactly-once guarantees and automatic recovery from failures.
