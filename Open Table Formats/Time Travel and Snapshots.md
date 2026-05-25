# Time Travel and Snapshots

**Time travel** is the ability to query a previous version of a table — not just the current state, but exactly what the data looked like at some point in the past. This is possible because modern table formats (Delta Lake, Apache Iceberg) keep versioned metadata that tracks every change to the table over time.

## How It Works Mechanically

### The Key Insight: Data Files Are Immutable

When we update or delete rows in a Delta or Iceberg table, the original data files are not modified. Instead:

1. New data files are written containing the updated/inserted rows
2. The transaction log records which files were **added** and which were **removed** (logically, not physically)
3. The old files remain on disk — they're just no longer referenced by the current version

This is an **append-only** metadata model. Each transaction creates a new **snapshot** of the table that points to a specific set of data files.

```
Version 0:  [file_A.parquet, file_B.parquet]              -- initial load
Version 1:  [file_A.parquet, file_B.parquet, file_C.parquet]  -- insert
Version 2:  [file_A.parquet, file_D.parquet, file_C.parquet]  -- update replaced file_B
Version 3:  [file_D.parquet, file_C.parquet]              -- delete removed file_A
```

Reading version 1 means scanning files A, B, and C. Reading version 3 means scanning D and C. The physical files A and B still exist on storage — they're just not part of version 3's snapshot.

### Delta Lake: Transaction Log

Delta Lake records each version in its `_delta_log/` directory as a sequentially numbered JSON file. Each entry lists the file-level **add** and **remove** actions:

```json
// _delta_log/00000000000000000002.json (simplified)
{
  "remove": {"path": "part-00001-file_B.parquet", "timestamp": 1695000000000},
  "add": {"path": "part-00001-file_D.parquet", "size": 48201, "stats": "..."}
}
```

To read version 2, the engine replays log entries 0 through 2 (or reads from the nearest checkpoint) and assembles the list of active files.

### Iceberg: Snapshot Tree

Iceberg maintains a **metadata file** that points to a list of **snapshots**. Each snapshot references a **manifest list**, which in turn references **manifest files** containing the actual data file paths and stats. Rolling back to a prior snapshot means pointing the current metadata at an older snapshot ID.

## Querying Previous Versions

### Delta Lake

**By version number:**

```python
# PySpark
df_v3 = (spark.read
    .format("delta")
    .option("versionAsOf", 3)
    .load("/data/warehouse/orders/")
)
```

```sql
-- SQL
SELECT * FROM orders VERSION AS OF 3;
```

**By timestamp:**

```python
df_historical = (spark.read
    .format("delta")
    .option("timestampAsOf", "2025-09-01T00:00:00Z")
    .load("/data/warehouse/orders/")
)
```

```sql
SELECT * FROM orders TIMESTAMP AS OF '2025-09-01';
```

When using a timestamp, Delta Lake returns the version that was current as of that timestamp — the latest commit at or before the given time.

### Iceberg

```sql
-- By snapshot ID
SELECT * FROM orders FOR SYSTEM_VERSION AS OF 5678901234;

-- By timestamp
SELECT * FROM orders FOR SYSTEM_TIME AS OF TIMESTAMP '2025-09-01 00:00:00';
```

Iceberg also supports querying the **change log** — just the rows that changed between two snapshots:

```sql
-- Incremental reads between two snapshots
SELECT * FROM orders
FOR SYSTEM_VERSION BETWEEN 100 AND 105;
```

## Examining Table History

Before time-traveling, we often need to know *which* version to go back to. Both formats provide history inspection.

**Delta Lake:**

```sql
DESCRIBE HISTORY orders;
```

This returns a table with columns like:

| version | timestamp | operation | operationParameters | ... |
|---|---|---|---|---|
| 5 | 2025-09-15 14:30:00 | MERGE | {predicate: order_id = ...} | |
| 4 | 2025-09-15 10:00:00 | WRITE | {mode: Append} | |
| 3 | 2025-09-14 22:00:00 | DELETE | {predicate: is_test = true} | |

```python
# PySpark
from delta.tables import DeltaTable

dt = DeltaTable.forPath(spark, "/data/warehouse/orders/")
history_df = dt.history()
history_df.select("version", "timestamp", "operation", "operationParameters").show(truncate=False)
```

