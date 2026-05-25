# Lab 2: Windowing, Watermarks, and a Real Pipeline

## Goal

Work with event time instead of processing time. Aggregate events into time windows, handle late-arriving data with watermarks, and write the results to a durable sink with checkpointing — the shape of a real streaming pipeline.

## Prerequisites

- Docker and Docker Compose installed
- Python 3.11
- Java 11 or 17 installed (required by Spark)
- Git Bash for all terminal commands

---

## Exercise 1: Event time setup

For windowing on event time, the event itself needs to carry when it happened — not just rely on Kafka's ingestion timestamp.

### Start Kafka

Create a new project folder `kafka_lab_4` to work in. Inside it, create a `docker-compose.yml`:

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

Start Kafka:

```bash
docker compose up -d
```

Create the `events` topic with 3 partitions:

```bash
docker exec --workdir /opt/kafka/bin -it kafka \
  ./kafka-topics.sh --bootstrap-server localhost:9092 \
  --create --topic events --partitions 3 --replication-factor 1
```

### Set up Python

Create and activate a Python 3.11 virtual environment:

```bash
python3.11 -m venv .venv
source .venv/Scripts/activate
```

Create a `requirements.txt`:

```
kafka-python
pyspark==3.5.1
```

Install:

```bash
pip install -r requirements.txt
```

### Create the producer

Create `producer.py` — sends keyed JSON messages with embedded event timestamps, including some intentionally late events:

```python
import json
import time
import random
from datetime import datetime, timedelta
from kafka import KafkaProducer

producer = KafkaProducer(
    bootstrap_servers="localhost:9092",
    value_serializer=lambda v: json.dumps(v).encode("utf-8"),
    key_serializer=lambda k: k.encode("utf-8"),
)

users = ["user-1", "user-2", "user-3", "user-4", "user-5"]

for i in range(60):
    key = users[i % len(users)]
    # Most events use "now" as their event time. About 1 in 5 events
    # is intentionally backdated by 2-5 minutes to simulate late arrivals
    # (network delays, mobile clients syncing, etc).
    if random.random() < 0.2:
        event_time = datetime.utcnow() - timedelta(minutes=random.randint(2, 5))
    else:
        event_time = datetime.utcnow()

    message = {
        "id": i,
        "user": key,
        "action": "click",
        "event_time": event_time.isoformat(),
    }
    producer.send("events", key=key, value=message)
    print(f"sent: key={key} event_time={message['event_time']}")
    time.sleep(0.5)

producer.flush()
producer.close()
```

This sends 60 messages over ~30 seconds, with roughly 20% of them carrying timestamps a few minutes in the past.

---

## Exercise 2: Tumbling windows

Tumbling windows divide time into fixed, non-overlapping buckets. A 1-minute tumbling window aggregates everything that happened between, say, 14:23:00 and 14:24:00.

Create `stream_windowed.py`:

```python
from pyspark.sql import SparkSession
from pyspark.sql.functions import col, from_json, window
from pyspark.sql.types import StructType, StructField, IntegerType, StringType, TimestampType

spark = (
    SparkSession.builder
    .appName("lab4-windowed")
    .config("spark.jars.packages", "org.apache.spark:spark-sql-kafka-0-10_2.12:3.5.1")
    .getOrCreate()
)
spark.sparkContext.setLogLevel("WARN")

# event_time is now part of the schema and typed as TimestampType so we
# can use it in time-based operations.
event_schema = StructType([
    StructField("id", IntegerType()),
    StructField("user", StringType()),
    StructField("action", StringType()),
    StructField("event_time", TimestampType()),
])

raw = (
    spark.readStream
    .format("kafka")
    .option("kafka.bootstrap.servers", "localhost:9092")
    .option("subscribe", "events")
    .option("startingOffsets", "latest")   # Only count new events for windows
    .load()
)

parsed = (
    raw
    .selectExpr("CAST(value AS STRING) AS json_str")
    .select(from_json(col("json_str"), event_schema).alias("event"))
    .select("event.*")
)

# window(event_time, "1 minute") creates a tumbling 1-minute bucket
# based on each event's own timestamp, not when Spark received it.
windowed = (
    parsed
    .groupBy(
        window(col("event_time"), "1 minute"),
        col("user"),
    )
    .count()
)

query = (
    windowed.writeStream
    .format("console")
    .outputMode("update")
    .option("truncate", "false")   # Don't truncate the window column
    .start()
)

query.awaitTermination()
```

Run the Spark job, then run the producer in another terminal:

```bash
python stream_windowed.py
```
```bash
python producer.py
```

Watch the console output. Each row shows a `(window_start, window_end, user) -> count` entry. As new events arrive, counts update.

Stop the job with `Ctrl+C`.

---

## Exercise 3: Late data and watermarks

Without a watermark, Spark must keep state for every window forever — because a late event could arrive at any time and need to update its window. That state grows unbounded.

A watermark tells Spark: "after this much delay, I'm willing to drop late events." Spark can then discard old window state.

Modify `stream_windowed.py` to add a watermark:

```python
windowed = (
    parsed
    .withWatermark("event_time", "2 minutes")   # Tolerate 2 minutes of lateness
    .groupBy(
        window(col("event_time"), "1 minute"),
        col("user"),
    )
    .count()
)
```

`withWatermark("event_time", "2 minutes")` tells Spark to track the max `event_time` seen so far, and consider windows whose end time is more than 2 minutes behind that maximum as "closed" — late events targeting those windows are dropped.

