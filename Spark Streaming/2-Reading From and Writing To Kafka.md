# Reading From and Writing To Kafka

In the Kafka labs we were the producer and the consumer — writing Python that published records and Python that polled them back. Now Spark takes over that role: Spark is the consumer (and sometimes the producer), reading topics into DataFrames and writing results back out. This note is the I/O layer — getting data *in*, deserializing it correctly, and getting results *out*. Everything in Notes 3 and 4 assumes this is solid.

> **Pairs with:** Labs 2 and 3.
>
> **Code in this note:** PySpark throughout — it mirrors the lab exercises. The same APIs exist in Scala with the obvious syntax changes.

---

## The `spark-sql-kafka` Connector

Kafka support is **not built into Spark**. It ships as a separate package that has to be on the classpath. Two ways to add it:

```bash
# For spark-submit / spark-shell / pyspark on the command line:
spark-submit --packages org.apache.spark:spark-sql-kafka-0-10_2.12:3.5.1 my_job.py
```

```python
# Or configured on the SparkSession itself:
spark = (SparkSession.builder
    .appName("kafka-reader")
    .config("spark.jars.packages", "org.apache.spark:spark-sql-kafka-0-10_2.12:3.5.1")
    .getOrCreate())
```

**The Scala-version gotcha.** That `_2.12` in the package name is the Scala version Spark was built with. It *must* match the Spark/PySpark build you're running. If you're on a Spark built with Scala 2.13, you need `_2.13`. A mismatch doesn't fail cleanly — you get a cryptic `NoClassDefFoundError` or `ClassNotFoundException` at runtime, often deep in a stack trace, with nothing pointing at the real cause. When a Kafka job blows up on a class-not-found error, check the Scala suffix first. (The `0-10` part, by contrast, just refers to the Kafka consumer protocol generation — it's been `0-10` for years and is not something you tune.)

---

## The Kafka Source Schema

Every read from Kafka produces a DataFrame with the **same fixed schema**, no matter what topic you're reading or what's in it:

| Column | Type | What it is |
|---|---|---|
| `key` | `binary` | The message key — bytes, or null |
| `value` | `binary` | The message payload — bytes |
| `topic` | `string` | Which topic this record came from |
| `partition` | `int` | Which partition within the topic |
| `offset` | `long` | The record's offset within that partition |
| `timestamp` | `timestamp` | The record's timestamp (producer- or broker-assigned) |
| `timestampType` | `int` | How the timestamp was set (0 = create time, 1 = append/log time) |

Memorize this — being able to predict the schema without looking it up saves real time. The one thing to internalize: **`value` is `binary`**. Kafka treated your payload as opaque bytes (we covered this in the Kafka fundamentals notes), and so does the source. The first thing every Kafka pipeline does is cast or deserialize `value` into something useful.

---

## Subscribing to Topics

Point the reader at a topic with `subscribe`, or at many with a pattern:

```python
# One topic:
.option("subscribe", "orders")

# Several topics, comma-separated:
.option("subscribe", "orders,returns,cancellations")

# Regex over topic names — picks up new matching topics automatically:
.option("subscribePattern", "events-.*")
```

Use `subscribe` when you know the exact topic names. Use `subscribePattern` when topics are created dynamically (per-tenant topics, per-day topics) and you want the stream to follow them without a code change. There's also `assign` for pinning to specific partitions by hand — rare, mostly for testing or surgical reprocessing.

---

## Starting Offsets

Where in the topic does the stream begin reading? Set with `startingOffsets`:

```python
.option("startingOffsets", "latest")     # default — only messages produced from now on
.option("startingOffsets", "earliest")   # replay the whole retained topic from the beginning
.option("startingOffsets",               # a JSON map — per-partition control
        '{"orders": {"0": 1024, "1": 2048, "2": -2}}')   # -2 = earliest, -1 = latest
```

**The critical caveat:** `startingOffsets` *only matters on the very first run* of a query. After the first micro-batch, Spark records its progress in the checkpoint (Note 4), and on every subsequent start it resumes from there — the `startingOffsets` option is read and **ignored**. This trips people up constantly: "I set `earliest` but it's not replaying the topic anymore!" — because the checkpoint already exists and has taken over. If you genuinely want to replay from scratch, you need a fresh checkpoint location (or to delete the old one, knowing that means reprocessing everything).

