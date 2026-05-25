# Pub-Sub Messaging

Kafka implements the **publish-subscribe (pub-sub)** messaging pattern. Producers publish messages to topics without knowing who will read them. Consumers subscribe to topics and process messages independently. This decoupling is what makes Kafka powerful for building event-driven architectures.

---

## The Pub-Sub Pattern

In a traditional point-to-point queue, a message is consumed by exactly one receiver and then deleted. In pub-sub, a message is broadcast to all subscribers.

Kafka's model is a hybrid:

- **Across consumer groups** — pub-sub. Every consumer group receives every message.
- **Within a consumer group** — point-to-point. Each message is processed by exactly one consumer in the group.

```
                        ┌── Consumer Group A ──┐
                        │  Consumer 1 (P0, P1) │  ← reads all messages
Producer → Topic ──────│  Consumer 2 (P2, P3) │
                        └──────────────────────┘
                        ┌── Consumer Group B ──┐
                        │  Consumer 1 (P0–P3)  │  ← reads all messages independently
                        └──────────────────────┘
```

This means the same topic can serve an order processing service, an analytics pipeline, and an audit logger — each as a separate consumer group — without any coordination between them.

---

## Consumer Groups

A **consumer group** is a set of consumers that cooperate to consume a topic. The group is identified by a `group.id` string.

### Partition Assignment

- Kafka assigns each partition to exactly one consumer in the group.
- A consumer can be assigned multiple partitions.
- If there are more consumers than partitions, the extras sit idle (standby).

| Partitions | Consumers in Group | Assignment |
|---|---|---|
| 4 | 2 | Consumer A: P0, P1; Consumer B: P2, P3 |
| 4 | 4 | One partition per consumer |
| 4 | 6 | Four consumers active, two idle |

### Rebalancing

When the group membership changes — a consumer joins, leaves, or crashes — Kafka triggers a **rebalance**. During a rebalance:

1. All consumers in the group temporarily stop processing.
2. Kafka reassigns partitions across the updated set of consumers.
3. Each consumer resumes from its last committed offset for its newly assigned partitions.

Rebalancing ensures fault tolerance but introduces a brief pause. The **cooperative sticky assignor** (default in newer Kafka versions) minimizes disruption by only reassigning partitions that must move.

### Assignment Strategies

| Strategy | Behavior |
|---|---|
| **RangeAssignor** | Assigns contiguous ranges of partitions to each consumer, per topic. |
| **RoundRobinAssignor** | Distributes partitions across consumers in round-robin order. |
| **StickyAssignor** | Like round-robin, but tries to preserve existing assignments during rebalance. |
| **CooperativeStickyAssignor** | Incremental rebalancing — only moves partitions that need to move. Recommended. |

Set via the consumer config:

```properties
partition.assignment.strategy=org.apache.kafka.clients.consumer.CooperativeStickyAssignor
```

---

## Offset Management

Each consumer group tracks its position in each partition via **committed offsets**. This is how Kafka knows where a consumer left off.

### Where Offsets Are Stored

Offsets are stored in the internal topic `__consumer_offsets`. This is a compacted topic — Kafka retains the latest offset per (group, topic, partition) tuple.

### Commit Strategies

**Auto-commit (default):**

```properties
enable.auto.commit=true
auto.commit.interval.ms=5000
```

The consumer automatically commits offsets every 5 seconds. Simple but risky — if the consumer crashes after processing a message but before the next auto-commit, the message will be reprocessed on restart.

**Manual synchronous commit:**

```java
while (true) {
    ConsumerRecords<String, String> records = consumer.poll(Duration.ofMillis(100));
    for (ConsumerRecord<String, String> record : records) {
        process(record);
    }
    consumer.commitSync();  // Blocks until offsets are committed
}
```

**Manual asynchronous commit:**

```java
consumer.commitAsync((offsets, exception) -> {
    if (exception != null) {
        log.error("Commit failed for offsets: {}", offsets, exception);
    }
});
```

