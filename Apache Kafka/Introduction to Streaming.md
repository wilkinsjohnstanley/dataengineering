# Introduction to Streaming

Most data processing we've seen so far is **batch processing**: collect a pile of data, then process it all at once on a schedule. A nightly job that loads yesterday's sales into a warehouse is classic batch. It works well when "yesterday's data, available tomorrow morning" is good enough.

**Streaming** is the other approach: handle each record as it arrives, continuously, instead of waiting for a batch to accumulate. In a world of real-time dashboards, fraud detection, and sensor data, streaming is how we shrink the gap between "something happened" and "we did something about it" from hours to seconds.

These two approaches aren't rivals — most real architectures use both. But it's worth being clear on the difference before we get to Kafka.

---

## Batch vs Stream Processing

| | Batch Processing | Stream Processing |
|---|---|---|
| **When it runs** | On a schedule (hourly, nightly) | Continuously, as events arrive |
| **Latency** | Minutes to hours | Milliseconds to seconds |
| **Data scope** | A finite, bounded dataset | An unbounded, never-ending stream |
| **Mental model** | A table or a file | An append-only log of events |
| **Typical tools** | Spark (batch), Hive, traditional ETL | Kafka, Spark Structured Streaming, Flink |

A useful way to think about it: batch asks *"what does the data look like as of this moment?"* Streaming asks *"what is happening right now?"*

---

## The Streaming Data Model

In batch, the core abstraction is a **table** — a bounded collection of rows. In streaming, the core abstraction is an **event stream**: an ordered, append-only sequence of immutable records.

The properties that matter:

- **Unbounded** — There's no "end." New events keep coming. This is *why* streaming looks different from batch: there's no moment when "all the data" is in hand, so we can't wait for the dataset to be complete — we process each event as it arrives, and we have to cope with things like out-of-order arrival and keeping running state.
- **Ordered** — Events have a natural order in time (though they can arrive slightly out of order).
- **Immutable** — Once an event is written, it doesn't change. If something changes in the real world, we write a *new* event; we don't edit the old one.
- **Replayable** — A good streaming platform lets a consumer go back and re-read past events, not just the latest one.

That last point is what separates a real streaming platform from a simple message pipe, and it's a big part of why Kafka looks the way it does.

---

## When Streaming Matters

Streaming earns its complexity when *acting quickly on each event* has real value. Common cases in data engineering:

- **Real-time ETL / Change Data Capture (CDC)** — Instead of a nightly dump, capture changes from source databases as they happen and land them in a lake or warehouse continuously.
- **Real-time analytics and dashboards** — Metrics like transaction volume, page views, or error rates that reflect *now*, not last night.
- **Fraud and anomaly detection** — Score each transaction as it occurs. Batch fraud detection means hours of exposure; streaming cuts it to seconds.
- **Event-driven microservices** — Services react to events (`OrderPlaced`, `PaymentReceived`) instead of calling each other directly.
- **IoT / sensor telemetry** — Devices emit a constant stream of readings; streaming systems ingest, filter, and aggregate them as they flow in.
- **Log and metric aggregation** — Collecting logs and metrics from many services into one place with minimal delay.

If none of that is needed — if a daily refresh is fine — batch is simpler and usually the right call.

---

## Where Kafka Fits

**Apache Kafka** is the most widely used platform for building streaming pipelines. It sits in the middle of the architecture: producers write events into Kafka, consumers read them out — reliably, at scale, and with the ability to replay history. Almost everything else in these notes is about how Kafka makes that work.

---

## Key Takeaways

- Batch processes a bounded dataset on a schedule; streaming processes an unbounded flow of events continuously.
- Streaming doesn't replace batch — most architectures use both.
- The streaming abstraction is an immutable, ordered, replayable event stream, not a table.
- Streaming is worth its extra complexity when reacting quickly to each event has real value (fraud, real-time dashboards, CDC, IoT).
- Kafka is the de facto platform for moving streaming data between producers and consumers.
