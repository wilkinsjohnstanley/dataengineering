# Introduction to Kafka

**Apache Kafka** is a distributed event streaming platform — originally built at LinkedIn, open-sourced in 2011, and now the backbone of streaming infrastructure at a huge number of companies. The short version: Kafka is the thing that sits in the middle of a streaming architecture, accepting events from producers and serving them to consumers, reliably and at scale.

---

## What Kafka Actually Is

At its core, Kafka is a **distributed commit log**. Every record written to Kafka is appended to the end of a log, given a sequential number (an **offset**), and written to disk. Consumers read forward through that log at their own pace. That's it — and that simple design is what makes everything else possible.

Because of that design, Kafka plays three roles at once:

1. **A messaging system** — producers publish, consumers subscribe, the two are decoupled (the pub-sub pattern).
2. **A storage system** — the log is durable and kept for a configurable retention period (hours, days, or longer). Reading a message doesn't delete it.
3. **A stream-processing substrate** — other tools (Kafka Streams, ksqlDB, Spark Structured Streaming) build real-time processing on top of Kafka topics.

That combination — messaging *plus* durable storage *plus* a basis for processing — is why people call Kafka a "platform" rather than just a message queue.

---

## Kafka vs a Traditional Message Queue

Kafka is often compared to RabbitMQ, ActiveMQ, or similar. The differences are the reasons people choose Kafka:

| | Traditional message queue | Kafka |
|---|---|---|
| **After a message is read** | Deleted | Kept until the retention policy removes it |
| **Replay** | Not possible once acknowledged | Any consumer can re-read any retained message |
| **Throughput** | Thousands/sec | Millions/sec per cluster |
| **Ordering** | Often none, or per-queue | Guaranteed within a partition |
| **Multiple readers** | Competing consumers (one gets each message) | Consumer groups; many groups read the same data independently |
| **Retention** | Until consumed | Time- or size-based, independent of who has read it |

The key idea: **Kafka doesn't throw messages away when they're read.** That's what makes replay, reprocessing, and adding a brand-new consumer to an existing topic possible — the data is still there.

---

## Where Kafka Sits in a Data Stack

Think of Kafka as the central nervous system for events:

```
  Sources                         Kafka                      Destinations
┌──────────────┐            ┌─────────────────┐          ┌──────────────────┐
│ App services │  produce   │  topic: orders  │ consume  │ Data warehouse   │
│ Databases    │ ─────────► │  topic: clicks  │ ───────► │ Real-time dashbd │
│ Sensors/IoT  │            │  topic: events  │          │ Fraud engine     │
│ App logs     │            └─────────────────┘          │ Search index     │
└──────────────┘                                         └──────────────────┘
```

Producers on the left write events. Kafka holds them durably. Consumers on the right — warehouses, dashboards, microservices, ML models — each read what they need, at their own pace, without the producers knowing.

In practice you don't always run Kafka yourself. Managed, Kafka-compatible services are common: **Confluent Cloud**, **Amazon MSK**, and **Azure Event Hubs** (which speaks the Kafka protocol). They trade some control for not having to operate the cluster.

There's also an ecosystem around the core broker — **Kafka Connect** (pre-built connectors to databases, file systems, etc.), **Kafka Streams** (a library for processing topics in Java/Scala), **ksqlDB** (SQL over streams). You don't need any of it to get started; just know it exists.

---

## Why Kafka Won

- **Throughput** — it writes and reads sequentially from disk, which is fast, and it batches and compresses aggressively.
- **Durability** — every partition is replicated across brokers, so a broker failure doesn't lose data.
- **Scalability** — add brokers and partitions to scale horizontally.
- **Decoupling** — producers and consumers are fully independent; add new consumers without touching anything upstream.
- **Ecosystem and adoption** — the tooling is mature and the talent pool is large.

---

## Key Takeaways

- Kafka is a distributed commit log that doubles as a messaging system, a storage system, and a base for stream processing.
- Unlike a traditional queue, Kafka keeps messages after they're read — enabling replay, reprocessing, and late-joining consumers.
- It sits at the center of an event architecture: producers write, Kafka stores, many consumers read independently.
- Managed options (Confluent Cloud, Amazon MSK, Azure Event Hubs) and an ecosystem (Connect, Streams, ksqlDB) exist, but the core broker is the part that matters first.
