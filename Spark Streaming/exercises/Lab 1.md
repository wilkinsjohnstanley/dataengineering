# Lab 1: Structured Streaming Foundations

## Goal

Connect Spark Structured Streaming to Kafka, parse the incoming JSON, and apply the same DataFrame operations you already know — but on an unbounded stream. Learn how output modes change what Spark emits to the sink.

## Prerequisites

- Docker and Docker Compose installed
- Python 3.11
- Java 11 or 17 installed (required by Spark)
- Git Bash for all terminal commands

---

## Exercise 1: Spark reads from Kafka

Create a new project folder `kafka_lab_3` to work in.

### Start Kafka

Create a `docker-compose.yml` in the project folder:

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
py -3.11 -m venv .venv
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

Create `producer.py` — sends keyed JSON messages to the `events` topic:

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

### Create the Spark reader

Create `stream_read.py` — a minimal Spark job that reads from Kafka and prints raw bytes to the console:

```python
from pyspark.sql import SparkSession

# The spark-sql-kafka package provides the Kafka source/sink connector.
# It's downloaded from Maven Central on first run, then cached locally.
# The Scala version (_2.12) must match your PySpark build.
spark = (
    SparkSession.builder
    .appName("lab3-stream-read")
    .config("spark.jars.packages", "org.apache.spark:spark-sql-kafka-0-10_2.12:3.5.1")
    .getOrCreate()
)
spark.sparkContext.setLogLevel("WARN")  # Suppress INFO log spam

# readStream (not read) returns a streaming DataFrame that updates as new
# data arrives in Kafka. "earliest" starts from the beginning of the topic;
# "latest" would start from new messages only.
stream = (
    spark.readStream
    .format("kafka")
    .option("kafka.bootstrap.servers", "localhost:9092")
    .option("subscribe", "events")
    .option("startingOffsets", "earliest")
    .load()
)

# writeStream starts the continuous query. The console sink prints each
# micro-batch to stdout — useful for development, not for production.
query = (
    stream.writeStream
    .format("console")
    .outputMode("append")
    .start()
)

# awaitTermination blocks the main thread so the streaming query keeps
# running until you Ctrl+C.
query.awaitTermination()
```

Run the producer in one terminal to make sure there are messages in the `events` topic:

```bash
python producer.py
```

Run the Spark job in another terminal:

```bash
python stream_read.py
```

The first run will download the Kafka connector jar — give it a minute. Once running, Spark will print micro-batches to the console. The `key` and `value` columns will appear as binary blobs (e.g., `[7B 22 69 64 ...]`) — that's the raw bytes. We'll parse them next.

Stop the job with `Ctrl+C`.

---

## Exercise 2: Parse and shape the data

The Kafka source gives you a fixed schema: `key`, `value`, `topic`, `partition`, `offset`, `timestamp`, `timestampType`. The `value` column is bytes — you need to cast it to a string and then parse the JSON.

Create `stream_parse.py`:

```python
from pyspark.sql import SparkSession
from pyspark.sql.functions import col, from_json
from pyspark.sql.types import StructType, StructField, IntegerType, StringType

spark = (
    SparkSession.builder
    .appName("lab3-stream-parse")
    .config("spark.jars.packages", "org.apache.spark:spark-sql-kafka-0-10_2.12:3.5.1")
    .getOrCreate()
)
spark.sparkContext.setLogLevel("WARN")

# Schema for the JSON payload our producer is sending. from_json needs
# this to know how to parse the string into typed columns.
event_schema = StructType([
    StructField("id", IntegerType()),
    StructField("user", StringType()),
    StructField("action", StringType()),
])

raw = (
    spark.readStream
    .format("kafka")
    .option("kafka.bootstrap.servers", "localhost:9092")
    .option("subscribe", "events")
    .option("startingOffsets", "earliest")
    .load()
)

# The Kafka source gives us value as bytes. Three steps:
#   1. Cast bytes to a JSON string
#   2. Parse the string into a struct using the schema
#   3. Flatten the struct so each field becomes a top-level column
parsed = (
    raw
    .selectExpr("CAST(value AS STRING) AS json_str")
    .select(from_json(col("json_str"), event_schema).alias("event"))
    .select("event.*")
)

query = (
    parsed.writeStream
    .format("console")
    .outputMode("append")
    .start()
)

query.awaitTermination()
```

