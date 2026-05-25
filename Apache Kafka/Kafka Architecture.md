# Kafka Architecture

The previous notes covered Kafka's data concepts. This one covers the *machines*: how brokers form a cluster, who's in charge, and how a message physically travels from a producer to a consumer. The goal here is a solid mental model, not operations-level detail.

---

## The Cluster: Brokers Working Together

A **broker** is a single Kafka server process. A **cluster** is a group of brokers that collectively store and serve the data.

```
┌───────────────────────────────────────────────────────────┐
│                      Kafka Cluster                        │
│                                                           │
│   ┌────────────┐   ┌────────────┐   ┌────────────┐        │
│   │  Broker 0  │   │  Broker 1  │   │  Broker 2  │        │
│   │            │   │            │   │            │        │
│   │ P0 leader  │   │ P1 leader  │   │ P2 leader  │        │
│   │ P2 replica │   │ P0 replica │   │ P1 replica │        │
│   └────────────┘   └────────────┘   └────────────┘        │
└───────────────────────────────────────────────────────────┘
```

Key points about how a cluster works:

- Each broker has a unique integer **broker ID**.
- Partitions and their replicas are spread across brokers. For one partition a broker is the *leader*; for another, a *follower*. Work is distributed — **there is no single "master" broker** that all traffic flows through.
- A client connects to any broker (the **bootstrap server**) just to discover the cluster's layout — which broker leads which partition — and then talks directly to the right brokers from there.
- One broker is elected the **controller**: a behind-the-scenes role that handles things like picking new partition leaders when a broker joins or leaves. If the controller goes down, another broker takes over. You rarely think about it.

(Internally, the cluster needs a way to agree on metadata and elect that controller. Older Kafka used an external system called ZooKeeper for this; current versions do it themselves. As users, we don't need to care which.)

---

## Data Flow: Produce → Store → Consume

Here's the life of a message, at the level worth knowing:

```
 Producer                    Broker (partition leader)              Consumer
    │                                  │                              │
    │  1. pick a partition             │                              │
    │  2. send the message  ──────────►│                              │
    │                                  │  3. append to the log on disk│
    │                                  │  4. followers copy it ───────┤ (replication)
    │  5. acknowledgement   ◄──────────│                              │
    │                                  │                              │
    │                                  │◄── 6. "give me from offset N"│
    │                                  │  7. send a batch of records ─►│
    │                                  │                              │  8. process them
    │                                  │◄── 9. commit offset ─────────│
```

1–2. The producer decides which partition the message belongs to (by key hash, or spread evenly if no key) and sends it to that partition's **leader** broker.
3. The leader appends the message to the end of the partition's log on disk and assigns it the next offset.
4. Follower brokers pull the new message from the leader and append it to their own copies.
5. Once the configured number of replicas have the message, the leader acknowledges to the producer.
6–7. A consumer asks the leader for messages starting at a given offset; the broker returns a batch (often straight from the OS cache, which is part of why Kafka is fast).
8–9. The consumer processes the batch and commits its new offset so it knows where to resume.

That's the whole loop. Producers append to logs; consumers read forward through logs; replication keeps spare copies.

---

## Why This Design Is Fast and Durable

- **Sequential disk I/O** — appending to and reading from a log file in order is about the fastest thing a disk can do.
- **Batching and compression** — producers and consumers move messages in batches, and batches can be compressed, cutting network and disk costs.
- **Replication** — every partition has multiple copies on different brokers, so one dead broker doesn't lose data and the cluster keeps serving.
- **Distributed leadership** — no single broker is a bottleneck or a single point of failure.

---

## Key Takeaways

- A Kafka cluster is a group of brokers; partitions and their replicas are spread across them, with leadership distributed — no single master.
- Clients use a bootstrap broker just to learn the cluster layout, then talk directly to the brokers leading the partitions they need.
- One broker acts as the controller (handles leader elections and the like); if it fails, another takes over automatically.
- Data flow: producer sends to a partition leader → leader appends to its log → followers replicate → consumer fetches forward and commits offsets.
- Speed comes from sequential I/O, batching, and compression; durability and availability come from replication and distributed leadership.
