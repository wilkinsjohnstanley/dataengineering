# Sending Data Stream from Kafka to Spark

We've already worked with Kafka as a messaging system. Now we wire it up as a source for Spark Structured Streaming. Spark's Kafka connector handles offset tracking, partitioning, and deserialization — we just need to configure it correctly.

## The Kafka Source Connector

Spark provides a built-in Kafka source via the `spark-sql-kafka` package. To use it, include the dependency when launching our application:

```bash
spark-submit --packages org.apache.spark:spark-sql-kafka-0-10_2.12:3.5.0 ...
```

Or in `build.sbt`:

```scala
libraryDependencies += "org.apache.spark" %% "spark-sql-kafka-0-10" % "3.5.0"
```

## Basic Connection

The minimal configuration to read from Kafka:

```scala
val kafkaDF = spark.readStream
  .format("kafka")
  .option("kafka.bootstrap.servers", "broker1:9092,broker2:9092")
  .option("subscribe", "orders")
  .load()
```

This returns a DataFrame with a fixed schema — every Kafka source DataFrame has these columns:

| Column | Type | Description |
|--------|------|-------------|
| `key` | binary | Message key |
| `value` | binary | Message payload |
| `topic` | string | Source topic name |
| `partition` | int | Kafka partition number |
| `offset` | long | Offset within the partition |
| `timestamp` | timestamp | Kafka message timestamp |
| `timestampType` | int | 0 = CreateTime, 1 = LogAppendTime |

Both `key` and `value` come through as raw bytes. We always need to cast or deserialize them before doing anything useful.

## Subscribing to Topics

Three ways to specify which topics to read:

```scala
// Single topic
.option("subscribe", "orders")

// Multiple topics (comma-separated)
.option("subscribe", "orders,returns,inventory")

// Pattern matching
.option("subscribePattern", "shop-events-.*")
```

Use `subscribePattern` when topics are created dynamically (e.g., one topic per tenant). The engine checks for new matching topics at each micro-batch.

## Starting Offsets

We control where Spark begins reading when there is no checkpoint (first run):

```scala
// Start from the latest offset (default) — only new messages
.option("startingOffsets", "latest")

// Start from the earliest offset — full topic replay
.option("startingOffsets", "earliest")

// Start from specific offsets (JSON)
.option("startingOffsets",
  """{"orders": {"0": 100, "1": 200}}""")
```

On subsequent runs, the checkpoint directory takes over and the engine resumes from the last committed offset. The `startingOffsets` option only matters on the very first run.

## Deserializing the Payload

Since `value` arrives as binary, we need to convert it. The approach depends on the serialization format.

### Plain Text / CSV

For simple string payloads:

```scala
val textDF = kafkaDF
  .selectExpr("CAST(key AS STRING) as key", "CAST(value AS STRING) as raw_value")
```

If the string is CSV, we can split it:

```scala
val csvDF = textDF
  .select(
    col("key"),
    split(col("raw_value"), ",").getItem(0).as("order_id"),
    split(col("raw_value"), ",").getItem(1).cast("double").as("amount"),
    split(col("raw_value"), ",").getItem(2).cast("timestamp").as("order_time")
  )
```

### JSON

JSON is the most common Kafka payload format. We define a schema and use `from_json`:

```scala
import org.apache.spark.sql.types._
import org.apache.spark.sql.functions._

val orderSchema = new StructType()
  .add("order_id", StringType)
  .add("customer_id", StringType)
  .add("amount", DoubleType)
  .add("order_time", TimestampType)
  .add("items", ArrayType(new StructType()
    .add("product_id", StringType)
    .add("quantity", IntegerType)
  ))

val ordersDF = kafkaDF
  .selectExpr("CAST(value AS STRING) as json_str")
  .select(from_json(col("json_str"), orderSchema).as("data"))
  .select("data.*")
```

After `.select("data.*")`, we have a clean DataFrame with typed columns: `order_id`, `customer_id`, `amount`, `order_time`, and `items`.

### Avro

If the Kafka topic uses Avro serialization (common with Confluent Schema Registry):

```scala
import org.apache.spark.sql.avro.functions._

val avroDF = kafkaDF
  .select(from_avro(col("value"), jsonSchemaString).as("data"))
  .select("data.*")
```

This requires the `spark-avro` package. When using Schema Registry, we can also pass the registry URL to resolve schemas dynamically.

## Kafka Consumer Configuration

Any Kafka consumer property can be passed by prefixing it with `kafka.`:

```scala
val kafkaDF = spark.readStream
  .format("kafka")
  .option("kafka.bootstrap.servers", "broker1:9092")
  .option("subscribe", "orders")
  .option("kafka.group.id", "spark-streaming-orders")
  .option("kafka.security.protocol", "SASL_SSL")
  .option("kafka.sasl.mechanism", "PLAIN")
  .option("kafka.sasl.jaas.config",
    """org.apache.kafka.common.security.plain.PlainLoginModule required
      |username="svc-spark"
      |password="secret";""".stripMargin)
  .option("kafka.max.poll.records", "1000")
  .load()
```

A few noteworthy options:

- **`kafka.group.id`** — by default, Spark generates a unique consumer group per query. Setting this explicitly can be useful for monitoring, but be careful: Spark manages its own offsets via checkpointing, not Kafka consumer group commits.
- **`maxOffsetsPerTrigger`** — limits how many records are consumed per micro-batch. This acts as a rate limiter and prevents a large backlog from overwhelming the cluster:

```scala
.option("maxOffsetsPerTrigger", 100000)
```

- **`minOffsetsPerTrigger`** — sets a minimum threshold; the engine waits until at least this many records are available before triggering a batch (Spark 3.4+).

## Handling Multiple Topics

When subscribing to multiple topics, we can use the `topic` column to route processing:

```scala
val multiTopicDF = spark.readStream
  .format("kafka")
  .option("kafka.bootstrap.servers", "broker:9092")
  .option("subscribe", "orders,returns")
  .load()
  .selectExpr("topic", "CAST(value AS STRING) as json_str")

val ordersDF = multiTopicDF.filter(col("topic") === "orders")
val returnsDF = multiTopicDF.filter(col("topic") === "returns")
```

Each filtered stream can then be deserialized with its own schema and written to its own sink.

## Batch Reads from Kafka

For backfills or one-time processing, we can read Kafka as a batch source using `read` instead of `readStream`:

```scala
val batchDF = spark.read
  .format("kafka")
  .option("kafka.bootstrap.servers", "broker:9092")
  .option("subscribe", "orders")
  .option("startingOffsets", "earliest")
  .option("endingOffsets", "latest")
  .load()
```

This reads all messages currently in the topic as a regular DataFrame. Same schema, same deserialization — just no continuous loop.

## Connection Checklist

When setting up a Kafka-to-Spark pipeline, verify these in order:

1. **Network connectivity** — Spark executors (not just the driver) must reach the Kafka brokers.
2. **Topic exists** — Spark won't auto-create topics. If the topic doesn't exist, the query fails.
3. **Authentication** — match the security protocol and credentials that the Kafka cluster expects.
4. **Serialization format** — confirm what format producers are writing (JSON, Avro, Protobuf, plain text) and deserialize accordingly.
5. **Checkpoint directory** — set a reliable, persistent path (HDFS, S3, ADLS). Without it, the engine can't track offsets or recover from failures.
