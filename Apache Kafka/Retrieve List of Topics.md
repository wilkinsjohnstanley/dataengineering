# Retrieve List of Topics

Once a cluster is running, we'll want to see what topics exist and how they're set up. Same tool as before — `kafka-topics.sh` — with `--list` and `--describe`.

---

## List All Topics

```bash
kafka-topics.sh --bootstrap-server localhost:9092 --list
```

Output:

```
__consumer_offsets
greetings
greetings-3p
```

That `__consumer_offsets` entry is an internal topic Kafka uses to store each consumer group's committed offsets. It's always there — ignore it.

---

## Describe a Topic

`--describe` shows the partition layout, replication, and leadership for a topic:

```bash
kafka-topics.sh --bootstrap-server localhost:9092 --describe --topic greetings-3p
```

Output:

```
Topic: greetings-3p   PartitionCount: 3   ReplicationFactor: 1   Configs:
  Topic: greetings-3p   Partition: 0   Leader: 1   Replicas: 1   Isr: 1
  Topic: greetings-3p   Partition: 1   Leader: 1   Replicas: 1   Isr: 1
  Topic: greetings-3p   Partition: 2   Leader: 1   Replicas: 1   Isr: 1
```

Reading that:

- The first line summarizes the topic: **3 partitions**, **replication factor 1**, no non-default configs.
- Each following line is one partition: which broker is its **leader** (handles its reads and writes), the full list of brokers holding a **replica**, and the **Isr** ("in-sync replicas") — the replicas currently caught up with the leader. On a single-broker setup, all three columns just say `1`. On a real cluster you'd see different brokers, and `Isr` matching `Replicas` means everything's healthy.

Leave off `--topic` to describe every topic at once:

```bash
kafka-topics.sh --bootstrap-server localhost:9092 --describe
```

---

## Key Takeaways

- `kafka-topics.sh --list` shows all topic names (including the internal `__consumer_offsets`).
- `kafka-topics.sh --describe --topic <name>` shows partition count, replication factor, and per-partition leader/replica/ISR info; omit `--topic` to describe all topics.
- In the `--describe` output, **Leader** is the broker serving a partition, **Replicas** is everyone holding a copy, and **Isr** is the copies currently in sync.