Run the Spark job and the producer again. Behavior to watch for:

- Events with `event_time` within the watermark window get included.
- Events with `event_time` more than 2 minutes older than the latest seen event are dropped silently.
- Window state for closed windows is cleaned up, so memory stays bounded.

The producer creates events up to 5 minutes late, so with a 2-minute watermark you should see some events dropped. Try changing the watermark to 10 minutes and re-running — now all late events should be included.

Stop the job.

---

## Exercise 4: Durable sink and checkpointing

The console sink is for debugging. Real pipelines write to durable storage. Parquet is a good default — columnar, compressed, and readable by Spark, Pandas, and most query engines.

Checkpointing is what makes a streaming job fault-tolerant. Spark periodically writes its progress (offsets read, aggregation state) to the checkpoint location. If the job crashes and restarts, it resumes from where it left off instead of starting over.

Create `stream_to_parquet.py`:

```python
from pyspark.sql import SparkSession
from pyspark.sql.functions import col, from_json, window
from pyspark.sql.types import StructType, StructField, IntegerType, StringType, TimestampType

spark = (
    SparkSession.builder
    .appName("lab4-parquet-sink")
    .config("spark.jars.packages", "org.apache.spark:spark-sql-kafka-0-10_2.12:3.5.1")
    .getOrCreate()
)
spark.sparkContext.setLogLevel("WARN")

event_schema = StructType([
    StructField("id", IntegerType()),
    StructField("user", StringType()),
    StructField("action", StringType()),
    StructField("event_time", TimestampType()),
])

raw = (
    spark.readStream
    .format("kafka")
    .option("kafka.bootstrap.servers", "localhost:9092")
    .option("subscribe", "events")
    .option("startingOffsets", "latest")
    .load()
)

parsed = (
    raw
    .selectExpr("CAST(value AS STRING) AS json_str")
    .select(from_json(col("json_str"), event_schema).alias("event"))
    .select("event.*")
)

windowed = (
    parsed
    .withWatermark("event_time", "2 minutes")
    .groupBy(
        window(col("event_time"), "1 minute"),
        col("user"),
    )
    .count()
)

# Parquet sink requires append mode. Append mode is valid here because
# the watermark guarantees old windows won't change once closed — Spark
# only emits a window's row after the watermark passes its end time.
query = (
    windowed.writeStream
    .format("parquet")
    .option("path", "output/windowed_counts")            # Where data lands
    .option("checkpointLocation", "output/checkpoints")  # Where progress is tracked
    .outputMode("append")
    .start()
)

query.awaitTermination()
```

Run the job and the producer. Wait ~3 minutes — windows need to close (watermark must pass them) before append-mode emits any rows.

After Parquet files appear under `output/windowed_counts/`, stop the job with `Ctrl+C`. Then restart it:

```bash
python stream_to_parquet.py
```

Spark reads the checkpoint and resumes from the last committed Kafka offset — it doesn't reprocess everything from scratch.

You can inspect the Parquet output with a quick batch read in a Python shell:

```python
from pyspark.sql import SparkSession
spark = SparkSession.builder.getOrCreate()
spark.read.parquet("output/windowed_counts").show(truncate=False)
```

---

## Exercise 5 (Optional): Stream-static join

A common production pattern: enrich a stream with reference data from a batch source (a user table, a product catalog, a geo lookup). Spark lets you join a streaming DataFrame against a static DataFrame as if they were both batch.

Create a small CSV `users.csv` in the project folder:

```
user,region,plan
user-1,us-east,free
user-2,us-west,pro
user-3,eu-west,free
user-4,ap-south,pro
user-5,us-east,enterprise
```

Create `stream_enriched.py`:

```python
from pyspark.sql import SparkSession
from pyspark.sql.functions import col, from_json
from pyspark.sql.types import StructType, StructField, IntegerType, StringType, TimestampType

spark = (
    SparkSession.builder
    .appName("lab4-enriched")
    .config("spark.jars.packages", "org.apache.spark:spark-sql-kafka-0-10_2.12:3.5.1")
    .getOrCreate()
)
spark.sparkContext.setLogLevel("WARN")

event_schema = StructType([
    StructField("id", IntegerType()),
    StructField("user", StringType()),
    StructField("action", StringType()),
    StructField("event_time", TimestampType()),
])

# Load the user reference data as a normal (batch) DataFrame.
users_df = (
    spark.read
    .option("header", True)
    .csv("users.csv")
)

raw = (
    spark.readStream
    .format("kafka")
    .option("kafka.bootstrap.servers", "localhost:9092")
    .option("subscribe", "events")
    .option("startingOffsets", "latest")
    .load()
)

parsed = (
    raw
    .selectExpr("CAST(value AS STRING) AS json_str")
    .select(from_json(col("json_str"), event_schema).alias("event"))
    .select("event.*")
)

# Join the stream against the static DataFrame on the user column.
# Spark broadcasts the static side and joins each incoming row.
enriched = parsed.join(users_df, on="user", how="left")

query = (
    enriched.writeStream
    .format("console")
    .outputMode("append")
    .option("truncate", "false")
    .start()
)

query.awaitTermination()
```

Run it and run the producer. Each event now arrives with `region` and `plan` columns attached.

---

## Cleanup

Stop all running jobs. Tear down Kafka:

```bash
docker compose down
```

To also remove all stored Kafka data:

```bash
docker compose down -v
```

You can also delete the `output/` folder if you want to start fresh next time.