**Iceberg:**

```sql
SELECT * FROM orders.snapshots;
SELECT * FROM orders.history;
```

## When Time Travel Is Useful

### Auditing and Compliance

Regulations may require proving what data looked like at a specific point in time — when a report was generated, when a decision was made, or before and after a correction.

```sql
-- What did the customer record look like when we ran the quarterly report?
SELECT *
FROM customers TIMESTAMP AS OF '2025-06-30T23:59:59Z'
WHERE customer_id = 42;
```

### Rolling Back Bad Writes

A pipeline bug pushes corrupted data. Instead of figuring out which records are bad and surgically fixing them, we can restore the table to its last known-good version.

**Delta Lake:**

```sql
-- Check what version we want to restore to
DESCRIBE HISTORY orders;

-- Restore to version 4
RESTORE TABLE orders TO VERSION AS OF 4;
```

```python
from delta.tables import DeltaTable

dt = DeltaTable.forPath(spark, "/data/warehouse/orders/")
dt.restoreToVersion(4)
```

`RESTORE` creates a *new* commit that makes the table look like the old version. It doesn't delete the intermediate versions — we can still see the full history, including the bad writes and the restore operation.

**Iceberg:**

```sql
-- Roll back to a previous snapshot
CALL catalog.system.rollback_to_snapshot('db.orders', 5678901234);
```

### Reproducible Analysis

Data science workflows often need to reproduce results. If we know the model was trained on data as of version 12, we can re-read that exact version months later:

```python
training_data = (spark.read
    .format("delta")
    .option("versionAsOf", 12)
    .load("/data/warehouse/features/")
)
```

This eliminates the "it worked last Tuesday" problem.

### Comparing Versions (Debugging)

When results look wrong, comparing the current data with a previous version helps isolate what changed:

```python
current = spark.read.format("delta").load("/data/warehouse/orders/")
previous = (spark.read
    .format("delta")
    .option("versionAsOf", 7)
    .load("/data/warehouse/orders/")
)

# Find rows that were added
new_rows = current.subtract(previous)

# Find rows that were removed
removed_rows = previous.subtract(current)
```

## Retention and Cleanup

Old data files accumulate. Time travel is only possible as long as the old files still exist on storage. At some point, we need to clean up.

### Delta Lake: VACUUM

`VACUUM` deletes data files that are no longer referenced by any version within the retention period.

```sql
-- Delete unreferenced files older than 7 days (the default)
VACUUM orders;

-- Delete unreferenced files older than 24 hours
VACUUM orders RETAIN 24 HOURS;
```

After `VACUUM`, time travel to versions older than the retention period will fail — the data files are gone.

```python
# Setting a shorter retention (use with caution)
spark.conf.set("spark.databricks.delta.retentionDurationCheck.enabled", "false")
```

```sql
-- This will remove old files aggressively
VACUUM orders RETAIN 0 HOURS;
-- WARNING: after this, only the current version is queryable
```

### Iceberg: Expire Snapshots

```sql
CALL catalog.system.expire_snapshots(
    table => 'db.orders',
    older_than => TIMESTAMP '2025-09-01 00:00:00',
    retain_last => 5
);
```

### Choosing a Retention Policy

The retention period is a tradeoff:

- **Longer retention** = more time travel range, more storage cost, more old files
- **Shorter retention** = less storage cost, but less ability to roll back or audit

Common approaches:

- **7 days** (Delta default): enough for operational rollbacks and debugging
- **30 days**: sufficient for most compliance and audit needs
- **90+ days**: for regulated industries or when reproducibility over long periods is required

## Snapshots vs. Backups

Time travel via snapshots is not a replacement for backups. Key differences:

- Snapshots live on the **same storage** as the data — if the storage is lost, snapshots are too
- `VACUUM` / `expire_snapshots` **permanently destroys** old versions
- Snapshots protect against **logical errors** (bad writes, accidental deletes) but not against **infrastructure failures** (storage corruption, accidental bucket deletion)

For disaster recovery, we still need traditional backups or cross-region replication in addition to snapshot-based time travel.
