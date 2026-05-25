# Apache Iceberg

Apache Iceberg is an open-source **table format** that, like Delta Lake, sits on top of Parquet files (or ORC, or Avro) and turns them into a real table — with ACID transactions, updates, deletes, time travel, and schema evolution. It originated at Netflix to fix the limitations of Hive tables on petabyte-scale data and is now an Apache top-level project.

Iceberg solves the same problems as Delta. The differences are in how it tracks state on disk and what it lets you do with that state — most notably, **partition evolution** and engine neutrality.

## What's actually on disk

An Iceberg table is also a directory, but the layout is structured differently from Delta:

```
my_table/
├── data/
│   ├── 00000-0-abc.parquet
│   ├── 00001-0-def.parquet
│   └── ...
└── metadata/
    ├── v1.metadata.json
    ├── v2.metadata.json
    ├── v3.metadata.json
    ├── snap-1234567890-1.avro       ← manifest list
    ├── snap-2345678901-1.avro
    ├── abc-m0.avro                   ← manifest file
    └── def-m0.avro
```

Two top-level folders: `data/` for Parquet, `metadata/` for everything else. The metadata layer is a **tree**, not a linear log:

```
metadata.json (current table state, schema, partition spec, snapshot pointer)
    └── manifest list (one per snapshot — points to manifest files for that snapshot)
            └── manifest files (each lists data files + per-file stats: row counts, min/max per column)
                    └── data files (Parquet)
```

Compared to Delta's linear `_delta_log/` of JSON commits, Iceberg's tree structure is more elaborate but enables fast query planning on enormous tables — the engine can prune entire manifests using the per-file statistics without ever opening the data files.

## Snapshots, not commits

Every change to an Iceberg table produces a new **snapshot** — a complete, immutable view of the table at a point in time. The current `metadata.json` points to the current snapshot; older snapshots remain accessible for time travel until expired.

Where Delta says "the log up to commit N defines the table at version N," Iceberg says "snapshot N is the table at version N." Same idea, different mechanism.

## Setting up Iceberg with Spark

```python
from pyspark.sql import SparkSession

spark = (
    SparkSession.builder
        .appName("IcebergDemo")
        .config("spark.jars.packages", "org.apache.iceberg:iceberg-spark-runtime-3.5_2.12:1.6.0")
        .config("spark.sql.extensions", "org.apache.iceberg.spark.extensions.IcebergSparkSessionExtensions")
        .config("spark.sql.catalog.local", "org.apache.iceberg.spark.SparkCatalog")
        .config("spark.sql.catalog.local.type", "hadoop")
        .config("spark.sql.catalog.local.warehouse", "/tmp/iceberg-warehouse")
        .getOrCreate()
)
```

A few things to notice that differ from Delta:

- Iceberg requires a **catalog** — a registry that tracks which tables exist and where their metadata lives. Above, we configure a `local` catalog using the `hadoop` type (just stores everything on local disk). In production, you'd typically use a Hive Metastore, AWS Glue, or the Nessie/REST catalogs.
- Tables are addressed by name (`local.db.employees`), not by path. The catalog handles the path resolution.

## Writes

Iceberg leans hard on SQL:

```python
spark.sql("""
    CREATE TABLE local.db.employees (
        id BIGINT,
        name STRING,
        dept_id INT,
        salary DOUBLE,
        hire_date DATE
    ) USING iceberg
    PARTITIONED BY (days(hire_date))
""")

spark.sql("INSERT INTO local.db.employees VALUES (1, 'Alice', 10, 95000, DATE '2019-03-15')")
```

DataFrame API works too:

```python
df.writeTo("local.db.employees").append()
df.writeTo("local.db.employees").overwritePartitions()
```

### Updates, deletes, and merges

Same SQL you'd write against any database:

```python
spark.sql("UPDATE local.db.employees SET salary = salary * 1.05 WHERE dept_id = 10")
spark.sql("DELETE FROM local.db.employees WHERE hire_date < DATE '2018-01-01'")

spark.sql("""
    MERGE INTO local.db.employees AS t
    USING updates AS s
    ON t.id = s.id
    WHEN MATCHED THEN UPDATE SET *
    WHEN NOT MATCHED THEN INSERT *
""")
```

Under the hood, Iceberg supports two strategies for row-level changes: **copy-on-write** (rewrite affected files, like Delta) and **merge-on-read** (write small delete files alongside data files; resolve at read time). Copy-on-write is the default; merge-on-read is faster for writes, slower for reads, and useful for streaming workloads with frequent updates.

## Reads

```python
df = spark.read.table("local.db.employees")
df.show()
```

### Time travel

```python
# By snapshot ID
df = spark.read.option("snapshot-id", 1234567890).table("local.db.employees")

# By timestamp
df = spark.read.option("as-of-timestamp", 1730000000000).table("local.db.employees")

# Or in SQL
spark.sql("SELECT * FROM local.db.employees VERSION AS OF 1234567890")
spark.sql("SELECT * FROM local.db.employees TIMESTAMP AS OF '2024-01-01 00:00:00'")
```

### Inspecting the metadata

Iceberg exposes its internal metadata as queryable tables — useful for understanding what's going on and for debugging:

```python
spark.sql("SELECT * FROM local.db.employees.snapshots").show()
spark.sql("SELECT * FROM local.db.employees.history").show()
spark.sql("SELECT * FROM local.db.employees.files").show()
spark.sql("SELECT * FROM local.db.employees.manifests").show()
spark.sql("SELECT * FROM local.db.employees.partitions").show()
```

This is something Delta doesn't expose as cleanly — in Delta you mostly use `DESCRIBE HISTORY` and direct file inspection.

## Partition evolution

This is Iceberg's headline feature and the clearest reason teams pick it over Delta.

In Delta (and in Hive-style tables generally), the partition columns are baked into the directory layout. Once you've written a table partitioned by `day`, you can't switch to `hour` without rewriting all the data — the directory structure literally encodes the partitioning.

In Iceberg, partitioning is **metadata, not directory layout**. The data files contain the column values; the manifest files record which partition each file belongs to under the *current* partition spec. Change the spec and old files keep their old partitioning; new files use the new one. Both coexist in the same table.

```python
# Started partitioned by day
spark.sql("""
    CREATE TABLE local.db.events (id BIGINT, ts TIMESTAMP, payload STRING)
    USING iceberg
    PARTITIONED BY (days(ts))
""")

# Years later, traffic grew — switch to hourly partitioning going forward
spark.sql("ALTER TABLE local.db.events ADD PARTITION FIELD hours(ts)")
spark.sql("ALTER TABLE local.db.events DROP PARTITION FIELD days(ts)")
```

Old data stays partitioned by day. New writes use hourly partitions. Queries that filter on `ts` work across both — the planner reads the per-file stats and prunes accordingly. No rewrite, no downtime.

Iceberg also supports **hidden partitioning** via partition transforms (`days(ts)`, `bucket(16, id)`, `truncate(10, name)`) — users write `WHERE ts > '2024-01-01'` and Iceberg figures out which partitions to read. They never need to know the partition columns exist, and there's no need to add a separate `event_date` column to filter on.

## Schema evolution

Iceberg handles schema changes by ID, not by name or position. Every column has a unique internal ID, so renames don't break anything and dropped columns can never be accidentally resurrected:

```python
spark.sql("ALTER TABLE local.db.employees ADD COLUMN email STRING")
spark.sql("ALTER TABLE local.db.employees RENAME COLUMN dept_id TO department_id")
spark.sql("ALTER TABLE local.db.employees DROP COLUMN email")
spark.sql("ALTER TABLE local.db.employees ALTER COLUMN salary TYPE BIGINT")
```

All safe, all metadata-only operations. No data files are touched.

## Delta vs Iceberg comparison

Both formats solve the same core problems. The differences matter for specific situations.

| Dimension | Delta Lake | Iceberg |
|---|---|---|
| Origin | Databricks (now Linux Foundation) | Netflix (now Apache) |
| Metadata structure | Linear JSON log | Tree of metadata.json → manifest list → manifests |
| Partition evolution | Not supported (rewrite required) | Supported, no rewrite |
| Hidden partitioning | No | Yes (via transforms) |
| Schema evolution | By name | By column ID (rename-safe) |
| Engine support | Best on Spark/Databricks; growing elsewhere | Broad: Spark, Trino, Flink, Snowflake, BigQuery, Fabric |
| Catalog requirement | Optional (path-based works) | Required (catalog manages tables) |
| Row-level changes | Copy-on-write | Copy-on-write *or* merge-on-read |
| Inspection | `DESCRIBE HISTORY`, file system | Rich metadata tables (`.snapshots`, `.files`, etc.) |
| Maturity in non-Databricks ecosystems | Good and improving | Stronger; the de facto standard for vendor-neutral lakehouses |

**When teams pick Delta:** already on Databricks, want the tightest Spark integration, simpler mental model, don't need partition evolution.

**When teams pick Iceberg:** multi-engine environment (Spark + Trino + Snowflake all reading the same tables), need partition evolution, want vendor neutrality, building on AWS/GCP without Databricks.

The two formats are converging in capability — both have ACID, time travel, schema evolution, and good Spark support. The architectural differences (linear log vs metadata tree, catalog-optional vs catalog-required, partition evolution) are the things that don't change and are the right basis for choosing.

## Quick reference

| Operation | Code |
|---|---|
| Create table | `CREATE TABLE catalog.db.name (...) USING iceberg` |
| Insert | `INSERT INTO catalog.db.name VALUES (...)` or `df.writeTo("...").append()` |
| Read | `spark.read.table("catalog.db.name")` |
| Time travel | `option("snapshot-id", id)` or `VERSION AS OF` / `TIMESTAMP AS OF` in SQL |
| Update | `UPDATE catalog.db.name SET ... WHERE ...` |
| Delete | `DELETE FROM catalog.db.name WHERE ...` |
| Merge | `MERGE INTO ... USING ... ON ... WHEN MATCHED ...` |
| Add column | `ALTER TABLE ... ADD COLUMN ...` |
| Add partition field | `ALTER TABLE ... ADD PARTITION FIELD hours(ts)` |
| Inspect snapshots | `SELECT * FROM catalog.db.name.snapshots` |
| Inspect data files | `SELECT * FROM catalog.db.name.files` |