---

## Deserializing the Payload

`value` comes in as bytes. Turning it into usable columns is the deserialization step, and the approach depends on the format.

### Plain text or CSV

Cast to string; split if it's delimited:

```python
from pyspark.sql.functions import col, split

text_df = (raw.selectExpr("CAST(value AS STRING) AS line"))

csv_df = (raw
    .selectExpr("CAST(value AS STRING) AS line")
    .withColumn("fields", split(col("line"), ","))
    .selectExpr("fields[0] AS id", "fields[1] AS name", "fields[2] AS amount"))
```

Fine for quick work and simple feeds. Brittle for anything with quoting or embedded delimiters — JSON is usually the better choice.

### JSON — the main case

This is what we'll do roughly 90% of the time. Define a schema, parse `value` with `from_json`, then flatten:

```python
from pyspark.sql.functions import col, from_json
from pyspark.sql.types import StructType, StructField, StringType, DoubleType, TimestampType

order_schema = StructType([
    StructField("order_id",   StringType(),    False),
    StructField("user_id",    StringType(),    False),
    StructField("amount",     DoubleType(),    False),
    StructField("event_time", TimestampType(), False),
])

raw = (spark.readStream
    .format("kafka")
    .option("kafka.bootstrap.servers", "broker1:9092,broker2:9092")
    .option("subscribe", "orders")
    .option("startingOffsets", "latest")
    .load())

orders = (raw
    .select(from_json(col("value").cast("string"), order_schema).alias("data"),
            col("timestamp").alias("kafka_ts"))    # keep Kafka metadata if you want it
    .select("data.*", "kafka_ts"))                  # flatten the struct into top-level columns
```

After this, `orders` is a typed, flat DataFrame — `order_id`, `user_id`, `amount`, `event_time`, `kafka_ts` — and from here on it behaves like any DataFrame we'd work with in batch. A note on schemas: `from_json` returns `null` for fields it can't parse rather than failing the batch, so a wrong or drifted schema shows up as silent nulls, not an error. When parsed columns are mysteriously empty, suspect the schema first.

### Avro and Schema Registry

Avro payloads are common in larger Kafka deployments. The `spark-avro` package provides `from_avro(col, jsonFormatSchema)` for decoding them. If the cluster uses **Confluent Schema Registry**, there's an extra wrinkle: Confluent-serialized messages have a few magic bytes and a schema ID prepended to the Avro body, so you can't just hand the bytes to `from_avro` — you need integration that strips that header and looks the schema up. That's beyond what we'll do in the labs; when an engagement uses Schema Registry, reach for the Confluent or `abris` libraries and their docs.

---

## The Kafka Sink — Writing Results Back

Writing to Kafka has one hard requirement: the output DataFrame must have a **`value` column**, as string or binary. Optionally a **`key`** column (string or binary) — it controls partitioning, same as on the producer side. Other columns are ignored unless you also set a `topic` column or the `topic` option.

The standard pattern is to pack everything into JSON for the value and pick a key:

```python
to_kafka = (orders
    .selectExpr(
        "CAST(user_id AS STRING) AS key",          # same key → same partition → ordered per user
        "to_json(struct(*)) AS value"))            # whole row as a JSON string

query = (to_kafka.writeStream
    .format("kafka")
    .option("kafka.bootstrap.servers", "broker1:9092,broker2:9092")
    .option("topic", "orders-enriched")
    .option("checkpointLocation", "/checkpoints/orders-enriched")
    .start())
```

A complete read → transform → write skeleton is just those three blocks stacked: `readStream.format("kafka")...load()`, your DataFrame transformations in the middle, `writeStream.format("kafka")...start()` at the end. Everything between the two Kafka ends is ordinary DataFrame code.

---

## Batch Reads From Kafka

The same connector does **batch** reads — use `read` instead of `readStream` and bound the range with `endingOffsets`:

```python
backfill = (spark.read
    .format("kafka")
    .option("kafka.bootstrap.servers", "broker1:9092")
    .option("subscribe", "orders")
    .option("startingOffsets", "earliest")
    .option("endingOffsets", "latest")     # required for batch — read up to here, then stop
    .load())
```

Same fixed schema, same deserialization. Reach for this when you need a one-shot pull rather than a continuous stream: backfilling a table, ad-hoc analysis of what's in a topic, or building test fixtures. There's no checkpoint and no `start()` — it's a normal `DataFrame` you `.show()` or `.write` like any other.

