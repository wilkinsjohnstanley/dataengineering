# Lab 1: Kafka Fundamentals

## Goal

Get Kafka running locally, send and receive your first messages, and see why a Kafka topic behaves like a durable log rather than a transient queue.

## Prerequisites

- Docker and Docker Compose installed
- Python 3.11
- Git Bash (installed with Git for Windows). Use Git Bash for all terminal commands in this lab — it provides Linux-style CLI syntax so the commands work the same for everyone regardless of host OS. You'll have 2-3 Git Bash windows open by the end.

---

## Exercise 1: Spin up Kafka

Create a project folder and a `docker-compose.yml` file inside it:

```yaml
services:
  kafka:
    image: apache/kafka:3.8.0
    container_name: kafka
    ports:
      - "9092:9092"
    environment:
      KAFKA_NODE_ID: 1
      KAFKA_PROCESS_ROLES: broker,controller
      KAFKA_LISTENERS: PLAINTEXT://:9092,CONTROLLER://:9093
      KAFKA_ADVERTISED_LISTENERS: PLAINTEXT://localhost:9092
      KAFKA_CONTROLLER_LISTENER_NAMES: CONTROLLER
      KAFKA_LISTENER_SECURITY_PROTOCOL_MAP: CONTROLLER:PLAINTEXT,PLAINTEXT:PLAINTEXT
      KAFKA_CONTROLLER_QUORUM_VOTERS: 1@localhost:9093
      KAFKA_OFFSETS_TOPIC_REPLICATION_FACTOR: 1
      KAFKA_TRANSACTION_STATE_LOG_REPLICATION_FACTOR: 1
      KAFKA_TRANSACTION_STATE_LOG_MIN_ISR: 1
      CLUSTER_ID: 4L6g3nShT-eMCtK--X86sw
```

Start it:

```bash
docker compose up -d
```

Verify the broker is running:

```bash
docker compose ps
```

You should see the `kafka` container with status `running`.

---

## Exercise 2: CLI producer and consumer

Open a shell inside the Kafka container. You'll use this shell for all CLI commands in this lab:

```bash
docker exec --workdir /opt/kafka/bin -it kafka sh
```

Create a topic called `demo` with 1 partition:

```bash
./kafka-topics.sh --bootstrap-server localhost:9092 \
  --create --topic demo --partitions 1 --replication-factor 1
```

**Open a second terminal** and start a console consumer:

```bash
docker exec --workdir /opt/kafka/bin -it kafka ./kafka-console-consumer.sh --bootstrap-server localhost:9092 --topic demo
```

Back in the first terminal, start a console producer:

```bash
./kafka-console-producer.sh --bootstrap-server localhost:9092 --topic demo
```

Type a few messages, pressing Enter after each. Watch them appear in the consumer terminal.

Press `Ctrl+C` in the producer terminal when done. Leave the consumer running for the next exercise (or stop it — your choice).

---

## Exercise 3: Topic inspection

From the Kafka container shell, list all topics:

```bash
./kafka-topics.sh --bootstrap-server localhost:9092 --list
```

Describe the `demo` topic:

```bash
./kafka-topics.sh --bootstrap-server localhost:9092 --describe --topic demo
```

Note the partition count, replication factor, leader, and ISR (in-sync replicas). You'll use these fields again in Lab 2.

---

## Exercise 4: Python producer and consumer

Exit the Kafka container shell (`exit`) and return to your project folder on the host.

Create and activate a Python 3.11 virtual environment (Spark works best with 3.11, so use it from the start):

```bash
python3.11 -m venv .venv
source .venv/Scripts/activate
```

Create a `requirements.txt` file in your project folder:

```
kafka-python
```

Install from it:

```bash
pip install -r requirements.txt
```

Create `producer.py`:

```python
import json
import time
from kafka import KafkaProducer

producer = KafkaProducer(
    bootstrap_servers="localhost:9092",
    value_serializer=lambda v: json.dumps(v).encode("utf-8"),
)

for i in range(10):
    message = {"id": i, "reading": 20 + i, "sensor": "temp-a"}
    producer.send("demo", value=message)
    print(f"sent: {message}")
    time.sleep(0.2)

producer.flush()
producer.close()
```

Create `consumer.py`:

```python
import json
from kafka import KafkaConsumer

def safe_json(v):
    try:
        return json.loads(v.decode("utf-8"))
    except json.JSONDecodeError:
        return v.decode("utf-8")

consumer = KafkaConsumer(
    "demo",
    bootstrap_servers="localhost:9092",
    value_deserializer=safe_json,
    group_id="lab1-group",
    auto_offset_reset="latest",
)

for message in consumer:
    print(f"received: {message.value}")
```

Run the producer:

```bash
python producer.py
```

You should see 10 lines of `sent: ...` output.

Run the consumer:

```bash
python consumer.py
```

In a separate terminal, run the producer again. The consumer should print each new message as it arrives. Stop the consumer with `Ctrl+C` when done.

---

## Exercise 5: Offsets and replay

The consumer in Exercise 4 used `auto_offset_reset="latest"` — it only saw messages produced *after* it started.

Change `auto_offset_reset` to `"earliest"` in `consumer.py`. Also change `group_id` to a new value (e.g., `"lab1-group-replay"`) — Kafka tracks offsets per group, so a fresh group is needed to actually replay from the beginning.

```python
consumer = KafkaConsumer(
    "demo",
    bootstrap_servers="localhost:9092",
    value_deserializer=safe_json,
    group_id="lab1-group-replay",
    auto_offset_reset="earliest",
)
```

Run the consumer again:

```bash
python consumer.py
```

You should now see all messages from all previous producer runs — every message still living in the topic's log.

This is the core Kafka mental model: a topic is an append-only log. Messages persist for the configured retention period, and any consumer can replay them from any offset.

---

## Cleanup

Leave Kafka running if you're moving directly into Lab 2. Otherwise:

```bash
docker compose down
```

To wipe data as well:

```bash
docker compose down -v
```