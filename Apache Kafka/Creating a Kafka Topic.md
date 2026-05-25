# Creating a Kafka Topic

Before anything can be published or consumed, the topic has to exist. Real applications often create topics through code or infrastructure tooling, but the simplest way — and the one we'll use — is the command-line tool that ships with Kafka: `kafka-topics.sh`.

> **A note on Windows:** Kafka's scripts come in two flavors. The `.sh` versions (e.g. `kafka-topics.sh`) are for Linux/macOS; on Windows there are `.bat` equivalents in the `bin\windows\` folder (e.g. `kafka-topics.bat`). The arguments are identical — use whichever matches your machine. We'll write `kafka-topics.sh` throughout.

---

## Creating a Topic

```bash
kafka-topics.sh --bootstrap-server localhost:9092 \
  --create \
  --topic greetings \
  --partitions 1 \
  --replication-factor 1
```

What each piece means:

- `--bootstrap-server localhost:9092` — the address of any broker in the cluster. The CLI connects here to find the rest. (Older examples use `--zookeeper`; that's the deprecated way — use `--bootstrap-server`.)
- `--create` — the action.
- `--topic greetings` — the topic name.
- `--partitions 1` — how many partitions to split this topic into. Remember: partition count is the ceiling on how many consumers in a group can read it in parallel. You can raise it later but never lower it.
- `--replication-factor 1` — how many copies of each partition to keep. On a single-broker dev setup it *must* be 1 (you can't have more copies than brokers). On a real cluster, 3 is the usual choice.

A second example, with three partitions:

```bash
kafka-topics.sh --bootstrap-server localhost:9092 \
  --create \
  --topic greetings-3p \
  --partitions 3 \
  --replication-factor 1
```

---

## Avoiding "Topic Already Exists"

By default the command fails if the topic is already there. Add `--if-not-exists` to make it a no-op in that case:

```bash
kafka-topics.sh --bootstrap-server localhost:9092 \
  --create --topic greetings --partitions 1 --replication-factor 1 \
  --if-not-exists
```

---

## Changing or Removing a Topic

Add partitions to an existing topic (you can only ever go up):

```bash
kafka-topics.sh --bootstrap-server localhost:9092 \
  --alter --topic greetings --partitions 3
```

Delete a topic and all its data:

```bash
kafka-topics.sh --bootstrap-server localhost:9092 \
  --delete --topic greetings
```

---

## A Word on Auto-Creation

Some clusters are configured so that producing to a topic that doesn't exist quietly creates it — with the broker's defaults (often 1 partition, replication factor 1). That's convenient in a sandbox but a bad idea in production, because a single partition with one replica gives you no parallelism and no fault tolerance. The habit to build: **create topics explicitly**, with the partition count and replication factor you actually want.

---

## Key Takeaways

- Use `kafka-topics.sh --create` with `--bootstrap-server`, `--topic`, `--partitions`, and `--replication-factor`.
- Partition count sets the parallelism ceiling and can be increased but never decreased — pick it deliberately.
- Replication factor can't exceed the number of brokers; it's 1 on a single-broker dev setup, typically 3 in production.
- `--if-not-exists` makes creation idempotent; `--alter --partitions` adds partitions; `--delete` removes the topic.
- Prefer creating topics explicitly over relying on auto-creation.
