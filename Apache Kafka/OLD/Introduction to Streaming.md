# Introduction to Streaming

Streaming is a data processing paradigm where records are handled continuously as they arrive, rather than collected into a batch and processed after the fact. In a world of real-time dashboards, fraud detection, and IoT telemetry, streaming is how we close the gap between "something happened" and "we acted on it."

---

## Batch vs Stream Processing

These are the two fundamental approaches to moving and transforming data. They aren't mutually exclusive — most production architectures use both.

| Dimension | Batch Processing | Stream Processing |
|---|---|---|
| **Trigger** | Scheduled (hourly, daily) | Continuous — processes each event as it arrives |
| **Latency** | Minutes to hours | Milliseconds to seconds |
| **Data scope** | Operates on a bounded, finite dataset | Operates on an unbounded, infinite stream |
| **Complexity** | Simpler to reason about (known start and end) | Must handle late data, ordering, and state |
| **Typical tools** | Spark (batch mode), Hive, traditional ETL | Kafka Streams, Spark Structured Streaming, Flink |

**Batch processing** collects data over a window of time, then processes it all at once. A nightly ETL job that loads yesterday's sales into a warehouse is classic batch.

**Stream processing** ingests and acts on each record (or micro-batch) as it's produced. A credit-card fraud engine that scores every transaction in real time is classic streaming.

---

## The Streaming Data Model

In batch, we think in terms of tables and files — bounded collections of rows. In streaming, the core abstraction is an **event stream**: an append-only, ordered sequence of immutable records.

Key properties of a stream:

- **Unbounded** — There is no defined end. New events keep arriving.
- **Ordered** — Events have a natural time ordering (though they may arrive out of order).
- **Immutable** — Once an event is written, it doesn't change. We may write a new event that supersedes it, but we don't update in place.
- **Replayable** — A well-designed streaming platform lets consumers re-read historical events, not just the latest one.

---

## Common Streaming Use Cases in Data Engineering

### Real-Time ETL / Data Integration

Traditional ETL runs on a schedule. Streaming ETL captures changes from source systems (databases, applications, sensors) and lands them in a data lake or warehouse continuously. This is often called **Change Data Capture (CDC)**.

### Event-Driven Microservices

Services communicate by producing and consuming events rather than making synchronous API calls. An order service publishes an `OrderPlaced` event; inventory, billing, and shipping services each react independently.

### Real-Time Analytics and Dashboards

Aggregating metrics — page views, transaction volumes, error rates — in near real time so dashboards reflect the current state of the system, not yesterday's snapshot.

### Log and Metric Aggregation

Collecting application logs, system metrics, and traces from hundreds of services into a centralized platform (e.g., Elasticsearch, Splunk) with minimal delay.

### Fraud and Anomaly Detection

Scoring individual transactions or sensor readings against a model as they arrive. Batch-based fraud detection means hours of exposure; streaming detection cuts that to seconds.

### IoT and Sensor Data

Devices produce a continuous stream of telemetry. Streaming systems ingest, filter, and aggregate that telemetry before it hits long-term storage.

---

## Where Kafka Fits

Apache Kafka is the most widely adopted platform for building streaming data pipelines. It sits at the center of the architecture: producers write events into Kafka, and consumers read them out — reliably, at scale, and with the ability to replay. We'll dig into Kafka's architecture and APIs in the following notes.

---

## Key Takeaways

- Batch processes bounded datasets on a schedule; streaming processes unbounded data continuously.
- Streaming doesn't replace batch — most architectures use both, sometimes called the **Lambda architecture** (batch + speed layers) or **Kappa architecture** (streaming only).
- The core abstraction is an immutable, ordered, replayable event stream.
- Streaming unlocks use cases — fraud detection, real-time dashboards, CDC — that batch alone cannot serve.
