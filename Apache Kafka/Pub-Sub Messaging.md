# Pub-Sub Messaging

Before Kafka, the question is: how should systems pass data to each other? Two patterns dominate, and understanding why Kafka picks the one it does explains a lot about how Kafka behaves.

---

## Point-to-Point vs Publish-Subscribe

**Point-to-point (a queue):** a producer puts a message on a queue, one consumer takes it off, and it's gone. Each message is delivered to exactly one receiver. This is great for work distribution — think a job queue — but it has a hard limit: if two different systems both need the same message, a plain queue can't do it. You end up duplicating queues, or wiring producers directly to every consumer that might care. That wiring grows messy fast: every new consumer means changing the producer.

**Publish-subscribe (pub-sub):** a producer *publishes* a message to a named **topic** without knowing or caring who will read it. Any number of *subscribers* can read from that topic independently. The producer is decoupled from the consumers — add a new consumer and the producer doesn't change at all.

That decoupling is the whole point. The producer's job is "this happened, here it is." Who reacts, and how, is not its problem.

---

## Kafka's Hybrid Model

Kafka is pub-sub, but with a twist that makes it scale: **consumer groups**.

- **Across consumer groups, Kafka behaves like pub-sub.** Every group gets every message. An `orders` topic can feed a fulfillment group, an analytics group, and an audit group — each reads all the orders, independently, none aware of the others.
- **Within a single consumer group, Kafka behaves like point-to-point.** The group's consumers split the work; each message is handled by exactly one consumer in that group.

```
                          ┌── Consumer Group: "fulfillment" ──┐
                          │  Consumer 1  ← partitions 0, 1     │  reads every message
Producer → Topic "orders" │  Consumer 2  ← partitions 2, 3     │
                          └────────────────────────────────────┘
                          ┌── Consumer Group: "analytics" ────┐
                          │  Consumer 1  ← partitions 0–3      │  reads every message,
                          └────────────────────────────────────┘  independently
```

So you get broadcast *between* teams and load-balancing *within* a team, from the same topic, with no coordination between the teams.

---

## Consumer Groups and Partitions

A **consumer group** is a set of consumers that cooperate to read a topic. It's identified by a `group.id` string — consumers that share a `group.id` are in the same group.

Kafka splits each topic into **partitions** (more on these in the next notes). The rule for assignment within a group is simple:

- Each partition is assigned to **exactly one** consumer in the group.
- A consumer can be assigned multiple partitions.
- If there are **more consumers than partitions**, the extras sit idle — there's nothing left to assign them.

| Partitions | Consumers in group | Result |
|---|---|---|
| 3 | 1 | The one consumer reads all 3 partitions |
| 3 | 3 | One partition per consumer — full parallelism |
| 3 | 5 | 3 consumers active, 2 idle |

This is why **partition count sets the ceiling on parallelism** for a topic. You can't have more working consumers in a group than there are partitions.

### Rebalancing

When group membership changes — a consumer joins, leaves, or crashes — Kafka **rebalances**: it reassigns the partitions across whatever consumers are now present. There's a brief pause while this happens, and then each consumer picks up from the last position that was committed for its newly assigned partitions. The upshot: if a consumer dies, its partitions automatically get covered by the survivors. That's the fault tolerance built into the group model.

---

## Two Patterns You'll See Constantly

**Fan-out — one topic, many groups.** Several independent systems each consume the full stream:

```
topic: "orders"
  → group: "fulfillment"    (ships the order)
  → group: "analytics"      (counts revenue)
  → group: "notifications"  (emails a confirmation)
```

**Scale-out — one group, many consumers.** Add consumers to a group (up to the partition count) to process a high-volume topic faster:

```
topic: "clicks" (8 partitions)
  → group: "click-aggregator"
       Consumer 1: partitions 0,1   Consumer 2: partitions 2,3
       Consumer 3: partitions 4,5   Consumer 4: partitions 6,7
```

---

## Key Takeaways

- Point-to-point delivers each message to one consumer; pub-sub broadcasts to all subscribers and decouples producers from consumers.
- Kafka is pub-sub *across* consumer groups and point-to-point *within* a consumer group.
- Inside a group, each partition goes to exactly one consumer — so the number of partitions limits how many consumers can work in parallel.
- If a consumer fails, Kafka rebalances its partitions onto the remaining consumers in the group.
- Fan-out (many groups on one topic) and scale-out (many consumers in one group) are the two everyday patterns.
