# Lab 2: Partitions and Consumer Groups

## Goal

See how Kafka scales out. Partitions split a topic into parallel logs, and consumer groups distribute that work across multiple consumers.

## Prerequisites

- Lab 1 completed
- Kafka still running from Lab 1 (`docker compose ps` to verify; `docker compose up -d` if not)
- Your Lab 1 project folder, venv, and `producer.py` / `consumer.py` files

You can either continue working in the Lab 1 folder or create a new `kafka_lab_2` folder and copy the producer/consumer scripts over. The lab assumes a new folder with copies of the scripts, but either works.

---

## Exercise 1: Create a multi-partition topic

The `demo` topic from Lab 1 has only 1 partition. Create a new topic with 3 partitions.

From inside the Kafka container:

```bash
docker exec --workdir /opt/kafka/bin -it kafka sh
```

```bash
./kafka-topics.sh --bootstrap-server localhost:9092 \
  --create --topic events --partitions 3 --replication-factor 1
```

Verify:

```bash
./kafka-topics.sh --bootstrap-server localhost:9092 --describe --topic events
```

You should see three partitions listed (0, 1, 2), each with its own leader and ISR.

---

## Exercise 2: Keyed producer

Modify `producer.py` to send messages with keys, and to target the `events` topic. Keys determine which partition each message lands in — Kafka hashes the key and routes the message to the matching partition.

```python
import json
import time
from kafka import KafkaProducer

producer = KafkaProducer(
    bootstrap_servers="localhost:9092",
    value_serializer=lambda v: json.dumps(v).encode("utf-8"),
    key_serializer=lambda k: k.encode("utf-8"),
)

users = ["user-1", "user-2", "user-3", "user-4", "user-5"]

for i in range(30):
    key = users[i % len(users)]
    message = {"id": i, "user": key, "action": "click"}
    producer.send("events", key=key, value=message)
    print(f"sent: key={key} value={message}")
    time.sleep(0.1)

producer.flush()
producer.close()
```

Modify `consumer.py` to print the partition each message came from, and to consume from `events`:

```python
import json
from kafka import KafkaConsumer

def safe_json(v):
    try:
        return json.loads(v.decode("utf-8"))
    except json.JSONDecodeError:
        return v.decode("utf-8")

consumer = KafkaConsumer(
    "events",
    bootstrap_servers="localhost:9092",
    value_deserializer=safe_json,
    key_deserializer=lambda k: k.decode("utf-8") if k else None,
    group_id="lab2-group",
    auto_offset_reset="earliest",
)

for message in consumer:
    print(f"partition={message.partition} key={message.key} value={message.value}")
```

Run the producer in one terminal, then the consumer in another. Watch the `partition=` field in the consumer output — the same key always lands in the same partition.

Stop the consumer with `Ctrl+C` when you've seen enough.

---

## Exercise 3: Consumer group parallelism

Now you'll run multiple consumer instances in the same group and watch Kafka distribute partitions between them.

**Terminal A:** start the consumer.

```bash
python consumer.py
```

Leave it running. It will read from all 3 partitions on its own.

**Terminal B:** run the producer to generate fresh messages.

```bash
python producer.py
```

You should see all 30 messages arrive in Terminal A, across all 3 partitions.

**Terminal C:** start a second consumer (same script, same `group_id`).

```bash
python consumer.py
```

Wait a few seconds for Kafka to rebalance — when a consumer joins or leaves a group, partition assignments shift, and this takes a moment to settle. Now run the producer again from Terminal B. Messages should split between Terminals A and C — each consumer owns a subset of partitions.

**Terminal D:** start a third consumer. Wait for the rebalance, then run the producer once more. Now each consumer should own exactly one partition.

**Terminal E:** start a fourth consumer. Wait for the rebalance, then run the producer once more. The fourth consumer will sit idle — there are no partitions left to assign. Consumer group parallelism is capped by partition count.

Stop the extra consumers (Ctrl+C in Terminals C, D, E) when done. Leave Terminal A running for the next exercise.

---

## Exercise 4: Broadcast across groups

Consumers in the same group share work. Consumers in different groups each receive their own copy of every message.

In a fresh terminal, edit `consumer.py` (or make a copy named `consumer_other_group.py`) and change the `group_id`:

```python
    group_id="lab2-group-other",
```

Run it:

```bash
python consumer.py
```

Run the producer from another terminal. Both Terminal A (group `lab2-group`) and the new consumer (group `lab2-group-other`) should receive every message independently.

This is the pub/sub pattern: each consumer group is an independent subscriber to the topic.

---

## Cleanup

Stop all running consumers (Ctrl+C). Leave Kafka running if you're moving directly into Lab 3. Otherwise:

```bash
docker compose down
```