Run it:

```bash
python stream_parse.py
```

Run the producer in another terminal. You should see typed columns (`id`, `user`, `action`) instead of byte blobs.

Stop the job with `Ctrl+C`.

---

## Exercise 3: Transformations

Streaming DataFrames support the same transformations as batch DataFrames. Make a copy of `stream_parse.py` called `stream_transform.py` and add a filter and a derived column.

Update the `parsed` block to add the transformations:

```python
from pyspark.sql.functions import col, from_json, upper, lit

parsed = (
    raw
    .selectExpr("CAST(value AS STRING) AS json_str")
    .select(from_json(col("json_str"), event_schema).alias("event"))
    .select("event.*")
    .filter(col("id") >= 10)                       # Drop early events
    .withColumn("user_upper", upper(col("user")))  # Derived column from existing data
    .withColumn("source", lit("lab3"))             # Constant tag column
)
```

Run it:

```bash
python stream_transform.py
```

Re-run the producer. Only messages with `id >= 10` should appear, with two new columns added.

Stop the job.

---

## Exercise 4: Aggregations and output modes

Aggregations on streams behave differently from batch. The aggregation never "finishes" — new data keeps arriving — so Spark needs to know how to emit results. That's what output mode controls.

Create `stream_aggregate.py`:

```python
from pyspark.sql import SparkSession
from pyspark.sql.functions import col, from_json
from pyspark.sql.types import StructType, StructField, IntegerType, StringType

spark = (
    SparkSession.builder
    .appName("lab3-stream-aggregate")
    .config("spark.jars.packages", "org.apache.spark:spark-sql-kafka-0-10_2.12:3.5.1")
    .getOrCreate()
)
spark.sparkContext.setLogLevel("WARN")

event_schema = StructType([
    StructField("id", IntegerType()),
    StructField("user", StringType()),
    StructField("action", StringType()),
])

raw = (
    spark.readStream
    .format("kafka")
    .option("kafka.bootstrap.servers", "localhost:9092")
    .option("subscribe", "events")
    .option("startingOffsets", "earliest")
    .load()
)

parsed = (
    raw
    .selectExpr("CAST(value AS STRING) AS json_str")
    .select(from_json(col("json_str"), event_schema).alias("event"))
    .select("event.*")
)

# groupBy on a streaming DataFrame maintains state across micro-batches.
# Counts keep accumulating as new messages arrive — there is no "final" count.
counts = parsed.groupBy("user").count()

query = (
    counts.writeStream
    .format("console")
    .outputMode("complete")   # Emit the full counts table every batch
    .start()
)

query.awaitTermination()
```

Run it and then re-run the producer:

```bash
python stream_aggregate.py
```

With `outputMode("complete")`, every micro-batch prints the full counts table — a snapshot of all user counts so far.

Stop the job. Change the output mode to `"update"`:

```python
    .outputMode("update")
```

Run it again. Now each micro-batch prints only the rows that changed since the last batch — much less noise on a long-running stream.

`"append"` mode is not valid for ungrouped aggregations on a streaming DataFrame — Spark will raise an error. Append mode requires that rows, once emitted, never change. Aggregations without a watermark can always be updated by future data, so append doesn't apply here. We'll revisit this in Lab 4 when we add time windows and watermarks.

---

## Cleanup

Stop all running Spark jobs and consumers. Leave Kafka running if you're moving directly into Lab 4. Otherwise:

```bash
docker compose down
```