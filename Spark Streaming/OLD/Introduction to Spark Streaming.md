# Introduction to Spark Streaming

Spark Streaming is Apache Spark's extension for processing live data streams. Rather than waiting for an entire dataset to land and then processing it in batch, we process data continuously as it arrives — from sources like Kafka, file systems, or TCP sockets.

This matters because modern data pipelines increasingly demand low-latency results. We want dashboards that update in near-real-time, fraud detection that fires within seconds, and ETL pipelines that don't wait hours to reflect new data.

## The Micro-Batch Model

Spark Streaming does not process records one at a time the way a pure event-streaming engine (like Apache Flink) does. Instead, it uses a **micro-batch** approach: incoming data is collected over a short time interval (say, 1–5 seconds), then processed as a small batch using the standard Spark engine.

This design gives us two things:

- **Fault tolerance for free** — each micro-batch is a normal Spark job with lineage-based recovery.
- **Unified API** — the same transformations and optimizations (Catalyst, Tungsten) that work on batch DataFrames work on streaming DataFrames.

The tradeoff is latency. Micro-batching adds inherent delay equal to the batch interval. For most analytics and ETL use cases, sub-second latency isn't required, so this tradeoff is acceptable.

## DStreams — The Legacy API

The original streaming API in Spark is **Discretized Streams (DStreams)**. A DStream represents a continuous sequence of RDDs, one per micro-batch interval.

```scala
import org.apache.spark.streaming._

val ssc = new StreamingContext(spark.sparkContext, Seconds(2))
val lines = ssc.socketTextStream("localhost", 9999)
val words = lines.flatMap(_.split(" "))
val counts = words.map(w => (w, 1)).reduceByKey(_ + _)

counts.print()
ssc.start()
ssc.awaitTermination()
```

DStreams work, but they have significant limitations:

- They operate on RDDs, so we lose DataFrame/Dataset optimizations.
- Event-time processing is not natively supported — everything is keyed to processing time.
- Exactly-once semantics require careful manual configuration.
- The API is separate from the batch API, so code can't be easily reused.

DStreams are effectively deprecated. New streaming work should use Structured Streaming.

## Structured Streaming — The Current API

**Structured Streaming** treats a live data stream as an unbounded table that grows continuously. New rows arrive at the bottom of the table, and we express our computation as a query over that table — exactly the way we'd write a batch query.

```scala
val streamDF = spark.readStream
  .format("kafka")
  .option("kafka.bootstrap.servers", "broker:9092")
  .option("subscribe", "events")
  .load()

val parsed = streamDF.selectExpr("CAST(value AS STRING) as message")

val query = parsed.writeStream
  .outputMode("append")
  .format("console")
  .start()

query.awaitTermination()
```

Key advantages over DStreams:

- **DataFrame/Dataset API** — full access to Catalyst optimization and Spark SQL.
- **Event-time support** — built-in watermarking lets us handle late-arriving data.
- **Exactly-once guarantees** — the engine tracks offsets and uses checkpointing to ensure each record is processed exactly once, end to end.
- **Unified batch and streaming** — swap `read` for `readStream` and `write` for `writeStream`; the transformation logic stays the same.

## Output Modes

When writing streaming results, we choose an **output mode** that controls what gets emitted each micro-batch:

| Mode | Behavior | Typical Use |
|------|----------|-------------|
| **Append** | Only new rows since the last trigger are written. | Log ingestion, ETL pipelines without aggregation. |
| **Complete** | The entire result table is written every trigger. | Aggregations where we need the full picture (e.g., running totals). |
| **Update** | Only rows that changed since the last trigger are written. | Aggregations where we only care about deltas. |

Not every query supports every mode. Append mode, for example, doesn't work with non-windowed aggregations because the engine can't know when a group is "final."

## Triggers

A **trigger** controls how often the engine processes a micro-batch. The default is "as fast as possible" — the next batch starts as soon as the previous one finishes. We can also set a fixed interval:

```scala
query.writeStream
  .trigger(Trigger.ProcessingTime("10 seconds"))
  .start()
```

Other trigger types include:

- `Trigger.Once()` — process all available data in a single batch, then stop. Useful for turning a streaming pipeline into a scheduled batch job.
- `Trigger.AvailableNow()` — similar to Once, but processes data in multiple micro-batches rather than one monolithic batch. Better for large backlogs.

## When to Use Spark Streaming

Spark Streaming fits well when:

- We already have Spark infrastructure and want to add streaming without a second engine.
- Latency requirements are in the seconds-to-minutes range (not sub-millisecond).
- We need to join streaming data with large batch datasets.
- We want a single codebase that handles both historical backfills and live processing.

For true event-at-a-time processing with millisecond latency, tools like Flink or Kafka Streams are a better fit. But for the vast majority of data engineering workloads, Structured Streaming hits the sweet spot.
