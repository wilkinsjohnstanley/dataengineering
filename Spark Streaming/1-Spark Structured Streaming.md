# Spark Structured Streaming

We've seen what streaming *is* from the Kafka notes — an unbounded, ordered, replayable flow of events, with Kafka sitting in the middle moving them from producers to consumers. This note is about the other half: actually *processing* that flow. **Spark Structured Streaming** is Spark's engine for doing that, and the way it works is shaped by one big design decision that we'll spend most of this note unpacking.

> **Pairs with:** Lab 3, Exercise 1.

---

## Where Spark Fits in a Streaming Architecture

Kafka moves events; Spark processes them. They sit next to each other in the stack — Spark is a consumer of Kafka topics (and sometimes a producer back into them). Spark isn't the only thing that can play that role, and on client engagements we'll hear about the alternatives, so it's worth a quick map:

- **Kafka Streams** — a Java/Scala *library* you embed inside a JVM application. No separate cluster; the app itself does the processing. Great for lightweight, per-service stream logic. Not an option from Python, and not a fit when you want a shared processing platform.
- **Apache Flink** — a true event-at-a-time streaming engine. Lower latency than Spark (genuinely sub-second), richer time and state semantics. The trade is a separate system to operate and a steeper learning curve. When a client needs millisecond latency, this is the usual answer.
- **ksqlDB** — SQL over Kafka topics, run as its own service. Good for straightforward filtering, joining, and aggregating expressed as SQL. Limited once the logic gets complicated.
- **Spark Structured Streaming** — what we're here for. Reuses everything we already know about Spark batch DataFrames, runs on Spark infrastructure a client likely already has, and unifies batch and streaming code. Latency is "seconds, not microseconds."

None of these is strictly better. The right pick depends on latency needs, existing infrastructure, and team skills. We'll come back to that at the end.

---

## The Micro-Batch Execution Model

Here's the design decision everything hangs on: **Spark does not process events one at a time.** Instead, it collects incoming events over a short interval, then runs an ordinary Spark job over that small batch of data — and repeats, forever. Each of those small jobs is a **micro-batch**.

This is the opposite of how Flink or Kafka Streams work, where a single record flows through the pipeline on its own. Spark's bet is that processing data in small batches is a reasonable price for a big payoff: the streaming engine gets to **reuse the entire batch machinery**.

- **Catalyst** (the query optimizer) plans each micro-batch the same way it plans a batch query.
- **Tungsten** (the execution engine) runs it with the same code generation and memory management.
- **Fault tolerance** comes from the same lineage/recomputation model — plus checkpointing, which we'll cover in Note 4.

The cost is **latency**. A micro-batch can't finish before its interval elapses, so the batch interval is a floor on end-to-end delay. If we configure 10-second micro-batches, results are at least 10 seconds behind real time. That's why the rule of thumb for Spark Streaming is *seconds, not microseconds* — if a client genuinely needs sub-second reactions, Spark is the wrong tool and that's fine to say.

```
real time:   ──────────────────────────────────────────────────►
events:        e1  e2     e3  e4 e5      e6        e7 e8  e9
                └────┬────┘   └────┬────┘   └────┬────┘
micro-batch:      batch 1       batch 2       batch 3
                  (a normal     (a normal     (a normal
                   Spark job)    Spark job)    Spark job)
```

There is one mode that breaks the micro-batch rule — **Continuous Processing**, an experimental low-latency execution mode. It supports only a narrow set of operations and isn't something we'll use or expect to see in client code. Mentioning it so the name isn't a surprise; moving on.

---

## The Unbounded Table Abstraction

This is the key mental shift, and it's what makes the rest of Structured Streaming feel familiar.

Treat a streaming source as a **table that never stops growing**. New events arrive as new rows appended at the bottom. The table is conceptually infinite — there's no last row — but at any given moment it has some contents, and we can query it.

The payoff: **a streaming query is written exactly like a batch query**. We express *what* we want — a filter, an aggregation, a join — against this ever-growing table, and Spark works out how to compute it incrementally, one micro-batch at a time. We don't write incremental logic ourselves.

Concretely, a streaming job differs from the batch version by almost nothing:

```python
# Batch — read a fixed dataset, process it once, write the result.
df = spark.read.format("json").load("/data/events")
result = df.filter("event_type = 'click'").groupBy("page").count()
result.write.format("parquet").save("/data/click_counts")

# Streaming — same logic over an unbounded table that keeps growing.
df = spark.readStream.format("json").load("/data/events")
result = df.filter("event_type = 'click'").groupBy("page").count()
query = (result.writeStream
    .format("parquet")
    .option("checkpointLocation", "/checkpoints/click_counts")
    .start("/data/click_counts"))
```

