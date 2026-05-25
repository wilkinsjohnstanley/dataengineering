# ACID on Distributed Storage

**ACID** stands for **Atomicity, Consistency, Isolation, Durability** — four properties that database systems have guaranteed for decades. Traditional data lakes built on HDFS or cloud object storage (S3, ADLS, GCS) had none of them. Modern table formats like Delta Lake, Apache Iceberg, and Apache Hudi exist primarily to bring ACID guarantees to distributed file-based storage.

## The Four Properties

### Atomicity

A transaction either completes entirely or has no effect at all. There's no in-between state where half the files got written and half didn't.

**Without atomicity:** A Spark job writing 200 Parquet files crashes after writing 150. Downstream consumers see a partial result — some data is there, some isn't. Rerunning the job may produce duplicates unless you manually clean up.

**With atomicity:** The write either commits all 200 files or none of them. If the job crashes, the partial files are invisible to readers.

### Consistency

The data always moves from one valid state to another. Schema constraints, NOT NULL rules, and CHECK constraints are enforced — a write that violates them is rejected.

**Without consistency:** Nothing stops a producer from writing a file with 12 columns when the table expects 10, or inserting a string into a numeric column. Readers discover the problem at query time.

**With consistency:** The write is rejected at commit time. The table stays in a known-good state.

### Isolation

Concurrent readers and writers don't interfere with each other. A reader sees a consistent snapshot even while a write is in progress.

**Without isolation:** A reader scanning a directory while a writer is replacing files might see a mix of old and new data — or fail with a `FileNotFoundException` because a file was deleted mid-scan.

**With isolation:** Readers and writers operate on separate snapshots. Readers always see a complete, consistent version of the table.

### Durability

Once a transaction commits, the data survives failures — it's persisted to reliable storage, not just sitting in memory or a temporary buffer.

On cloud object storage, durability is largely inherited from the storage layer itself (S3 offers 99.999999999% durability). The table format's job is to make sure the *commit record* is also durable so that the system knows which files belong to the current table version.

## Why Traditional Data Lakes Lacked ACID

A traditional data lake is just files in folders. There's no transaction log, no commit protocol, no metadata layer coordinating reads and writes. The filesystem (S3, ADLS) provides basic file operations — PUT, GET, DELETE — but nothing resembling a transaction.

This led to well-known problems:

| Problem | What Happens |
|---|---|
| **Partial writes** | Job crashes mid-write, leaving orphaned files that corrupt query results |
| **Read-write conflicts** | Readers see inconsistent data while a write is in progress |
| **No schema enforcement** | Any file in the right directory is "part of the table," regardless of its schema |
| **No rollback** | If bad data lands, there's no built-in way to undo it — manual file deletion and re-processing required |
| **Concurrent write conflicts** | Two jobs writing to the same partition can silently overwrite each other's data |

Teams worked around these issues with elaborate conventions: staging directories, lock files, partition-level overwrites, file naming schemes. These were fragile, error-prone, and different at every organization.

## How Modern Table Formats Deliver ACID

Delta Lake, Iceberg, and Hudi all follow the same core idea: add a **metadata/transaction log** alongside the data files.

### The Transaction Log

Every change to the table — adding files, removing files, changing schema — is recorded as an entry in a log.

**Delta Lake** uses a `_delta_log/` directory containing JSON (and periodically Parquet checkpoint) files, numbered sequentially:

```
_delta_log/
    00000000000000000000.json   # Table created
    00000000000000000001.json   # First insert
    00000000000000000002.json   # Second insert
    00000000000000000003.json   # Delete operation
    00000000000000000010.checkpoint.parquet  # Checkpoint
```

**Iceberg** uses a metadata tree: `metadata/` files pointing to `manifest lists` pointing to `manifest files` pointing to data files.

The transaction log is the source of truth. To read the current state of the table, the engine replays the log (or reads the latest checkpoint) to determine which data files are "live."

### Commit Protocol

When a write completes, it attempts to commit by writing a new log entry. This commit is **atomic** — on cloud storage, it relies on atomic PUT-if-absent semantics (or a lock/catalog for coordination).

If two writers try to commit at the same time, one wins and the other must retry (this is **optimistic concurrency control**). The retry re-evaluates whether the write is still valid given the new state.

### How Reads Stay Isolated

When a reader opens a table, it reads the transaction log up to a specific version. All subsequent reads in that query use that snapshot — even if new commits land while the query is running. This is **snapshot isolation**.

```python
# In Delta Lake, every read implicitly uses the latest committed snapshot
df = spark.read.format("delta").load("/data/warehouse/orders/")

# We can also explicitly read a specific version
df_v5 = (spark.read
    .format("delta")
    .option("versionAsOf", 5)
    .load("/data/warehouse/orders/")
)
```

## ACID in Practice

### Safe Overwrites

Without ACID, overwriting a partition means deleting old files and writing new ones — a window where the partition is empty. With ACID, the overwrite is atomic.

```python
(df_corrected
    .write
    .format("delta")
    .mode("overwrite")
    .option("replaceWhere", "order_year = 2025 AND order_month = 3")
    .save("/data/warehouse/orders/")
)
```

The old files are only "removed" in the log after the new files are fully written and the commit succeeds. Readers never see an empty partition.

### Concurrent Writes

Two pipelines writing to different partitions of the same Delta table can run concurrently without conflict. If they touch overlapping data, the optimistic concurrency protocol detects the conflict and one writer retries.

```sql
-- Pipeline A: appending today's data
INSERT INTO orders
SELECT * FROM staging_orders WHERE order_date = '2025-09-15';

-- Pipeline B: updating returned-order flags (can run concurrently)
UPDATE orders SET is_returned = true
WHERE order_id IN (SELECT order_id FROM returns_feed);
```

### Reliable Upserts (MERGE)

`MERGE` (upsert) is an atomic read-modify-write operation. Without ACID, implementing upserts on a data lake required reading the whole partition, modifying it in memory, and rewriting it — with a window for corruption. With ACID, it's a single atomic transaction.

```sql
MERGE INTO target_orders AS t
USING incoming_orders AS s
ON t.order_id = s.order_id
WHEN MATCHED THEN
    UPDATE SET t.quantity = s.quantity, t.unit_price = s.unit_price
WHEN NOT MATCHED THEN
    INSERT *;
```

## Why This Matters for Data Pipelines

ACID guarantees let us treat a data lake like a database. We can:

- **Retry failed jobs** without worrying about duplicates or partial state
- **Run concurrent pipelines** that touch the same tables safely
- **Roll back bad writes** instead of scrambling to identify and delete corrupt files
- **Trust query results** — readers always see a complete, consistent snapshot
- **Enforce schema contracts** between producers and consumers

Before these table formats existed, achieving reliability on a data lake required significant custom engineering. Now it's built into the storage layer.
