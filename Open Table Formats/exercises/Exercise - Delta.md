# Exercise 1: Delta Lake Fundamentals

A guided walkthrough of Delta Lake's core operations. We'll create a Delta table, poke around the files on disk to see what Delta actually adds on top of Parquet, then exercise the features that make Delta a real table format: updates, time travel, schema enforcement, and compaction.

The point of this exercise isn't just to run the code — it's to **look at the files between each step** and watch the transaction log accumulate.

---

## Setup

### Environment

You should already have a Python 3.11 venv with PySpark from earlier exercises. We'll add `delta-spark`:

```bash
# Create the venv (one-time, if you don't already have one)
python3.11 -m venv .venv

# Activate it
source .venv/bin/activate          # macOS / Linux
.venv\Scripts\activate.bat         # Windows

# Install dependencies
pip install pyspark delta-spark
```

### SparkSession

Delta needs some extra Spark configuration to register the format and SQL extensions.

```python
import os
import sys
import shutil
from pyspark.sql import SparkSession
from pyspark.sql.functions import col, lit
from delta.tables import DeltaTable

os.environ["PYSPARK_PYTHON"] = sys.executable
os.environ["PYSPARK_DRIVER_PYTHON"] = sys.executable

spark = (
    SparkSession.builder
        .appName("DeltaExercise")
        .config("spark.jars.packages", "io.delta:delta-spark_2.12:3.2.0")
        .config("spark.sql.extensions", "io.delta.sql.DeltaSparkSessionExtension")
        .config("spark.sql.catalog.spark_catalog", "org.apache.spark.sql.delta.catalog.DeltaCatalog")
        .getOrCreate()
)

# Use a clean table path — wipe it if it exists from a previous run
TABLE_PATH = "/tmp/delta-exercise/employees"
shutil.rmtree(TABLE_PATH, ignore_errors=True)
```

> The `spark.jars.packages` line tells Spark to download the Delta connector. The `spark.sql.extensions` and catalog lines wire in Delta's SQL commands (`MERGE`, `OPTIMIZE`, `VACUUM`, `DESCRIBE HISTORY`). The first run will take a moment as Spark downloads the JARs.

---

## Step 1: Create a Delta table

Build a small DataFrame and write it as Delta.

```python
employees_data = [
    (1, "Alice",   10, 95000,  2019),
    (2, "Bob",     20, 62000,  2021),
    (3, "Carol",   10, 110000, 2017),
    (4, "Dan",     30, 78000,  2020),
    (5, "Eve",     20, 71000,  2022),
    (6, "Frank",   10, 85000,  2023),
]

employees = spark.createDataFrame(
    employees_data,
    ["id", "name", "dept_id", "salary", "hire_year"]
)

employees.write.format("delta").save(TABLE_PATH)
```

> The only thing that makes this a Delta table instead of a Parquet write is `.format("delta")`. That's it. No schema declarations, no CREATE TABLE — Delta inferred everything from the DataFrame.

---

## Step 2: Look at what's on disk

This is the most important step in the exercise. Open a terminal and inspect the table directory:

```bash
ls -la /tmp/delta-exercise/employees/
ls -la /tmp/delta-exercise/employees/_delta_log/
```

You should see:
- A handful of `part-*.snappy.parquet` files — the actual data
- A `_delta_log/` directory with `00000000000000000000.json` inside

Now read that JSON file:

```bash
cat /tmp/delta-exercise/employees/_delta_log/00000000000000000000.json
```

You'll see commit metadata, the schema, and `add` entries for each Parquet file written.

> **This is the entire difference between a Delta table and a pile of Parquet files.** Delete the `_delta_log/` directory and you have plain Parquet. The log is what gives you ACID, time travel, updates, and everything else.

---

## Step 3: Read the table back

Reading is just `format("delta")`:

```python
df = spark.read.format("delta").load(TABLE_PATH)
df.show()
df.printSchema()
```

> Spark consults the `_delta_log/` to figure out which Parquet files are currently active, then reads them. With one commit, there's only one set of files — but this same mechanism handles tables with thousands of commits.

---

## Step 4: Append more data

Add a couple more employees:

```python
new_employees = spark.createDataFrame(
    [
        (7, "Grace", 30, 105000, 2018),
        (8, "Heidi", 20, 58000,  2024),
    ],
    ["id", "name", "dept_id", "salary", "hire_year"]
)

new_employees.write.format("delta").mode("append").save(TABLE_PATH)
```

Now look at `_delta_log/` again:

```bash
ls /tmp/delta-exercise/employees/_delta_log/
```

You should see a new file: `00000000000000000001.json`. That's the second commit.

```bash
cat /tmp/delta-exercise/employees/_delta_log/00000000000000000001.json
```

Notice it only contains the `add` entries for the *new* Parquet files. The original files from commit 0 are still active — Delta replays the whole log to figure out the current file set.

---

## Step 5: Update a row

Give everyone in department 10 a 5% raise.

```python
dt = DeltaTable.forPath(spark, TABLE_PATH)

dt.update(
    condition="dept_id = 10",
    set={"salary": "salary * 1.05"}
)

spark.read.format("delta").load(TABLE_PATH).orderBy("id").show()
```

Look at `_delta_log/` once more. There's now a `00000000000000000002.json`. Read it:

```bash
cat /tmp/delta-exercise/employees/_delta_log/00000000000000000002.json
```

You should see both `remove` entries (for the old Parquet files that contained the affected rows) and `add` entries (for the newly-written files with the updated salaries).

```bash
ls /tmp/delta-exercise/employees/*.parquet
```

Notice: the old Parquet files **are still on disk**. They're just marked as removed in the log. They stay there until vacuumed — which is exactly what makes time travel work.

> Updates don't modify Parquet files. They rewrite affected files entirely and log the swap. The old files are kept to support time travel.

---

## Step 6: Time travel

Read the table as it was at version 0 — before the appends, before the update.

```python
v0 = spark.read.format("delta").option("versionAsOf", 0).load(TABLE_PATH)
v0.orderBy("id").show()
```

You should see the original 6 employees with their original salaries.

Compare to version 1 (after the append, before the update):

```python
v1 = spark.read.format("delta").option("versionAsOf", 1).load(TABLE_PATH)
v1.orderBy("id").show()
```

8 employees, but department 10 still at the original salaries.

Then version 2 (current):

```python
v2 = spark.read.format("delta").option("versionAsOf", 2).load(TABLE_PATH)
v2.orderBy("id").show()
```

8 employees, with the raise applied.

You can also see the full history:

```python
dt.history().select("version", "timestamp", "operation", "operationParameters").show(truncate=False)
```

> Time travel works because every version's data files are still on disk and the log records which files were active at each version. Spark just replays the log up to the requested version and reads the corresponding files.

---

## Step 7: Schema enforcement

Try to append a DataFrame with an extra column:

```python
bad_data = spark.createDataFrame(
    [(9, "Ivan", 30, 92000, 2021, "ivan@example.com")],
    ["id", "name", "dept_id", "salary", "hire_year", "email"]
)

# This should fail
try:
    bad_data.write.format("delta").mode("append").save(TABLE_PATH)
except Exception as e:
    print("Write rejected:", str(e)[:200])
```

The write fails because the new DataFrame has a column (`email`) that the table doesn't have. **This is a feature, not a bug** — it catches schema drift before bad data corrupts the table.

Now opt in to schema evolution and try again:

```python
bad_data.write.format("delta") \
    .mode("append") \
    .option("mergeSchema", "true") \
    .save(TABLE_PATH)

spark.read.format("delta").load(TABLE_PATH).orderBy("id").show()
```

Now it succeeds. The `email` column has been added to the table's schema. Existing rows show `null` for that column because the old Parquet files don't have it.

> The default — strict enforcement — is the right default. The most common data quality failure is "an upstream job changed its output schema and silently corrupted my table for two weeks." Strict enforcement makes that failure loud and immediate.

---

## Step 8: Create some small files (intentionally)

To see compaction in action, we need a small-files problem. Write 20 single-row appends in a loop:

```python
for i in range(100, 120):
    spark.createDataFrame(
        [(i, f"Person{i}", 10, 50000 + i, 2024, None)],
        ["id", "name", "dept_id", "salary", "hire_year", "email"]
    ).write.format("delta").mode("append").save(TABLE_PATH)
```

Count the Parquet files:

```bash
ls /tmp/delta-exercise/employees/*.parquet | wc -l
```

You should see 20+ files now, most of them tiny. This is the small-files problem in miniature — in production it might be 50,000 files instead of 20.

---

## Step 9: Compact with OPTIMIZE

Run `OPTIMIZE` to merge those small files:

```python
spark.sql(f"OPTIMIZE delta.`{TABLE_PATH}`").show(truncate=False)
```

The output tells you how many files were rewritten and into how many.

Look at the directory again:

```bash
ls /tmp/delta-exercise/employees/*.parquet | wc -l
```

There are now *more* files than before, not fewer. That's because `OPTIMIZE` doesn't delete the old small files — it writes new compacted ones and marks the old ones as removed in the log. The old files are still on disk; they just aren't part of the current table.

```bash
cat /tmp/delta-exercise/employees/_delta_log/$(ls /tmp/delta-exercise/employees/_delta_log/ | tail -n 1)
```

The most recent log entry shows many `remove` entries (the old small files) and a few `add` entries (the new compacted files).

```python
spark.read.format("delta").load(TABLE_PATH).count()
```

Same row count as before. Compaction is transparent to readers — same data, just laid out better for future queries.

> Compaction speeds up queries by reducing file count, but it doesn't reclaim disk space. For that, you'd need to `VACUUM` — which would delete the old files and break time travel back past the vacuum point. Different operation, different purpose, different schedule.

---

## What we covered

- Writing and reading a Delta table — just `format("delta")` on top of normal Spark APIs
- Looking at the on-disk layout: Parquet files plus the `_delta_log/` transaction log
- How appends and updates show up in the log (add and remove entries)
- Why old files stay on disk (time travel, and how updates work without modifying Parquet)
- Reading historical versions with `versionAsOf`
- Schema enforcement as the safe default, with `mergeSchema` as the explicit opt-in
- The small-files problem and how `OPTIMIZE` addresses it
- Why compaction increases on-disk file count even though it improves query performance

The mental model to take away: **a Delta table is Parquet files plus a transaction log.** Every operation is some combination of writing new Parquet files and appending an entry to the log. Once that clicks, Delta's behavior — including the things it can't do, like changing partitioning — follows naturally.