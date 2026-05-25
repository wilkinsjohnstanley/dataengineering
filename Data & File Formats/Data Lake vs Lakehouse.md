# Data Lake vs Lakehouse

For years, organizations faced a choice: store everything cheaply in a data lake and accept the chaos, or pay for a structured data warehouse and accept the cost. The **lakehouse** architecture is the answer to that trade-off — it brings warehouse-level reliability to lake-level economics.

## Data Lakes

A **data lake** is a storage repository that holds raw data in its native format — structured, semi-structured, or unstructured — typically on cheap object storage like Amazon S3, Azure Data Lake Storage (ADLS), or Google Cloud Storage (GCS).

The appeal is straightforward:

- **Store anything.** CSVs, JSON, Parquet, images, logs, video — it all goes in.
- **Store it cheaply.** Object storage costs a fraction of what a traditional database charges per terabyte.
- **Decouple storage from compute.** You don't need to decide how you'll query the data when you write it. Different engines (Spark, Presto, Databricks, etc.) can read from the same lake.

### The Problem: Data Swamps

In practice, data lakes degrade quickly without discipline. The industry coined the term **data swamp** for a reason:

- **No schema enforcement.** Anyone can dump files in any format, with any structure, at any time. Nothing stops a producer from changing column names or data types without warning.
- **No ACID transactions.** If a write job fails halfway through, you're left with partial data. Readers can see incomplete writes. There's no rollback.
- **No data quality guarantees.** Duplicate records, missing fields, inconsistent formats — the lake doesn't care.
- **No governance.** Without a catalog or metadata layer, finding out what data exists, who owns it, and whether it's trustworthy becomes a manual investigation.

The result: data engineers spend more time cleaning and debugging than analyzing. Analysts lose trust in the data and go back to asking for SQL Server exports.

## The Lakehouse Architecture

A **lakehouse** keeps the same cheap object storage underneath but adds a **metadata and transaction layer** on top. That layer — implemented by technologies like **Delta Lake**, **Apache Iceberg**, or **Apache Hudi** — gives you the reliability features that data lakes lack.

### What the Lakehouse Adds

| Capability | Data Lake | Lakehouse |
|---|---|---|
| **ACID transactions** | No — partial writes, no rollback | Yes — atomic commits, readers never see incomplete data |
| **Schema enforcement** | No — anything goes | Yes — writes that don't match the schema are rejected |
| **Schema evolution** | Manual and error-prone | Built-in — add columns, rename fields safely |
| **Time travel** | No | Yes — query previous versions of the data |
| **Audit history** | No | Yes — full transaction log of every change |
| **Unified batch and streaming** | Separate pipelines | Same table handles both |

### How It Works (Conceptually)

The lakehouse doesn't replace the files in your lake. Your data is still stored as **Parquet files** (or similar columnar formats) on object storage. What changes is that a **table format** (Delta Lake, Iceberg, or Hudi) sits between the files and the query engine. That table format maintains:

1. **A transaction log** — a record of every change (add file, remove file, update metadata).
2. **Schema metadata** — what columns exist, their types, and constraints.
3. **File-level statistics** — min/max values per column per file, row counts, etc.

When a query engine reads a lakehouse table, it doesn't scan the raw file system. It reads the transaction log first, figures out which files are relevant, and only then reads those files. This is what enables features like time travel (just read an older version of the log) and ACID guarantees (the log is updated atomically).

### The Architecture Stack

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

The table format maintains a transaction log (or metadata tree) that tracks which files belong to the current version of the table, what the schema is, and what changes have been made. Query engines read this metadata to plan efficient queries without scanning every file.

## When to Use Which

There's very little reason to build a new data lake without a lakehouse layer today. The cost overhead is minimal (you're storing small metadata files alongside your data files), and the reliability gains are enormous.

That said, a raw data lake still makes sense for:

- **Landing zones** — the initial drop point for raw, unprocessed data before it enters a governed pipeline.
- **Exploratory / ad-hoc storage** — data science sandboxes where enforcement would slow things down.
- **Archival storage** — data you need to keep but rarely query.

For anything that will be queried by analysts, fed into dashboards, or used as input to downstream systems, a lakehouse table format is the right call.

## Key Takeaway

A lakehouse isn't a separate product you buy — it's an architecture pattern. You take object storage (the lake), add a table format (Delta Lake, Iceberg, or Hudi), and now your "lake" behaves like a warehouse: ACID transactions, schema enforcement, time travel, and governance. You get the economics of a lake with the reliability of a warehouse.