The transformation in the middle — `filter(...).groupBy(...).count()` — is byte-for-byte identical. What changed is `read` → `readStream` and `write` → `writeStream` (plus a checkpoint location and `.start()`, which we'll get to). That's the whole point of the unbounded-table model: the batch DataFrame API we already know carries over.

A few consequences worth noticing now, even though we'll develop them later:

- A streaming aggregation's result is **never final**. `groupBy("page").count()` over a table that keeps growing means the counts keep changing. In batch, the answer is the answer; in streaming, it's the answer *so far*.
- Because of that, we have to decide **what gets emitted each micro-batch** — the whole result table? only what changed? only brand-new rows? That's the *output mode* question, and it has no analog in batch.

---

## DStreams — The Old API

Before Structured Streaming, Spark Streaming meant **DStreams** (discretized streams) — a separate, lower-level API built on RDDs rather than DataFrames. It still exists and may turn up in older client codebases. It's effectively deprecated: no new features, and the DataFrame API is better in every way that matters (Catalyst optimization, event-time handling, simpler code). Recognize it when we see it, don't write new pipelines with it, and reach for Structured Streaming instead. That's all we need to say.

---

## Output Modes — Overview

Since a streaming result table is always changing, every streaming query has to declare an **output mode**: what to write to the sink on each trigger.

- **Append** — only rows added to the result table since the last trigger. The default. Natural for queries that never revise old rows (a plain filter, for instance).
- **Complete** — the entire result table, every trigger. Only makes sense for aggregations (otherwise the "whole table" is unbounded). Expensive, but gives the sink a full snapshot each time.
- **Update** — only rows that *changed* since the last trigger. A middle ground for aggregations.

Which modes are even *legal* depends on the query — and some combinations need a watermark to work. That's the deep version, and it's the heart of Note 3 (and Note 4 for the windowed cases). For now the takeaway is just: **"what gets emitted each batch" is a real decision in streaming**, unlike batch, and the answer is the output mode.

---

## Triggers — Overview

A **trigger** controls *how often* a micro-batch runs:

- **Default** — start the next micro-batch as soon as the previous one finishes. As fast as the system can go.
- **Processing-time interval** — `Trigger.ProcessingTime("10 seconds")`: run a micro-batch on a fixed cadence. The common production default; gives predictable batch timing.
- **`Once` / `AvailableNow`** — process all data currently available, then stop. This turns a streaming pipeline into a "scheduled batch job that happens to be written in streaming code" — useful when we want streaming semantics but daily orchestration.

Again, brief here on purpose — Note 4 revisits triggers alongside rate limiting and the other operational knobs. Just know the concept exists and that "as fast as possible" is the default.

---

## When to Pick Spark Streaming vs the Alternatives

Spark Structured Streaming is the right call when:

- The client **already runs Spark** — same cluster, same skills, same operational tooling.
- **Seconds-to-minutes latency is acceptable** for the use case (most analytics, most ETL, most dashboards).
- We want **one codebase for batch and streaming** — the unified API is a real maintenance win.
- The pipeline needs to **join streaming data against large batch datasets** — Spark does this naturally (Note 3).

It's the wrong call when:

- The use case needs **sub-second, event-at-a-time** processing — reach for Flink (or Kafka Streams for in-app logic).
- The whole job is **simple SQL over a topic** and standing up Spark is overkill — ksqlDB may be lighter.

Naming the trade-off honestly on an engagement is part of the job. Spark Streaming is a strong default for data-engineering workloads; it is not the answer to every streaming problem.

---

## For Further Study

- **Structured Streaming Programming Guide**, "Overview" and "Programming Model" sections — the canonical reference: <https://spark.apache.org/docs/latest/structured-streaming-programming-guide.html>
- *Spark: The Definitive Guide* (Chambers & Zaharia), Chapter 21, "Structured Streaming Basics" — the unbounded-table model explained from the ground up.
- *Stream Processing with Apache Spark* (Maas & Garillot), Part II — Structured Streaming in depth, including how the micro-batch engine compares to event-at-a-time systems.
- Databricks engineering blog, "Structured Streaming In Apache Spark" — a readable introduction to the design and why micro-batch.

---

## Key Takeaways

- Spark Structured Streaming processes streams in **micro-batches** — short intervals collected and run as ordinary Spark jobs — which buys it Catalyst, Tungsten, and Spark's fault tolerance, at the cost of latency equal to the batch interval ("seconds, not microseconds").
- The core abstraction is the **unbounded table**: a stream is a table that keeps growing, queried with the same DataFrame API as batch — `readStream`/`writeStream` instead of `read`/`write`.
- A streaming aggregation's result is **never final**, which is why every streaming query must declare an **output mode** (Append, Complete, Update) — there's no batch analog.
- **Triggers** control how often a micro-batch runs; the default is "as fast as possible," and `Trigger.ProcessingTime(...)` is the usual production choice.
- **DStreams** are the old RDD-based API — recognize them in legacy code, don't write new pipelines with them.
- Pick Spark Streaming when there's existing Spark infrastructure, seconds-to-minutes latency is fine, and unified batch/streaming code is valuable; pick Flink or Kafka Streams when sub-second event-at-a-time processing is required.
