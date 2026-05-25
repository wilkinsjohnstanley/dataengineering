# Exercise 2: Apache Iceberg

You'll do the same core operations you just did with Delta — but in Iceberg, and with one operation at the end that Delta literally cannot do: **partition evolution**.

This exercise is structured like the Delta one, but you'll write more of the code yourself. Refer back to the Iceberg notes for syntax.

---

## Setup

Make sure your Python 3.11 venv is activated and install the Iceberg dependencies:

```bash
# Create the venv (one-time, if you don't already have one)
python3.11 -m venv .venv

# Activate it
source .venv/bin/activate          # macOS / Linux
.venv\Scripts\activate.bat         # Windows

# Install dependencies
pip install pyspark
```

> Iceberg's Spark integration ships as a Spark package (a JAR), not a Python package — so there's no `pip install iceberg`. The `spark.jars.packages` line below tells Spark to download it.

### SparkSession

```python
import os
import sys
import shutil
from pyspark.sql import SparkSession
from pyspark.sql.functions import col

os.environ["PYSPARK_PYTHON"] = sys.executable
os.environ["PYSPARK_DRIVER_PYTHON"] = sys.executable

WAREHOUSE = "/tmp/iceberg-exercise"
shutil.rmtree(WAREHOUSE, ignore_errors=True)

spark = (
    SparkSession.builder
        .appName("IcebergExercise")
        .config("spark.jars.packages", "org.apache.iceberg:iceberg-spark-runtime-3.5_2.12:1.6.0")
        .config("spark.sql.extensions", "org.apache.iceberg.spark.extensions.IcebergSparkSessionExtensions")
        .config("spark.sql.catalog.local", "org.apache.iceberg.spark.SparkCatalog")
        .config("spark.sql.catalog.local.type", "hadoop")
        .config("spark.sql.catalog.local.warehouse", WAREHOUSE)
        .getOrCreate()
)
```

> A few differences from Delta worth noting in the config:
> - We're configuring a **catalog** named `local` — Iceberg requires one.
> - The `hadoop` catalog type just stores everything on the local filesystem under `WAREHOUSE`. In production you'd use Hive Metastore, Glue, or Nessie.
> - Tables will be addressed by name (`local.db.events`), not by path.

---

## Step 1: Create an Iceberg table

Iceberg leans on SQL for DDL. Create a database (namespace) and a table called `local.db.events` with these columns:

- `id BIGINT`
- `user_id BIGINT`
- `event_type STRING`
- `event_ts TIMESTAMP`

**Partition the table by `days(event_ts)`** — this is an Iceberg partition transform that buckets by day without you needing a separate `event_date` column.

Use SQL: `CREATE DATABASE IF NOT EXISTS local.db` and then `CREATE TABLE local.db.events ... USING iceberg PARTITIONED BY (days(event_ts))`.

Then insert a few rows. You can use SQL `INSERT INTO` statements or build a DataFrame and use `df.writeTo("local.db.events").append()`. Aim for ~5 rows spread across 2-3 different days in early 2024.

---

## Step 2: Look at what's on disk

This is the most important step in the exercise — same as with Delta, the goal is to *see* what the format actually creates.

In a terminal, explore the warehouse directory:

```bash
ls -R /tmp/iceberg-exercise/db/events/
```

You should see two top-level directories:
- `data/` — the Parquet files, organized into subdirectories by partition (e.g., `event_ts_day=2024-01-15/`)
- `metadata/` — the metadata layer

Look at what's in `metadata/`:

```bash
ls /tmp/iceberg-exercise/db/events/metadata/
```

You should see:
- `vN.metadata.json` files — one per table version
- `snap-*.avro` files — manifest lists (one per snapshot)
- Other `*.avro` files — manifest files (which list data files)

Cat the most recent `metadata.json`:

```bash
cat /tmp/iceberg-exercise/db/events/metadata/v2.metadata.json
```

(Adjust the version number based on what you see.) Look for the schema definition, the partition spec, and the `current-snapshot-id`.

> **Compare this to what you saw with Delta.** Delta has a flat `_delta_log/` of JSON commit files. Iceberg has a structured tree: `metadata.json` → manifest list → manifests → data files. More elaborate, but it enables the per-file pruning and partition evolution we'll see in a moment.

---

## Step 3: Read the table

Read the table back and show its contents. You can use either:
- `spark.read.table("local.db.events").show()`
- `spark.sql("SELECT * FROM local.db.events").show()`

Try both. They produce the same result.

---

