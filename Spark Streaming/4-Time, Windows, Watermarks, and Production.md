# Time, Windows, Watermarks, and Production

This is the densest note, and it covers two things that belong together: the hardest *conceptual* material — time-based processing — and everything required to actually *ship* a pipeline. They go together because nothing about windows or watermarks is meaningful in isolation, and the operational concerns (checkpointing, exactly-once, monitoring) are what turn a working query into a production system. By now we have the foundation for it.

> **Pairs with:** Lab 4.
>
> **Code in this note:** Scala for the end-to-end pipeline and anything that mirrors a real client codebase; PySpark snippets where they're closer to the labs. Each example states which it is.

---

## Time

### Event Time vs Processing Time

There are two clocks in a streaming system:

- **Event time** — when the thing happened in the real world. When the click was clicked, when the transaction was made, when the sensor took the reading. This is a field *in the data*.
- **Processing time** — when Spark got around to seeing the record. The wall clock on the executor at the moment it entered a micro-batch.

These diverge, sometimes by seconds, sometimes by hours. A mobile app records a click while offline and uploads it when it reconnects three hours later. An IoT gateway batches readings and ships them every five minutes. A network hiccup delays a burst of events. The event time says "this happened at 2:01 PM"; the processing time says "Spark saw it at 5:14 PM."

For almost every *business* question, **event time is the one you want**. "How many orders were placed between 2 and 3 PM?" is a question about when orders were placed, not when Spark happened to process them. Processing time is occasionally what you want — "how many records did we ingest in the last minute?" is a throughput question — but if you're not sure, you want event time.

### How Spark Uses Event Time

Spark uses event time when there's a **timestamp column** in the data, typed as `TimestampType`. That's the whole prerequisite. Once such a column exists — `event_time` in our running example, parsed by `from_json` back in Note 2 — Spark can group records into time windows based on *that* column rather than the clock. Everything in the rest of this note assumes we have an event-time column.

---

## Windows

A **window** is a bucket of time. Instead of "count all clicks per page" (an aggregate over all of history, which only Complete mode can emit), we say "count clicks per page **per hour**" — and now each hour is a separate, finite result.

```python
from pyspark.sql.functions import window, col, count

# PySpark
windowed = (clicks
    .groupBy(window(col("event_time"), "1 hour"), col("page"))
    .agg(count("*").alias("clicks")))
```

There are three window shapes.

### Tumbling Windows

Fixed size, **non-overlapping**, gap-free. Every event falls into **exactly one** window. `window(col("event_time"), "1 hour")` gives `[00:00, 01:00)`, `[01:00, 02:00)`, `[02:00, 03:00)`, … This is the common case — periodic reporting, hourly/daily rollups, anything where "which bucket does this belong to" has one answer.

```
events:  e1   e2 e3    e4      e5  e6      e7
         │         │           │           │
window:  [─ 00:00–01:00 ─)[─ 01:00–02:00 ─)[─ 02:00–03:00 ─)
```

### Sliding Windows

Fixed size, but they **advance by a smaller step**, so they overlap — an event can land in several windows. Pass two durations: window length and slide interval. `window(col("event_time"), "10 minutes", "5 minutes")` gives `[00:00, 00:10)`, `[00:05, 00:15)`, `[00:10, 00:20)`, … Used for **moving averages and smoothing** — "average response time over the trailing 10 minutes, updated every 5."

```
window:  [── 00:00–00:10 ──)
              [── 00:05–00:15 ──)
                   [── 00:10–00:20 ──)
                        [── 00:15–00:25 ──)
event at 00:07  →  belongs to windows [00:00–00:10) and [00:05–00:15)
```

### Session Windows

**Dynamically sized.** A session stays open as long as events keep arriving within an inactivity gap; when nothing arrives for that gap, the session closes. `session_window(col("event_time"), "15 minutes")` — a user's session is "their activity until they go quiet for 15 minutes." Sizes vary per group and per session. Used for **behavioral analysis** — user sessions, device activity bursts. Available since Spark 3.2.

