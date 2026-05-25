# Delta Lake

Delta Lake is an open-source **table format** that sits on top of Parquet files in object storage (S3, ADLS, GCS, or local disk). It turns a directory of Parquet files into something that behaves like a real database table — with ACID transactions, updates, deletes, time travel, and schema evolution — without needing a database server.

It came out of Databricks and is now a Linux Foundation project. The Spark integration ships as the `delta-spark` package and works with vanilla open-source Spark.

## What's actually on disk

A Delta table is a directory. Inside, you'll find:

```
my_table/
├── _delta_log/
│   ├── 00000000000000000000.json
│   ├── 00000000000000000001.json
│   ├── 00000000000000000002.json
│   └── ...
├── part-00000-abc123.snappy.parquet
├── part-00001-def456.snappy.parquet
└── part-00002-ghi789.snappy.parquet
```

Two things to notice:

- The data files are just **regular Parquet files**. Any tool that reads Parquet can read them.
- The `_delta_log/` directory holds the **transaction log** — a sequence of JSON files, one per commit. This is what makes the directory a Delta table instead of just a pile of Parquet.

If you delete `_delta_log/`, you're left with plain Parquet. The log is the entire difference between "files in a folder" and "a table."

## The transaction log

Each JSON file in `_delta_log/` records one commit. A commit describes what changed: which files were added, which were removed, what the schema looks like, and metadata about the operation.

A simplified commit looks like this:

```json
{"commitInfo": {"timestamp": 1730000000000, "operation": "WRITE", "operationParameters": {"mode": "Append"}}}
{"add": {"path": "part-00003-xyz.snappy.parquet", "size": 1024, "modificationTime": 1730000000000}}
{"remove": {"path": "part-00001-def456.snappy.parquet", "deletionTimestamp": 1730000000000}}
```

Reading a Delta table means: replay the log to figure out which Parquet files are currently active, then read those files. Files marked `remove` are skipped — but they stay on disk for time travel until vacuumed.

**Key properties this gives you:**

| Property | How the log delivers it |
|---|---|
| ACID transactions | Each commit is atomic — the JSON file either exists or doesn't. Readers see a consistent snapshot. |
| Concurrent writes | Optimistic concurrency: writers compete to create the next numbered log file; the loser retries. |
| Time travel | Replay the log up to version N (or up to a timestamp) to reconstruct the table as it was then. |
| Schema enforcement | The current schema is in the log; writes that violate it are rejected. |
| Updates and deletes on Parquet | Rewrite affected files, log the old ones as removed and the new ones as added. |

## Setting up Delta with Spark

```python
from pyspark.sql import SparkSession

spark = (
    SparkSession.builder
        .appName("DeltaDemo")
        .config("spark.jars.packages", "io.delta:delta-spark_2.12:3.2.0")
        .config("spark.sql.extensions", "io.delta.sql.DeltaSparkSessionExtension")
        .config("spark.sql.catalog.spark_catalog", "org.apache.spark.sql.delta.catalog.DeltaCatalog")
        .getOrCreate()
)
```

The `delta-spark` package adds the `delta` format and the SQL extensions for Delta-specific commands like `MERGE`, `OPTIMIZE`, and `VACUUM`. No Databricks required.

## Writes

Write a DataFrame as a Delta table by specifying the format:

```python
df.write.format("delta").save("/tmp/employees")
```

Append to an existing table:

```python
new_rows.write.format("delta").mode("append").save("/tmp/employees")
```

Overwrite the entire table:

```python
df.write.format("delta").mode("overwrite").save("/tmp/employees")
```

> Each write produces a new commit in `_delta_log/`. Append adds new Parquet files; overwrite logically removes all current files and adds new ones (the old files stay on disk until vacuumed, which is what makes time travel work).

### Updates, deletes, and merges

This is what Parquet alone can't do. Once a table is Delta, you can mutate it.

```python
from delta.tables import DeltaTable

dt = DeltaTable.forPath(spark, "/tmp/employees")

# Update
dt.update(
    condition="dept_id = 10",
    set={"salary": "salary * 1.05"}
)

# Delete
dt.delete(condition="hire_year < 2018")

# Merge (upsert)
dt.alias("target").merge(
    updates_df.alias("source"),
    "target.id = source.id"
).whenMatchedUpdateAll() \
 .whenNotMatchedInsertAll() \
 .execute()
```

Behind the scenes: Spark finds the Parquet files containing affected rows, reads them, applies the change, writes new Parquet files, and logs the old files as removed and the new ones as added. The original files are untouched on disk — that's how time travel still works after an update.

## Reads

Reading a Delta table is just a read with the `delta` format:

```python
df = spark.read.format("delta").load("/tmp/employees")
df.show()
```

### Time travel

Read the table as it was at an earlier version or timestamp:

```python
# By version number
old = spark.read.format("delta").option("versionAsOf", 0).load("/tmp/employees")

# By timestamp
old = spark.read.format("delta").option("timestampAsOf", "2024-01-01").load("/tmp/employees")
```

This works because the old Parquet files are still on disk and the log records which files belonged to which version. Spark just replays the log up to the requested version and reads those files.

### History

```python
dt = DeltaTable.forPath(spark, "/tmp/employees")
dt.history().show(truncate=False)
```

Shows every commit: timestamp, operation, user, and a summary of what changed. Useful for debugging and auditing.

## Schema enforcement and evolution

By default, Delta **enforces** the schema — a write whose columns don't match the existing table is rejected. This prevents accidental schema corruption.

To intentionally evolve the schema (e.g., add a new column), opt in:

```python
new_df.write.format("delta") \
    .mode("append") \
    .option("mergeSchema", "true") \
    .save("/tmp/employees")
```

The new column is added to the table's schema (recorded in the log). Older Parquet files don't have the column; reads return `null` for those rows.

## What Delta does not give you for free

- **Storage cleanup is manual.** Old files for time travel pile up until you `VACUUM`.
- **Small files happen.** Streaming or frequent appends produce many small Parquet files; you compact with `OPTIMIZE`.
- **Partition layout is fixed.** Once you choose partition columns, changing them later means rewriting the table. (Iceberg handles this differently — it's the headline difference between the two formats.)

These are addressed in the Table Maintenance notes.

## Quick reference

| Operation | Code |
|---|---|
| Write | `df.write.format("delta").save(path)` |
| Append | `df.write.format("delta").mode("append").save(path)` |
| Read | `spark.read.format("delta").load(path)` |
| Read at version | `spark.read.format("delta").option("versionAsOf", N).load(path)` |
| Update | `DeltaTable.forPath(spark, path).update(condition, set)` |
| Delete | `DeltaTable.forPath(spark, path).delete(condition)` |
| Merge / upsert | `dt.alias("t").merge(src, cond).whenMatchedUpdateAll().whenNotMatchedInsertAll().execute()` |
| History | `dt.history().show()` |
| Schema evolution | `.option("mergeSchema", "true")` on write |