## Step 4: Inspect the metadata tables

Iceberg exposes its internal metadata as queryable tables. Run these and look at the output:

```python
spark.sql("SELECT * FROM local.db.events.snapshots").show(truncate=False)
spark.sql("SELECT * FROM local.db.events.history").show(truncate=False)
spark.sql("SELECT * FROM local.db.events.files").show(truncate=False)
spark.sql("SELECT * FROM local.db.events.partitions").show(truncate=False)
```

> This is something Delta doesn't expose nearly as cleanly. The `.files` table in particular is interesting — it shows you the per-file column statistics (min/max, null counts) that Iceberg uses for pruning during query planning.

---

## Step 5: Update some rows

Use SQL to update event types: change all rows where `event_type = 'click'` to `event_type = 'tap'` (or pick whatever event types you used).

Then check the snapshots table again — you should see a new snapshot.

```python
spark.sql("SELECT * FROM local.db.events.snapshots").show(truncate=False)
```

Look at the on-disk `data/` directory. You should see new Parquet files have appeared — Iceberg rewrote the affected files just like Delta did. The old ones are still on disk to support time travel.

---

## Step 6: Time travel

Read the table at the original snapshot (before your update). Get the snapshot IDs from the `.snapshots` table — the first one is your original write.

Use SQL syntax: `SELECT * FROM local.db.events VERSION AS OF <snapshot_id>`.

Or DataFrame syntax: `spark.read.option("snapshot-id", <id>).table("local.db.events")`.

You should see the original `event_type` values, not the updated ones.

---

## Step 7: Schema evolution

Add a new column called `session_id STRING` to the table. Use `ALTER TABLE`.

Then insert a row that includes a value for `session_id`. Read the table back and show all columns. The older rows should show `null` for `session_id`; the new row should have the value you provided.

> Notice: schema changes in Iceberg are *explicit DDL statements*, not write-time options like Delta's `mergeSchema`. Different style, same principle — schema changes should be deliberate.

---

## Step 8: Partition evolution (the punchline)

This is the operation Delta cannot do without rewriting the entire table.

Your `events` table is currently partitioned by `days(event_ts)`. Imagine traffic has grown 10x and daily partitions are now too coarse — you want hourly partitioning going forward, but you don't want to rewrite two years of historical data.

Run these two `ALTER TABLE` statements:

```sql
ALTER TABLE local.db.events ADD PARTITION FIELD hours(event_ts);
ALTER TABLE local.db.events DROP PARTITION FIELD days(event_ts);
```

Now insert a few new rows with timestamps in the **current year** (e.g., `2026-04-15 14:23:00`).

Look at the `data/` directory:

```bash
ls -R /tmp/iceberg-exercise/db/events/data/
```

You should see **both partitioning schemes coexisting** — old subdirectories named `event_ts_day=...` from before the change, plus new subdirectories named `event_ts_hour=...` from after.

Query across both:

```python
spark.sql("SELECT * FROM local.db.events ORDER BY event_ts").show(truncate=False)
```

The query works seamlessly across the mixed partitioning. The planner reads each file's partition info from the manifests and figures out which to scan based on your filter.

You can also see the partition info per file:

```python
spark.sql("SELECT file_path, partition FROM local.db.events.files").show(truncate=False)
```

> **This is the operation Delta cannot do.** In Delta, changing partitioning means rewriting every existing file. In Iceberg, it's two `ALTER TABLE` statements that complete in milliseconds. For tables that live for years, this is enormous.

---

## Step 9: Compare to what you'd do in Delta

Briefly think through (or discuss):

1. Which steps in this exercise looked basically identical to the Delta version?
2. Which step couldn't be done at all in Delta?
3. The Iceberg metadata tree is more complex than Delta's linear log. What did that complexity buy us in this exercise?

---

## What we covered

- Creating an Iceberg table with a partition transform (`days(event_ts)`)
- Inspecting Iceberg's tree-structured metadata layer
- Querying Iceberg's metadata tables (`.snapshots`, `.history`, `.files`, `.partitions`)
- Updates and time travel — same idea as Delta, different syntax
- Schema evolution via explicit `ALTER TABLE`
- **Partition evolution** — changing the partition spec without rewriting data, the operation that most clearly distinguishes Iceberg from Delta

The takeaway: Delta and Iceberg solve the same problems with different architectures. Most day-to-day operations look very similar. The differences show up at the edges — partition evolution, hidden partitioning, multi-engine support, and the catalog model — and those edges are where the format choice matters most.