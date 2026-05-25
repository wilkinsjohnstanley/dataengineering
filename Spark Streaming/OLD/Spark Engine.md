# Spark Engine — Streaming Execution

Understanding how the Spark engine actually processes streaming data helps us write efficient pipelines and debug problems when they arise. Under the hood, Structured Streaming reuses the same Catalyst optimizer, Tungsten execution engine, and task scheduling that power batch Spark — it just adds a continuous loop on top.

## Execution Model

When we call `.start()` on a streaming query, the engine enters a loop:

1. **Check for new data** — the engine queries the source (Kafka, file system, etc.) to discover what data has arrived since the last batch.
2. **Plan the micro-batch** — the new data is represented as a DataFrame. Catalyst optimizes the logical plan into a physical plan, just like a batch query.
3. **Execute** — Spark distributes the physical plan across executors. Each partition of the new data is processed in parallel.
4. **Commit offsets** — once the batch completes and output is written, the engine records which offsets were processed (in the checkpoint directory).
5. **Repeat** — the loop restarts based on the configured trigger interval.

Each iteration is a full Spark job. We can see individual micro-batch jobs in the Spark UI under the "Structured Streaming" tab, with metrics like input rate, processing rate, and batch duration.

## Incremental Execution

The engine doesn't reprocess all historical data every micro-batch. It uses **incremental execution** — only new data is fed through the plan. For stateless operations (map, filter, select), this is straightforward: each row passes through the transformation once and is emitted.

For stateful operations (aggregations, joins, deduplication), the engine maintains intermediate results in a **state store** and merges new data into that state each batch.

## Windowing

**Windowing** lets us group streaming data into time-based buckets. This is essential for questions like "how many events occurred in each 5-minute window?"

### Tumbling Windows

A **tumbling window** is a fixed-size, non-overlapping time interval. Each event falls into exactly one window.

```scala
import org.apache.spark.sql.functions._

val events = streamDF
  .select(
    col("event_time").cast("timestamp"),
    col("value")
  )

val windowed = events
  .groupBy(window(col("event_time"), "5 minutes"))
  .agg(count("*").as("event_count"), sum("value").as("total_value"))
```

This creates 5-minute buckets: 00:00–00:05, 00:05–00:10, and so on. Once a window closes (based on watermark), its result is finalized.

### Sliding Windows

A **sliding window** has a fixed size but advances by a slide interval, so windows overlap. An event can belong to multiple windows.

```scala
val sliding = events
  .groupBy(window(col("event_time"), "10 minutes", "5 minutes"))
  .agg(count("*").as("event_count"))
```

Here we get 10-minute windows that advance every 5 minutes: 00:00–00:10, 00:05–00:15, 00:10–00:20, etc. Sliding windows are useful for smoothing out spikes — a moving average, for instance.

### Session Windows

**Session windows** group events that are close together in time, with gaps between sessions. Spark 3.2+ supports session windows natively.

```scala
val sessions = events
  .groupBy(session_window(col("event_time"), "15 minutes"))
  .agg(count("*").as("events_in_session"))
```

If no event arrives for 15 minutes, the session closes. Session windows are valuable for user activity analysis — each burst of activity becomes one session.

## Watermarking

Real-world data arrives late. A sensor might buffer readings, or a mobile device might be offline for a few minutes. **Watermarks** tell the engine how long to wait for late data before finalizing a window.

```scala
val watermarked = events
  .withWatermark("event_time", "10 minutes")
  .groupBy(window(col("event_time"), "5 minutes"))
  .agg(count("*").as("event_count"))
```

The watermark here says: "we expect data to arrive at most 10 minutes late." Once the engine's observed max event time advances past a window's end time + 10 minutes, that window is finalized and its state is dropped.

Without a watermark on aggregations, the engine must keep every window's state forever, which eventually exhausts memory.

## State Management

Every stateful operation (aggregation, stream-stream join, deduplication, `flatMapGroupsWithState`) stores intermediate data in a **state store**. By default, Spark uses an HDFS-backed state store that checkpoints to the configured checkpoint directory.

Key things to know about state:

- **State grows with cardinality.** If we group by user ID and have 10 million users, we hold state for 10 million groups. Watermarks let the engine expire old state.
- **State is partitioned** across executors, just like DataFrame partitions. Reshuffling state (by changing the grouping key or partition count) requires a fresh checkpoint.
- **RocksDB state store** — for large state, the default in-memory HashMap state store can cause GC pressure. Spark 3.2+ offers a RocksDB-backed state store that spills to disk:

```scala
spark.conf.set(
  "spark.sql.streaming.stateStore.providerClass",
  "org.apache.spark.sql.execution.streaming.state.RocksDBStateStoreProvider"
)
```

## Handling Late Data — The Full Picture

Late data, watermarks, and output modes interact:

- In **append mode**, a row is emitted only after its window is finalized (past the watermark). Late data that arrives after finalization is silently dropped.
- In **update mode**, partial results are emitted each batch. Late data that arrives before the watermark cutoff updates the result; after the cutoff, it's dropped.
- In **complete mode**, the full result table is emitted every batch. Watermarks still control when state is expired from memory but don't affect output timing.

## Monitoring

The `StreamingQuery` object returned by `.start()` exposes monitoring hooks:

```scala
val query = resultDF.writeStream.format("console").start()

// Latest progress metrics
println(query.lastProgress)

// Blocking wait with timeout
query.awaitTermination(60000)

// Check if still running
println(query.isActive)

// Programmatic status
println(query.status)
```

`lastProgress` returns a JSON object with input rows, processing rate, batch duration, and state store metrics. In production, we typically push these metrics to a monitoring system (Prometheus, Datadog, etc.) using a `StreamingQueryListener`.

```scala
spark.streams.addListener(new StreamingQueryListener {
  override def onQueryStarted(event: QueryStartedEvent): Unit = {}
  override def onQueryProgress(event: QueryProgressEvent): Unit = {
    val progress = event.progress
    println(s"Batch ${progress.batchId}: ${progress.numInputRows} rows, " +
            s"${progress.batchDuration} ms")
  }
  override def onQueryTerminated(event: QueryTerminatedEvent): Unit = {}
})
```

This gives us visibility into whether our streaming pipeline is keeping up with the incoming data rate or falling behind.
