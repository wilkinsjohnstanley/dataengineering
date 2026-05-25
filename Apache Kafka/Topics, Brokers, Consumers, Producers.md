# Topics, Brokers, Consumers, Producers

Four words come up constantly in Kafka: **producer**, **topic**, **broker**, **consumer**. Each of the earlier notes touched on them; this one puts them side by side and shows how they fit together — including the useful distinction between Kafka's *logical* view and its *physical* view.

---

## Producers

A **producer** is any application that writes (publishes) messages to a topic.

A producer:

- Turns its data into bytes (serialization — String, JSON, etc.).
- Decides which partition each message goes to (by key hash, or spread evenly if there's no key).
- Sends the message to the **leader broker** for that partition.
- Gets back an acknowledgement, and retries automatically on transient failures.

The important behavior: **a producer doesn't know or care about consumers.** It publishes to a topic and moves on. It also batches messages internally before sending, to cut down on network round-trips.

```
Producer → [serialize] → [pick partition] → [batch] → Broker (partition leader)
```

---

## Topics

A **topic** is the named channel that connects producers and consumers.

From a producer's or consumer's point of view, a topic is just a single stream of messages:

```
Producer  →  topic: "orders"  →  Consumer
```

Under the hood, that topic is split into **partitions**, each one an ordered log living on one or more brokers:

```
topic: "orders"
  ├── partition 0  →  leader on broker 1, replica on broker 2
  ├── partition 1  →  leader on broker 2, replica on broker 3
  └── partition 2  →  leader on broker 3, replica on broker 1
```

Each topic has its own settings — most importantly its **partition count** (how many partitions) and **replication factor** (how many copies of each partition), plus a **retention** policy (how long messages are kept).

---

## Brokers

A **broker** is a single Kafka server. It receives messages from producers, stores them on disk, and serves them to consumers.

A broker:

- Stores partition data as log files on disk.
- Acts as **leader** for some partitions and **follower** for others.
- Handles writes (from producers) and reads (from consumers).
- Replicates data to and from other brokers.
- Tells clients which broker leads which partition.

Several brokers form a **cluster**:

```
Kafka Cluster
  ├── Broker 0  (id=0)
  ├── Broker 1  (id=1)   ← one broker is also the "controller"
  └── Broker 2  (id=2)
```

Each broker has a unique **broker ID**. Clients connect to any broker (the **bootstrap server**) to discover the layout, then talk directly to the relevant leaders. There's no master broker — leadership is spread per-partition. One broker is elected **controller**, a background role that assigns partition leaders when brokers come and go; if it dies, another is elected.

---

## Consumers

A **consumer** is any application that reads (subscribes to) messages from one or more topics.

A consumer:

- Subscribes to one or more topics.
- Polls the broker for new messages.
- Turns the bytes back into usable data (deserialization).
- Processes the messages.
- Commits its **offset** to record how far it's gotten.

### Consumer Groups

Consumers are organized into **consumer groups** — Kafka's mechanism for parallel reading:

- Each consumer in a group is assigned a subset of the topic's partitions.
- Each partition is read by **exactly one** consumer in the group.
- More consumers than partitions → the extras sit idle.
- If a consumer fails, its partitions are **rebalanced** onto the survivors.

```
topic: "orders" (3 partitions)

Consumer Group: "fulfillment"
  ├── Consumer A  ←  partition 0
  ├── Consumer B  ←  partition 1
  └── Consumer C  ←  partition 2
```

Different consumer groups read the same topic independently, each with its own offsets:

```
topic: "orders"
  ├── group "fulfillment"    (reads everything)
  ├── group "analytics"      (reads everything, independently)
  └── group "audit"          (reads everything, independently)
```

That's Kafka's pub-sub model in action — one topic, many consumers, no coordination needed and the producer none the wiser.

---

## How They Interact — and Logical vs Physical

End to end:

```
1. Producer serializes a record and sends it to topic "orders"
2. Kafka routes it to partition 1 (based on the message key)
3. Broker 2 (leader of partition 1) appends it to disk at offset 500
4. Broker 3 (follower of partition 1) replicates it
5. Consumer B (assigned partition 1 in group "fulfillment") polls and gets it
6. Consumer B processes it and commits offset 501
```

The same picture, two ways of looking at it:

| Concept | Logical view | Physical view |
|---|---|---|
| **Topic** | A named stream of messages | A set of partitions spread across brokers |
| **Producer** | Writes to a topic | Writes to specific partition leaders on specific brokers |
| **Consumer** | Reads from a topic | Reads assigned partitions from specific brokers |
| **Consumer group** | A team sharing the work | Consumers with a partition-assignment protocol and a rebalance mechanism |
| **Cluster** | "Kafka" | Multiple broker processes, one acting as controller |

We mostly work in the **logical** view — we name a topic, name a group, and send or read. Kafka's client libraries handle the **physical** side: finding brokers, locating partition leaders, managing connections, rebalancing.

---

## Key Takeaways

- **Producers** write to topics and don't know about consumers.
- **Topics** are logical channels backed by distributed, replicated partitions.
- **Brokers** are the servers that store and serve data; a cluster is a group of brokers, one acting as controller.
- **Consumers** read from topics, organized into consumer groups for parallel processing; if one fails, its partitions rebalance to the others.
- Multiple consumer groups consume the same topic independently — that's the pub-sub model.
- We work with the logical layer (topic and group names); the client libraries handle the physical layer (brokers, partitions, leaders).