```
user A:  e e  e    e         (gap > 15m)        e  e        (gap > 15m)
         └──── session 1 ────┘                  └ session 2 ┘
```

### Choosing a Window Type

| Need | Window |
|---|---|
| Periodic reports / fixed rollups (hourly, daily) | **Tumbling** |
| Moving averages, smoothing, trailing metrics | **Sliding** |
| User sessions, activity bursts, gap-defined groupings | **Session** |

---

## Watermarks

### The Problem Watermarks Solve

A windowed aggregation keeps state for each open window — the running count for `[01:00, 02:00)` lives in the state store. Question: **when can the engine throw that state away?**

Without an answer, the answer is *never*. A late event for the 1 PM window could, in principle, arrive at any time in the future — so the engine must keep every window's state forever. State grows without bound, memory fills up, the job crashes. This is the single most common way an unattended streaming job dies.

### What a Watermark Is

A **watermark** is a promise: *"I'll wait this long for late data; anything later than that, I'll drop."*

```python
windowed = (clicks
    .withWatermark("event_time", "10 minutes")          # ← the promise
    .groupBy(window(col("event_time"), "1 hour"), col("page"))
    .agg(count("*").alias("clicks")))
```

Mechanically, the engine tracks the **maximum event time it has seen so far**. The watermark is `(max event time seen) − (the delay you declared)`. Any incoming record whose event time is *behind* the watermark is "too late" — it's dropped, silently, and not counted. Any window whose end is behind the watermark is "closed" — its final result can be emitted and its state evicted. That's the trade you're making: bounded state, in exchange for dropping the long tail of stragglers.

### How Watermarks Interact With Output Modes

The watermark behaves differently depending on the output mode — this is the part people most often get backwards:

- **Append mode.** A windowed row is emitted **only once, after the window closes** (when the watermark passes the window's end). Until then, nothing for that window appears in the sink. Late data that arrives *before* the close still counts; late data *after* the close is dropped silently. This is the right mode for sinks that want immutable, append-only output (files, Delta in append).
- **Update mode.** Partial results are emitted **every batch** — the window's running total appears immediately and gets revised as more data lands within the watermark. The window's state is still cleaned up once the watermark passes. Right for sinks that can upsert (key-value stores, warehouse upserts, dashboards that want "current value, refined over time").
- **Complete mode.** The full result table is emitted **every batch** regardless. The watermark here governs **state cleanup only** — it doesn't change *when* rows are output, just how long their state is retained. (And note: with Complete mode you don't actually get the state-cleanup benefit, since the whole table is kept anyway — one reason Complete is the expensive option.)

### Choosing a Watermark Value

It's a tug-of-war:

- **Longer delay** → catch more late data (more complete results), but hold more state (more memory) and wait longer before append-mode rows appear (more latency).
- **Shorter delay** → less state, lower latency, but drop more stragglers.

The practical recipe: **measure the actual lateness in your data** — for each record, `processing_time − event_time` — look at the distribution, and set the watermark a bit above the **99th percentile**. Accept that the long tail beyond that gets dropped; chasing the absolute maximum means holding state for outliers that barely matter. There is no universal right number — 10 minutes is a fine starting point for many feeds, but a mobile-client feed with offline buffering might need hours, and a tight in-data-center feed might be fine with 30 seconds. Decide from the data, not from a default.

---

## Checkpointing

### What Checkpointing Does

A streaming query writes a **checkpoint** — a directory of state it uses to recover. It holds three things:

- The **offset log** — what's been read from each source (which Kafka offsets, etc.).
- The **commit log** — which micro-batches have completed successfully.
- **State store snapshots** — the contents of any stateful operators (aggregation totals, join buffers).

Together these let a stopped or crashed query **resume exactly where it left off** — no lost data, no double-processing.

### The Rules