---

## Kafka Consumer Configuration Passthrough

Any option you prefix with **`kafka.`** is handed straight to the underlying Kafka client. This is how you configure things Spark doesn't expose directly — most importantly **authentication**:

```python
.option("kafka.bootstrap.servers", "broker:9093")
.option("kafka.security.protocol", "SASL_SSL")
.option("kafka.sasl.mechanism", "PLAIN")
.option("kafka.sasl.jaas.config",
        'org.apache.kafka.common.security.plain.PlainLoginModule required '
        'username="..." password="...";')
```

One important difference from the Python consumer: **Spark manages its own offsets via checkpointing, not via Kafka consumer groups.** Setting `kafka.group.id` does *not* make Spark commit offsets back to Kafka the way `consumer.commit()` did in the labs — Spark's source of truth is the checkpoint. (You can give a `group.id` for ACL/quota purposes if the cluster requires one, but don't expect it to control where the stream resumes.)

---

## Connection Checklist

When a Kafka-to-Spark connection won't work in a real environment, it's almost always one of these five. Run down the list:

1. **Network reachability from the executors** — not just the driver. The driver might connect fine while the executors (which do the actual reading) can't reach the brokers. Check security groups, firewall rules, and DNS *from a worker node*.
2. **The topic exists** — and is spelled exactly right. A typo or a not-yet-created topic gives a confusing "no such topic" or an empty stream that never errors.
3. **Auth matches** — the right `security.protocol`, mechanism, and credentials, and an ACL that actually allows this principal to read (and write, if writing).
4. **Serialization format is correct** — JSON schema matches the payload, or the right Avro/Schema Registry setup is in place. Wrong format = silent nulls, not a crash.
5. **The checkpoint location is durable and writable** — on HDFS/S3/ADLS/GCS, not a local path, and the job has permission to write there.

All five show up on real engagements. Working through them in order will resolve most "it works on my laptop but not in the cluster" situations.

---

## For Further Study

- **Structured Streaming + Kafka Integration Guide** — the definitive reference for every option mentioned here: <https://spark.apache.org/docs/latest/structured-streaming-kafka-integration.html>
- **Confluent: "Kafka Connect vs Spark"** and the Schema Registry docs — for when an engagement uses Confluent serialization: <https://docs.confluent.io/platform/current/schema-registry/>
- *Spark: The Definitive Guide* (Chambers & Zaharia), Chapter 22, "Event-Time and Stateful Processing" — covers Kafka sources in the context of a full pipeline.
- Databricks engineering blog, "Processing Data in Apache Kafka with Structured Streaming" — a worked walkthrough close to what we did above.

---

## Key Takeaways

- The `spark-sql-kafka-0-10_2.1x` connector is a **package, not built in** — add it via `--packages` or `spark.jars.packages`, and make sure the `_2.12`/`_2.13` Scala suffix matches your Spark build or you'll get a cryptic `NoClassDefFoundError`.
- Every Kafka read returns the **same fixed schema** — `key`, `value` (both binary), `topic`, `partition`, `offset`, `timestamp`, `timestampType` — and `value` is always bytes you must cast or deserialize.
- `subscribe` takes one or more topic names; `subscribePattern` takes a regex. `startingOffsets` (`latest`/`earliest`/JSON) **only applies on the first run** — after that the checkpoint decides where to resume.
- For JSON payloads (the common case), define a schema, parse with `from_json(value.cast("string"), schema)`, then `select("data.*")` to flatten — a wrong schema produces silent nulls, not errors.
- The Kafka sink requires a `value` column (string/binary) and optionally a `key`; the typical pattern is `selectExpr("CAST(id AS STRING) AS key", "to_json(struct(*)) AS value")`.
- Use `read` + `endingOffsets` for batch reads from Kafka (backfills, ad-hoc analysis, test data) — same connector, same schema.
- Any `kafka.`-prefixed option passes through to the underlying client (used for auth); Spark tracks offsets in its **checkpoint**, not via Kafka consumer groups, so `kafka.group.id` doesn't control resume position.
- When a connection fails, check the five usual suspects: executor-to-broker reachability, topic existence, auth, serialization format, and a durable checkpoint location.
