# Kafka Fundamentals

A handful of concepts show up in everything Kafka does: **messages**, **topics**, **partitions**, **offsets**, and **replication**. Get these straight and the rest of Kafka is mostly detail.

---

## Messages (Records)

A **message** — also called a **record** — is the basic unit of data in Kafka. Each one has:

- **Key** — optional. Used to decide which partition the message goes to (more on that below). Can be null.
- **Value** — the payload: the actual data, often a JSON string, but to Kafka it's just bytes.
- **Timestamp** — when the message was produced (set by the producer or the broker).
- **Headers** — optional key/value metadata, useful for things like tracing or routing without touching the payload.

Kafka treats the key and value as opaque byte arrays — it never looks inside them. Turning your objects into bytes (and back) is the producer's and consumer's job, not the broker's.

---

## Topics

A **topic** is a named stream of messages — a category or channel. Producers write to a topic; consumers read from a topic. Examples: `orders`, `user-clicks`, `sensor-readings`. A single cluster can hold thousands of topics.

A topic is **append-only**: you add messages to the end, you never update or delete an individual message. And a topic is a *logical* thing — physically, it's made of one or more **partitions**.

---

## Partitions

A **partition** is an ordered, immutable sequence of messages — a log. Each topic is split into one or more partitions, and each partition lives on a broker's disk.

Partitions exist for three reasons:

- **Parallelism** — within a consumer group, each partition is read by a different consumer, so more partitions means more consumers can work at once. (This is the parallelism ceiling we mentioned in the pub-sub notes.)
- **Ordering** — Kafka guarantees order *within* a partition. There's **no ordering guarantee across partitions**.
- **Distribution** — partitions are spread across the brokers in the cluster, spreading out storage and load.

### How a message lands in a partition

When a producer sends a message:

- **If it has a key:** Kafka hashes the key and uses that to pick a partition. The same key always goes to the same partition. This is how you keep all of a given customer's events (or a given device's readings) in order — give them the same key.
- **If the key is null:** Kafka spreads messages across partitions roughly evenly (it batches to one partition for a while, then rotates). Order across the topic isn't preserved, but for many use cases that's fine.

```
topic "orders", 3 partitions:

  partition 0:  [msg] [msg] [msg] [msg] ...
  partition 1:  [msg] [msg] ...
  partition 2:  [msg] [msg] [msg] [msg] [msg] ...

  key "customer-42"  --hash-->  always partition 1
```

One practical note: you can **increase** a topic's partition count later, but you can't decrease it — and increasing it changes which partition existing keys hash to, which breaks per-key ordering going forward. So pick a reasonable count up front.

---

## Offsets

An **offset** is a sequential integer that identifies a message's position *within a partition*. Offsets start at 0 and go up by one for each new message.

```
partition 0:  [0] [1] [2] [3] [4] [5] [6] ...
partition 1:  [0] [1] [2] [3] ...
partition 2:  [0] [1] [2] [3] [4] [5] [6] [7] [8] ...
```

A few things to internalize:

- Offsets are unique **within a partition**, not across partitions. Offset 4 in partition 0 has nothing to do with offset 4 in partition 1.
- Once assigned, a message's offset never changes.
- A consumer tracks where it is by remembering its **committed offset** for each partition — "I've successfully processed up through here." If it crashes and restarts, it resumes from that point. This is how Kafka knows where each consumer group left off, and it's why two different groups can be at completely different positions in the same topic.

---

## Replication

Kafka stays available when machines fail because each partition is **replicated** — copied onto multiple brokers.

- Each partition has one **leader** replica and some number of **follower** replicas, on different brokers.
- All reads and writes for a partition go through its leader.
- Followers continuously copy new data from the leader, staying in sync.
- If the leader's broker dies, Kafka promotes one of the in-sync followers to be the new leader. Producers and consumers reconnect to it, usually without you noticing more than a brief hiccup.

The **replication factor** is a per-topic setting — how many copies of each partition exist:

- **1** — no redundancy. Lose that broker, lose that data. Fine for a local sandbox; never for production.
- **2** — survives one broker failure, but with no margin: while you're down to one copy (a failure, or a rolling restart), the next problem loses data.
- **3** — the common production choice. It tolerates a broker failure *and* still leaves a backup copy, and it gives you headroom to take a broker offline for maintenance without running unprotected.

The replication factor can't be larger than the number of brokers — on a single-broker dev setup, it has to be 1.

---

## Retention

Kafka keeps messages based on a **retention policy**, *not* based on whether they've been read. By default a topic keeps messages for **7 days**; after that, old data ages out. You can also cap retention by size. The point: a message sticking around has nothing to do with whether a consumer has seen it — which is exactly why replay works.

---

## Putting It Together

A message flowing through Kafka, end to end:

1. A producer sends a message with key `customer-42` to topic `orders`.
2. Kafka hashes the key and routes it to **partition 1**.
3. The leader broker for partition 1 appends it at **offset 1047** and writes it to disk.
4. The follower replicas copy it (replication factor 3 → 3 copies total).
5. A consumer in the `fulfillment` group reads it, processes it, and commits **offset 1048** as its new position.
6. A few days later, retention expires and that old segment of the log is deleted.

---

## Key Takeaways

- A message is a key/value pair with a timestamp and optional headers; Kafka treats the contents as opaque bytes.
- A topic is a logical, append-only stream; partitions are the physical, ordered logs it's made of.
- A message's key decides its partition — same key, same partition, preserved order; null key spreads evenly.
- An offset is a per-partition position number; consumers track progress by committing offsets.
- Replication (commonly factor 3) keeps data safe and the cluster available when a broker fails.
- Retention is time/size based and independent of consumption — that's what makes replay possible.