- **Every production query must have a unique `checkpointLocation`.** No checkpoint = no recovery; restart means starting over.
- **It must be on durable, shared storage** — HDFS, S3, ADLS, GCS. Not local disk: if the node dies, local disk dies with it, and other executors can't see it.
- **Never share a checkpoint location between two different queries.** They'll corrupt each other's state. One query, one checkpoint directory.
- **Never delete a checkpoint location** unless you *intend* to reprocess from scratch — deleting it is exactly how you'd say "forget everything and start over."

### What Happens on Restart

Spark reads the checkpoint, finds the last committed batch, replays anything that was in flight but not committed, restores the state store, and resumes. **Source offsets come from the checkpoint** — which is why, as we saw in Note 2, `startingOffsets` only matters on the *very first* run. After that the checkpoint is the source of truth for where to pick up. (This also means: changing your query in ways that alter its state layout — adding a `groupBy` key, changing an aggregation — can be incompatible with an existing checkpoint. The programming guide documents which changes are safe.)

---

## Exactly-Once

### What It Means

**Exactly-once** processing: each record is reflected in the output exactly one time, end to end. No duplicates from retries, no losses from failures. (Note this is about the *effect* on the output, not literally "the code runs once" — Spark may reprocess a batch after a crash; exactly-once means that reprocessing doesn't double-count.)

### How Spark Gets There

Three things must all hold:

1. **A replayable source** — one Spark can re-read from a known position. Kafka qualifies (offsets in the checkpoint). A socket source does not.
2. **Deterministic processing** — re-running the same batch produces the same result. Most DataFrame operations are fine; a UDF that calls `now()` or a random number generator is not.
3. **An idempotent or transactional sink** — writing the same batch twice has the same effect as writing it once.

Miss any one and you're back to at-least-once (possible duplicates) or worse.

### Sinks and Their Guarantees

- **File and Delta sinks** — idempotent. Spark tracks which files belong to which batch; re-running a batch overwrites the same files. Exactly-once out of the box.
- **Kafka sink** — supports idempotent writes if you enable it on the producer: `kafka.enable.idempotence=true` (and recent Spark/Kafka can do transactional writes for stronger guarantees). Without it, a retried batch can produce duplicate records in the output topic.
- **`foreachBatch`** — the burden is on you. You're handed a regular DataFrame and a `batchId`; that batch may be re-delivered after a failure. Make the write idempotent: use the `batchId` as a dedup key, `MERGE` instead of `INSERT`, or wrap the write in a transaction keyed on `batchId`. If you just `INSERT`, you'll get duplicates on recovery.

---

## Triggers and Rate Control

We met triggers in Note 1; here's the operational view.

- **Default trigger** — the next micro-batch starts the instant the previous one finishes. As fast as the system goes. Fine for steady input; with bursty input it can cause back-pressure (a huge batch follows a quiet spell).
- **Processing-time trigger** — `Trigger.ProcessingTime("30 seconds")`: a micro-batch on a fixed cadence. Predictable, easier to reason about and monitor. The common production default.
- **`Trigger.Once` and `Trigger.AvailableNow`** — process all currently available data, then stop. This turns a streaming pipeline into a *scheduled batch job written in streaming code* — run it from Airflow every night and it picks up exactly where it left off via the checkpoint. `AvailableNow` drains the backlog in **multiple** micro-batches (better for large catch-ups — bounded memory per batch); `Once` does it in **one** (simpler, but a big backlog can OOM).
- **`maxOffsetsPerTrigger`** — caps how many Kafka records a single micro-batch consumes. **Critical when starting from `earliest` on a large topic**: without it, the first micro-batch tries to ingest the *entire retained topic* at once and runs out of memory. Set it to something the cluster can chew through comfortably, and the backlog drains over many batches instead of one fatal one.

---

## Monitoring

A streaming query runs unattended for weeks. You need to know it's healthy.

### `StreamingQuery` Introspection

The `query` object returned by `.start()` exposes its state:

- `query.lastProgress` — a JSON object for the most recent batch: input rate, processing rate, batch duration, number of input rows, state store size, per-source offsets. The single most useful thing to log.
- `query.status` — what the query is doing *right now* ("Waiting for data", "Processing new data", …).
- `query.isActive` — boolean, for a liveness check.
- `query.recentProgress` — the last several `lastProgress` objects, for trend-watching.

### `StreamingQueryListener`

For real monitoring, register a **`StreamingQueryListener`** on the `SparkSession`. It fires callbacks on query start, on every batch's progress, and on termination — which is where you push metrics out to **Prometheus, Datadog, CloudWatch**, etc. This is the standard production pattern; don't rely on someone reading logs.

### What to Alert On

- **Input rate consistently above processing rate** — the query is falling behind and the backlog is growing. The most important alert.
- **Batch duration trending upward** — processing is getting slower; often a sign of state-store growth or data skew.
- **State store size growing without bound** — usually a missing or too-generous watermark, or an aggregation over an ever-growing key space. Headed for an OOM.
- **Query terminated unexpectedly** — `isActive` went false without anyone stopping it. Page someone.

A short list, but those four catch most of what goes wrong.

---

## A Realistic End-to-End Pipeline

Here's the shape of an actual client pipeline, pulling together everything in these four notes. Scala — this mirrors what you'd find in a real codebase.

```scala
import org.apache.spark.sql.SparkSession
import org.apache.spark.sql.functions._
import org.apache.spark.sql.streaming.Trigger
import org.apache.spark.sql.types._

val spark = SparkSession.builder()
  .appName("orders-hourly-revenue")
  .config("spark.jars.packages", "org.apache.spark:spark-sql-kafka-0-10_2.12:3.5.1")
  .getOrCreate()

// --- Source: read from Kafka (Note 2) ---
val raw = spark.readStream
  .format("kafka")
  .option("kafka.bootstrap.servers", "broker1:9092,broker2:9092")
  .option("subscribe", "orders")
  .option("startingOffsets", "latest")        // only matters on the first run (Note 2)
  .option("maxOffsetsPerTrigger", 500000)      // rate limit so a backlog doesn't OOM (above)
  .load()

// --- Deserialize the JSON payload (Note 2) ---
val orderSchema = new StructType()
  .add("order_id",   StringType,    nullable = false)
  .add("user_id",    StringType,    nullable = false)
  .add("amount",     DoubleType,    nullable = false)
  .add("event_time", TimestampType, nullable = false)   // our event-time column (Time, above)

val orders = raw
  .select(from_json(col("value").cast("string"), orderSchema).as("d"))
  .select("d.*")

// --- Enrich with a static dimension table: stream-static join (Note 3) ---
val users = spark.read.format("delta").load("/dim/users")   // user_id, tier, country
val enriched = orders.join(users, Seq("user_id"), "left")    // loaded once; restart to refresh (Note 3)

// --- Windowed aggregation with a watermark (Windows + Watermarks, above) ---
val hourlyRevenue = enriched
  .withWatermark("event_time", "15 minutes")               // wait 15m for late orders, then close
  .groupBy(window(col("event_time"), "1 hour"), col("country"))
  .agg(sum("amount").as("revenue"), count("*").as("order_count"))

// --- Sink: durable Parquet, append mode, checkpointed, fixed cadence ---
val query = hourlyRevenue.writeStream
  .format("parquet")
  .option("path", "s3://analytics/hourly-revenue/")
  .option("checkpointLocation", "s3://analytics/_checkpoints/hourly-revenue/")  // durable, unique (Checkpointing)
  .outputMode("append")                                    // windowed + watermark → append is legal (Note 3 table)
  .trigger(Trigger.ProcessingTime("1 minute"))             // predictable batch cadence (Triggers, above)
  .start()

// --- Monitoring (above): register a listener that ships query.lastProgress to your metrics system ---
query.awaitTermination()
```

Walking it back, piece by piece:

1. **Kafka source** with `maxOffsetsPerTrigger` — Note 2's connector, plus rate limiting so a cold start from a big topic doesn't fall over.
2. **`from_json` deserialization** — Note 2's main pattern; produces a typed, flat DataFrame with our `event_time` column.
3. **Stream-static `left` join** against the `users` Delta table — Note 3's enrichment pattern; remember it won't see dimension updates without a restart.
4. **`withWatermark` + windowed `groupBy`** — this note's core: a 1-hour tumbling window, 15-minute lateness tolerance, bounded state.
5. **Append output mode** — legal here precisely *because* it's a windowed aggregation with a watermark (Note 3's decision table); each hour's row is emitted once, after the window closes.
6. **Parquet sink + checkpoint on S3** — durable, unique location; this is what makes the query restartable and exactly-once (Parquet is idempotent).
7. **`Trigger.ProcessingTime("1 minute")`** — a steady, monitorable cadence rather than "as fast as possible."
8. **A `StreamingQueryListener`** (sketched in the comment) shipping `lastProgress` to metrics — so we'd see it falling behind before a user does.

