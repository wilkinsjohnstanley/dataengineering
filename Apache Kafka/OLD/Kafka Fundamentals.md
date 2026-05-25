# Kafka Fundamentals

This document covers the core data concepts in Kafka: how messages are structured, how they're organized into partitions and topics, and how the system ensures durability through replication and retention. Understanding these primitives is essential before working with the APIs.

---

## Messages (Records)

A **message** (also called a **record**) is the basic unit of data in Kafka. Every message consists of:

| Field | Description |
|---|---|
| **Key** | Optional. Used for partitioning — messages with the same key go to the same partition. Can be null. |
| **Value** | The payload. This is the actual data (a JSON string, an Avro record, a byte array, etc.). |
| **Timestamp** | Set by the producer or the broker, depending on configuration. Used for time-based operations. |
| **Headers** | Optional key-value metadata pairs. Useful for tracing, routing, or tagging without modifying the payload. |

Messages are opaque byte arrays to Kafka — the broker doesn't parse or inspect them. Serialization and deserialization are the producer's and consumer's responsibility.

### Message Size

The default maximum message size is **1 MB** (`message.max.bytes`). This can be increased, but large messages degrade throughput and increase memory pressure. For large payloads, the common pattern is to store the data externally (S3, HDFS) and send a reference in the Kafka message.

---

## Topics

A **topic** is a named, logical feed of messages — think of it as a category or channel. Producers write to a topic; consumers read from a topic.

- Topics are identified by name (e.g., `orders`, `user-clicks`, `sensor-readings`).
- A single Kafka cluster can have thousands of topics.
- Topics are append-only — you cannot update or delete individual messages.

A topic is purely a logical concept. Physically, it's composed of one or more **partitions**.

---

## Partitions

A **partition** is an ordered, immutable sequence of messages. Each topic is divided into one or more partitions, and each partition lives on a single broker's disk as a directory of log segment files.

### Why Partitions Matter

- **Parallelism** — Each partition can be read by a different consumer in a group, enabling horizontal scaling of consumption.
- **Ordering** — Kafka guarantees message order *within* a partition, but not *across* partitions.
- **Distribution** — Partitions are spread across brokers, distributing storage and throughput load.

### How Messages Map to Partitions

When a producer sends a message:

1. **Key is provided** — Kafka hashes the key and assigns the message to `hash(key) % num_partitions`. Messages with the same key always land in the same partition (assuming partition count doesn't change).
2. **Key is null** — Kafka uses a sticky partitioner that batches messages to the same partition for efficiency, rotating periodically.
3. **Custom partitioner** — The producer can implement a custom `Partitioner` class to control assignment.

### Choosing a Partition Count

There's no universal right answer, but here are guidelines:

- More partitions = more parallelism (up to the number of consumers in a group).
- More partitions = more open file handles, more memory, and longer leader elections.
- A common starting point: **start with 6–12 partitions** per topic and adjust based on throughput requirements.
- Partitions can be increased after creation, but **cannot be decreased** — and increasing them breaks key-based ordering guarantees for existing keys.

---

## Offsets

An **offset** is a sequential, per-partition integer that uniquely identifies each message within a partition. Offsets start at 0 and increment by 1 for each new message.

```
Partition 0:  [0] [1] [2] [3] [4] [5] [6] ...
Partition 1:  [0] [1] [2] [3] ...
Partition 2:  [0] [1] [2] [3] [4] [5] [6] [7] [8] ...
```

Key properties of offsets:

- Offsets are **unique within a partition** but not across partitions.
- Offsets are **immutable** — once assigned, a message's offset never changes.
- Consumers track their position in each partition by storing the **committed offset** — the offset of the last message they've successfully processed.
- If a consumer crashes and restarts, it resumes from its last committed offset.

Offsets are stored in a special internal topic called `__consumer_offsets`.

---

## Replication

Kafka achieves fault tolerance through **replication**. Each partition is replicated across multiple brokers.

### How Replication Works

- Each partition has one **leader** and zero or more **followers** (replicas).
- All reads and writes go through the leader.
- Followers continuously fetch data from the leader to stay in sync.
- A follower that is fully caught up is part of the **In-Sync Replica set (ISR)**.

### Replication Factor

The **replication factor** is a per-topic setting that determines how many copies of each partition exist across the cluster.

- **Replication factor 1** — No redundancy. If the broker dies, data is lost.
- **Replication factor 2** — Survives one broker failure.
- **Replication factor 3** — The standard production setting. Survives two broker failures (though only one at a time without ISR shrinkage).

The replication factor cannot exceed the number of brokers in the cluster.

### Leader Election

If a partition leader goes down, Kafka elects a new leader from the ISR. This happens automatically and is typically transparent to producers and consumers (after a brief delay).

The `min.insync.replicas` setting controls how many replicas must acknowledge a write before it's considered committed. Combined with `acks=all` on the producer, this prevents data loss even during broker failures.

---

## Retention

Kafka retains messages based on configurable policies — it doesn't delete data just because it's been consumed.

### Time-Based Retention

- **`retention.ms`** — How long messages are kept. Default is **7 days** (604800000 ms).
- After the retention period, old log segments are eligible for deletion.

### Size-Based Retention

- **`retention.bytes`** — Maximum size per partition. When exceeded, the oldest segments are deleted.
- Default is **-1** (unlimited).

### Log Compaction

An alternative to time/size-based deletion. With **log compaction**, Kafka retains at least the **last message for each key** in a topic. Older messages with the same key are removed during compaction.

This is ideal for changelog-style topics where we only need the latest state per entity (e.g., the latest address for each customer).

| Retention Policy | Deletes Based On | Use Case |
|---|---|---|
| Time-based | Age of message | Event logs, metrics, clickstreams |
| Size-based | Total partition size | Bounded storage budgets |
| Compaction | Superseded keys | Changelogs, stateful snapshots |

---

## Putting It Together

Here's how these concepts relate in a running system:

1. A producer sends a message (with key `user-42`) to the topic `orders`.
2. Kafka hashes the key and routes the message to **partition 3**.
3. The message is appended at **offset 1047** in partition 3.
4. The leader broker writes the message to disk and replicates it to 2 followers (replication factor 3).
5. A consumer in a consumer group reads the message, processes it, and commits **offset 1048** as its new position.
6. After 7 days, the log segment containing offset 1047 is eligible for deletion (time-based retention).

---

## Key Takeaways

- A message is a key-value pair with a timestamp and optional headers.
- Topics are logical channels; partitions are the physical, ordered logs.
- Offsets are per-partition sequence numbers that consumers use to track their position.
- Replication (typically factor 3) provides fault tolerance; ISR and `min.insync.replicas` control durability guarantees.
- Retention is independent of consumption — messages live until the retention policy removes them.
