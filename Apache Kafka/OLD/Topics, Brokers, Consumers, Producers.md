# Topics, Brokers, Consumers, Producers

These are the four main components of any Kafka system. Understanding how they interact — and the distinction between Kafka's logical and physical architecture — is foundational to working with the platform.

---

## Producers

A **producer** is any application that writes (publishes) messages to a Kafka topic.

### What Producers Do

- Serialize data into bytes (using a configured serializer — String, JSON, Avro, etc.).
- Determine which partition a message should go to (based on key hash, round-robin, or custom logic).
- Send messages to the **partition leader** on the appropriate broker.
- Handle acknowledgements and retries.

### Key Behaviors

- Producers don't need to know about consumers. They publish to a topic and move on.
- Producers can send messages **synchronously** (wait for acknowledgement) or **asynchronously** (fire and forget, with optional callbacks).
- Batching: producers accumulate messages in memory and send them in batches to reduce network overhead.

```
Producer → [serialize] → [partition] → [batch] → Broker (partition leader)
```

---

## Topics

A **topic** is the logical channel that connects producers and consumers. It's a named category of messages.

### Logical View

From a producer's or consumer's perspective, a topic is a single stream of messages:

```
Producer  →  topic: "orders"  →  Consumer
```

### Physical View

Under the hood, a topic is split into **partitions**, and each partition is a separate ordered log hosted on one or more brokers:

```
topic: "orders"
  ├── partition 0  →  broker 1 (leader), broker 2 (replica)
  ├── partition 1  →  broker 2 (leader), broker 3 (replica)
  └── partition 2  →  broker 3 (leader), broker 1 (replica)
```

### Topic Configuration

Each topic carries its own configuration, including:

- **Partition count** — How many partitions the topic has.
- **Replication factor** — How many copies of each partition exist.
- **Retention policy** — How long or how much data to keep.
- **Cleanup policy** — `delete` (remove old segments) or `compact` (keep latest per key).
- **`min.insync.replicas`** — Minimum ISR size for a write to succeed when using `acks=all`.

---

## Brokers

A **broker** is a single Kafka server process. It receives messages from producers, stores them on disk, and serves them to consumers.

### What a Broker Does

- Stores partition data as log segment files on disk.
- Serves as the **partition leader** for some partitions and a **follower** for others.
- Handles produce requests (writes) and fetch requests (reads).
- Replicates data to and from other brokers.
- Reports metadata (topic/partition mapping, leadership info) to clients.

### Brokers in a Cluster

Multiple brokers form a **Kafka cluster**. The cluster distributes partitions across brokers for load balancing and fault tolerance.

```
Kafka Cluster
  ├── Broker 0  (id=0, host=kafka-0:9092)
  ├── Broker 1  (id=1, host=kafka-1:9092)
  └── Broker 2  (id=2, host=kafka-2:9092)
```

- Each broker is identified by a unique integer **broker ID**.
- Clients connect to any broker (the **bootstrap server**) to discover cluster metadata, then communicate directly with the brokers that lead the relevant partitions.
- There is no single "master" broker. Leadership is distributed per-partition.

### Controller Broker

One broker is elected as the **controller**. The controller is responsible for:

- Assigning partition leaders when brokers join or leave the cluster.
- Monitoring broker health.
- Triggering partition reassignment.

If the controller goes down, another broker is elected.

---

## Consumers

A **consumer** is any application that reads (subscribes to) messages from one or more Kafka topics.

### What Consumers Do

- Subscribe to one or more topics.
- Poll the broker for new messages.
- Deserialize the bytes back into usable objects.
- Process the messages.
- Commit offsets to track progress.

### Consumer Groups

Consumers are organized into **consumer groups**. This is Kafka's mechanism for parallel consumption.

- Each consumer in a group is assigned a subset of the topic's partitions.
- Each partition is consumed by **exactly one** consumer in the group.
- If there are more consumers than partitions, some consumers sit idle.
- If a consumer in the group fails, its partitions are **rebalanced** to the remaining consumers.

```
topic: "orders" (3 partitions)

Consumer Group: "order-service"
  ├── Consumer A  ←  partition 0
  ├── Consumer B  ←  partition 1
  └── Consumer C  ←  partition 2
```

### Multiple Consumer Groups

Different consumer groups consume the same topic independently. Each group maintains its own offsets.

```
topic: "orders"
  ├── Consumer Group: "order-service"     (reads all messages)
  ├── Consumer Group: "analytics-service" (reads all messages independently)
  └── Consumer Group: "audit-service"     (reads all messages independently)
```

This is the power of Kafka's publish-subscribe model — the same data serves multiple downstream systems without the producer knowing or caring.

---

## How the Components Interact

Here's the end-to-end flow:

```
1. Producer serializes a record and sends it to topic "orders"
2. Kafka routes it to partition 1 based on the message key
3. Broker 2 (leader of partition 1) writes it to disk at offset 500
4. Broker 3 (follower of partition 1) replicates it
5. Consumer B (assigned partition 1 in group "order-service") polls and receives the record
6. Consumer B processes it and commits offset 501
```

### Logical vs Physical Architecture

| Concept | Logical View | Physical View |
|---|---|---|
| **Topic** | A named stream of messages | A set of partitions distributed across brokers |
| **Producer** | Sends to a topic | Sends to specific partition leaders on specific brokers |
| **Consumer** | Reads from a topic | Reads from assigned partitions on specific brokers |
| **Consumer Group** | A team of consumers sharing the work | A set of consumers with a partition assignment protocol |
| **Cluster** | "Kafka" | Multiple broker processes coordinated by a controller |

Clients (producers and consumers) work with the logical model — they reference topics by name. Kafka's client libraries handle the physical details: discovering brokers, finding partition leaders, managing connections, and rebalancing assignments.

---

## Key Takeaways

- **Producers** write to topics without knowledge of consumers.
- **Topics** are logical channels backed by distributed, replicated partitions.
- **Brokers** are the servers that store and serve data; a cluster is a group of brokers.
- **Consumers** read from topics, organized into consumer groups for parallel processing.
- Multiple consumer groups can independently consume the same topic — this is Kafka's pub-sub model.
- Clients interact with the logical layer (topics and groups); the Kafka libraries abstract the physical layer (brokers, partitions, leaders).