That's a production Spark Streaming pipeline. Every piece traces back to something in these four notes.

---

## For Further Study

- **Structured Streaming Programming Guide** — "Window Operations on Event Time", "Handling Late Data and Watermarking", "Recovering from Failures with Checkpointing", "Fault Tolerance Semantics": <https://spark.apache.org/docs/latest/structured-streaming-programming-guide.html#handling-late-data-and-watermarking>
- *Spark: The Definitive Guide* (Chambers & Zaharia), Chapter 22, "Event-Time and Stateful Processing", and Chapter 23, "Structured Streaming in Production".
- *Stream Processing with Apache Spark* (Maas & Garillot), Part III ("Structured Streaming") — windows, watermarks, and stateful processing in depth, plus a chapter on monitoring.
- Databricks engineering blog: "Event-time Aggregation and Watermarking in Apache Spark's Structured Streaming" and "Running Streaming Jobs Once a Day For 10x Cost Savings" (the `Trigger.Once`/`AvailableNow` pattern).

---

## Key Takeaways

- **Event time** (when it happened, a column in the data) vs **processing time** (when Spark saw it) — they diverge, and for business questions you almost always want event time, which requires a `TimestampType` column.
- **Windows** bucket event time: **tumbling** (fixed, non-overlapping — periodic reports), **sliding** (fixed size, smaller step, overlapping — moving averages), **session** (gap-defined, variable size — behavioral analysis).
- A **watermark** (`withWatermark("event_time", "10 minutes")`) bounds how long late data is accepted and how long window state is kept — without one, stateful state grows forever and the job eventually OOMs. Set it just above the 99th percentile of observed lateness.
- Watermark × output mode: **append** emits a window row once after it closes (and silently drops later data); **update** emits running results each batch, refined within the watermark; **complete** emits everything every batch and uses the watermark only for state cleanup.
- **Checkpointing** stores the offset log, commit log, and state snapshots — every production query needs a **unique** `checkpointLocation` on **durable shared storage**; never share or delete one. On restart, source offsets come from the checkpoint, not `startingOffsets`.
- **Exactly-once** needs all three of: a replayable source (Kafka), deterministic processing, and an idempotent/transactional sink. File and Delta sinks are idempotent for free; the Kafka sink needs `enable.idempotence=true`; `foreachBatch` puts dedup (use `batchId`) on you.
- **Triggers:** default is "as fast as possible"; `Trigger.ProcessingTime(...)` is the common production cadence; `Trigger.AvailableNow`/`Once` turn the pipeline into a scheduled batch job. **`maxOffsetsPerTrigger`** is essential when starting from `earliest` on a large topic, or the first batch OOMs.
- **Monitor** via `query.lastProgress`/`status`/`isActive` and a `StreamingQueryListener` pushing metrics out; alert on input rate exceeding processing rate, rising batch duration, unbounded state-store growth, and unexpected termination.