**Commit specific offsets:**

```java
Map<TopicPartition, OffsetAndMetadata> offsets = new HashMap<>();
offsets.put(
    new TopicPartition("orders", 0),
    new OffsetAndMetadata(lastProcessedOffset + 1)
);
consumer.commitSync(offsets);
```

---

## Delivery Semantics

The combination of producer `acks` settings, consumer offset management, and idempotency determines the delivery guarantee.

### At-Most-Once

Messages may be lost but are never reprocessed.

- Consumer commits offsets **before** processing.
- If the consumer crashes after committing but before finishing processing, those messages are skipped on restart.

```
commit offset → process message → (crash here = message lost)
```

### At-Least-Once

Messages are never lost but may be reprocessed (duplicated).

- Consumer commits offsets **after** processing.
- If the consumer crashes after processing but before committing, it replays from the last committed offset and reprocesses some messages.

```
process message → commit offset → (crash here = message reprocessed)
```

This is the **most common** pattern. Design consumers to be **idempotent** — processing the same message twice should produce the same result.

### Exactly-Once

Each message is processed exactly one time. This is the hardest guarantee to achieve and requires coordination between the producer and consumer.

**Kafka supports exactly-once semantics (EOS) through two mechanisms:**

**1. Idempotent Producer**

```properties
enable.idempotence=true
```

The broker deduplicates messages from the same producer based on a producer ID and sequence number. This prevents duplicates from producer retries.

**2. Transactional API**

For end-to-end exactly-once (consume → process → produce):

```java
// Producer configuration
props.put("transactional.id", "my-transactional-id");

producer.initTransactions();

while (true) {
    ConsumerRecords<String, String> records = consumer.poll(Duration.ofMillis(100));

    producer.beginTransaction();
    try {
        for (ConsumerRecord<String, String> record : records) {
            // Process and produce to output topic
            producer.send(new ProducerRecord<>("output-topic", record.key(), transform(record.value())));
        }

        // Commit consumer offsets as part of the transaction
        producer.sendOffsetsToTransaction(
            currentOffsets(records),
            consumer.groupMetadata()
        );

        producer.commitTransaction();
    } catch (Exception e) {
        producer.abortTransaction();
    }
}
```

The transactional API atomically commits the output records and the consumer offsets — either both succeed or neither does.

| Semantic | Message Loss? | Duplicates? | Complexity |
|---|---|---|---|
| At-most-once | Possible | No | Low |
| At-least-once | No | Possible | Low |
| Exactly-once | No | No | High (requires transactions or idempotent consumers) |

---

## Practical Patterns

### Fan-Out (One Topic, Multiple Groups)

Multiple independent services consume the same topic:

```
topic: "orders"
  → group: "fulfillment"   (processes orders for shipping)
  → group: "analytics"     (aggregates order metrics)
  → group: "notifications" (sends confirmation emails)
```

### Load Balancing (One Group, Multiple Consumers)

Scale consumption by adding consumers to a group:

```
topic: "orders" (8 partitions)
  → group: "fulfillment"
      Consumer 1: P0, P1
      Consumer 2: P2, P3
      Consumer 3: P4, P5
      Consumer 4: P6, P7
```

### Replay

A new consumer group starts from the beginning of the topic to rebuild state:

```properties
auto.offset.reset=earliest
```

Or an existing group resets its offsets:

```bash
kafka-consumer-groups.sh --bootstrap-server localhost:9092 \
  --group analytics \
  --topic orders \
  --reset-offsets --to-earliest \
  --execute
```

---

## Key Takeaways

- Kafka is pub-sub across consumer groups and point-to-point within a consumer group.
- Consumer groups enable parallel consumption; partition count limits maximum parallelism.
- Offset management strategy determines delivery semantics: at-most-once, at-least-once, or exactly-once.
- At-least-once with idempotent consumers is the most practical pattern for most applications.
- The transactional API provides end-to-end exactly-once when consuming, transforming, and producing within Kafka.
