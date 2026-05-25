# Table Formats

When we store data in a data lake, we're ultimately storing files — Parquet files, typically — in folders on object storage. A query engine needs to figure out which of those files to read, what schema they follow, and whether the data is consistent. A **table format** is the abstraction layer that answers those questions.

## The Problem Table Formats Solve

Imagine a Parquet dataset stored as 10,000 files in an S3 bucket. Without a table format, a query engine has to:

1. **List every file** in the directory (slow on object storage — S3 list operations are paginated and expensive).
2. **Assume a schema** by reading the footer of one or more Parquet files and hoping they all agree.
3. **Read all the files** because it has no way to know which ones contain the rows it needs.
4. **Hope nothing changed** mid-read — if another job is writing new files at the same time, the reader might see partial results.

This works for small datasets. It falls apart at scale.

## What a Table Format Actually Is

A table format is a **specification** — a set of rules for how to organize data files and metadata so that query engines can read and write tables reliably. It's not a file format (that's Parquet's job), and it's not a query engine (that's Spark's job). It sits in between.

Concretely, a table format defines:

- **Which files belong to the table** at any point in time (via a transaction log or metadata tree).
- **The schema** of the table — column names, types, nullability.
- **Partition information** — how the data is physically organized on disk.
- **File-level statistics** — min/max values, row counts, null counts per file. This is what enables the engine to skip files that can't contain matching rows.
- **Transaction semantics** — how concurrent reads and writes are coordinated to guarantee consistency.

## The Big Three

Three table formats dominate the ecosystem today:

### Delta Lake

- Created by **Databricks** and open-sourced in 2019.
- Uses a **JSON-based transaction log** (`_delta_log/` directory) stored alongside the data files.
- Tightly integrated with **Spark** and the **Databricks platform**.
- Supports ACID transactions, schema enforcement/evolution, time travel, and Z-ordering (a data layout optimization).
- The default table format in Databricks and the most widely adopted in Spark-based environments.

### Apache Iceberg

- Created at **Netflix**, donated to the **Apache Software Foundation**.
- Uses a **tree of metadata files** (manifest lists and manifest files) rather than a single log.
- Designed to be **engine-agnostic** — works well with Spark, Trino, Flink, Dremio, Snowflake, and others.
- Supports ACID transactions, schema evolution, hidden partitioning (partitions are defined in metadata, not in folder structure), and time travel.
- Gaining rapid adoption, especially outside the Databricks ecosystem.

### Apache Hudi

- Created at **Uber**, also Apache-licensed.
- Focused on **incremental data processing** and upserts (update-or-insert operations).
- Strong in streaming and change-data-capture (CDC) use cases.
- Less broadly adopted than Delta or Iceberg but important in specific workloads.

### Quick Comparison

| Feature | Delta Lake | Apache Iceberg | Apache Hudi |
|---|---|---|---|
| **Primary ecosystem** | Databricks / Spark | Engine-agnostic | Streaming / CDC |
| **Transaction log** | JSON log files | Metadata tree (manifests) | Timeline + file groups |
| **Schema evolution** | Yes | Yes (more flexible) | Yes |
| **Hidden partitioning** | No (folder-based) | Yes | Partial |
| **Time travel** | Yes | Yes | Yes |
| **Adoption trend** | Dominant in Databricks shops | Growing fast across engines | Niche but stable |

## How Table Formats Fit in the Stack

Here's the mental model:

```
 ┌──────────────────────────┐
 │      Query Engine         │   (Spark, Trino, Flink, etc.)
 ├──────────────────────────┤
 │      Table Format         │   (Delta Lake, Iceberg, Hudi)
 ├──────────────────────────┤
 │      File Format          │   (Parquet, ORC, Avro)
 ├──────────────────────────┤
 │      Object Storage       │   (S3, ADLS, GCS, HDFS)
 └──────────────────────────┘
```

- **Object storage** holds the bytes.
- **File format** defines how individual files are structured internally (row groups, columns, compression).
- **Table format** defines how a collection of files forms a single logical table.
- **Query engine** uses the table format's metadata to plan and execute queries efficiently.

This layered design is why you can swap components independently. You can move from Spark to Trino without changing your table format. You can move from Delta to Iceberg without changing your file format (both use Parquet underneath).

## How Table Formats Relate to File Formats

A table format is not a file format. The actual data is still stored in a file format — almost always **Parquet** — on disk. The table format is the layer above that organizes and manages those files.

```
Table Format (Delta Lake / Iceberg)
    ├── metadata (transaction logs, manifests, schemas)
    └── data files (Parquet)
```

Parquet defines how a single file is structured internally (columns, compression, encoding). The table format defines how many Parquet files together form a logical table with transactional semantics.

## Why This Matters

Without a table format, a data lake is just a pile of files. The table format is what turns it into something you can query reliably, update safely, and govern properly. It's the core technology that makes the lakehouse architecture possible.

We'll look at Delta Lake and Iceberg individually in later sections. For now, the key concept is: **the table format is the abstraction layer between raw files and reliable tables**.
