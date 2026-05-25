# Table Maintenance and Compaction

A new lakehouse table works great. A year-old one without maintenance can be slow, bloated, and expensive to query. Both Delta and Iceberg keep their nice properties — ACID, time travel, easy updates — by accumulating metadata and old data files over time. Maintenance is how you keep that accumulation from degrading the table.

This is the operational side of running a lakehouse. In production, maintenance jobs run on a schedule (usually nightly), separate from the pipelines that read and write the data.

## What goes wrong without maintenance

Three problems compound over time, all of them rooted in how table formats handle changes immutably.

### Small files

Every write produces at least one new Parquet file per partition. Streaming jobs, frequent micro-batches, and merge operations are the worst offenders — a streaming pipeline writing every minute can produce 1,440 tiny files per day per partition.

Why this is bad:

- Each file has overhead — opening it, reading its footer, planning the read.
- Parquet's compression and encoding work better on larger row groups; many small files leave performance on the table.
- Object storage charges per request, so reading 10,000 small files costs more than reading 100 large ones.
- Query planners spend more time planning than actually reading.

A query against a well-maintained table might read 50 files of 256 MB each. The same data after a year of unmaintained streaming writes might be spread across 50,000 files of 0.25 MB each. Same bytes, drastically different query time.

### Stale data files

Updates and deletes don't modify Parquet files in place — they write new ones and mark the old ones as removed in the metadata. The old files stay on disk until you explicitly clean them up. That's the mechanism that makes time travel work.

The cost: a table with heavy update activity can have many times more storage than its current contents would suggest. A 100 GB "current" table might be backed by 800 GB of files on disk, most of them only there to support time travel queries nobody runs.

### Metadata bloat

The transaction log (Delta) or snapshot history (Iceberg) grows with every commit. Tables with high write frequency accumulate thousands or millions of log entries. Reading the log to plan a query gets slower over time.

Both formats have mechanisms to compact metadata too — Delta produces periodic checkpoint files that summarize the log; Iceberg expires old snapshots and rewrites manifests.

## Compaction

Compaction merges many small files into fewer large ones. It's the most impactful maintenance operation in terms of query performance.

### Delta: OPTIMIZE

```sql
-- Compact all files
OPTIMIZE delta.`/tmp/events`;

-- Compact only a subset (much faster on big tables)
OPTIMIZE delta.`/tmp/events` WHERE event_date >= '2024-01-01';
```

Delta picks small files in each partition and rewrites them into target-sized files (default 1 GB, configurable). The old small files get marked as removed in the log; the new compacted files get added. From a reader's perspective, nothing changes — they see the same data, just faster.

`OPTIMIZE` is itself a transaction. It commits atomically. Concurrent reads see either the pre-compaction or post-compaction state, never a half-finished one.

### Iceberg: rewrite_data_files

```sql
CALL catalog.system.rewrite_data_files('db.events');

-- With options
CALL catalog.system.rewrite_data_files(
    table => 'db.events',
    options => map('target-file-size-bytes', '536870912')
);

-- Filter to a subset
CALL catalog.system.rewrite_data_files(
    table => 'db.events',
    where => 'event_date >= "2024-01-01"'
);
```

Same idea: read small files, write fewer larger ones, commit the swap as a new snapshot.

### When to compact

- After bulk loads that produce many files
- On a regular schedule for streaming or frequently-updated tables (nightly is common)
- After heavy `MERGE` or `UPDATE` activity, which tends to fragment files
- Before a known-heavy query workload (e.g., end-of-quarter reporting)

Don't over-compact. Each compaction is a full read and rewrite of the affected files — expensive in compute and S3 transfer costs. For a stable table that doesn't change much, you don't need to compact at all.

## Data layout optimization

Beyond just file size, you can optimize how data is *arranged within* files so queries can skip more data.

### Z-ordering (Delta)

Z-ordering sorts data within files by one or more columns so that records with similar values cluster together. Combined with Parquet's per-file min/max statistics, this lets queries skip files that can't possibly contain matching rows.

```sql
OPTIMIZE delta.`/tmp/events` ZORDER BY (user_id, event_type);
```

Best for columns frequently used in `WHERE` clauses, especially high-cardinality ones where partitioning would create too many partitions.

### Sorting / clustering (Iceberg)

Iceberg supports per-table sort orders that compaction will respect:

```sql
ALTER TABLE catalog.db.events WRITE ORDERED BY user_id;

CALL catalog.system.rewrite_data_files(
    table => 'db.events',
    strategy => 'sort',
    sort_order => 'user_id ASC'
);
```

Iceberg also has Z-order as a sort strategy:

```sql
CALL catalog.system.rewrite_data_files(
    table => 'db.events',
    strategy => 'sort',
    sort_order => 'zorder(user_id, event_type)'
);
```

The mental model is the same as Delta's: reorganize data so that filtering can skip more files using the per-file stats.

## Cleaning up stale files

Compaction reduces small files but doesn't actually delete anything from disk — the old files are still there for time travel. Reclaiming storage is a separate operation, and it's the one that *removes* the ability to time-travel back past the cleanup point.

### Delta: VACUUM

```sql
-- Default retention: 7 days
VACUUM delta.`/tmp/events`;

-- Custom retention
VACUUM delta.`/tmp/events` RETAIN 168 HOURS;

-- Preview without deleting
VACUUM delta.`/tmp/events` DRY RUN;
```

`VACUUM` deletes data files no longer referenced by any version of the table within the retention period. After running, you can no longer time-travel to versions older than the retention window.

> Delta enforces a 7-day minimum retention by default. The reason: a long-running query might still be reading old files. Shortening retention below the longest expected query duration risks deleting files mid-read. To override, set `spark.databricks.delta.retentionDurationCheck.enabled` to `false` — possible, but be sure you know why you're doing it.

### Iceberg: expire_snapshots and remove_orphan_files

Iceberg splits the cleanup into two operations.

**Expire snapshots** drops the metadata for old snapshots and removes data files that are no longer referenced by any retained snapshot:

```sql
CALL catalog.system.expire_snapshots(
    table => 'db.events',
    older_than => TIMESTAMP '2024-01-01 00:00:00'
);

-- Or by retention count
CALL catalog.system.expire_snapshots(
    table => 'db.events',
    retain_last => 30
);
```

**Remove orphan files** finds files in the table's directory that no snapshot references at all — usually leftovers from failed writes:

```sql
CALL catalog.system.remove_orphan_files(table => 'db.events');
```

`remove_orphan_files` does a full directory scan, so it's expensive on large tables. Run it less often than `expire_snapshots` (weekly or monthly is typical).

### Choosing a retention policy

Retention is a tradeoff between storage cost and how far back you want to be able to look.

| Use case | Typical retention |
|---|---|
| Active analytics, debugging recent issues | 7 days |
| Audit, compliance, slow-changing reference data | 30–90 days |
| Regulatory requirements (finance, healthcare) | 7 years or more |
| Large/expensive tables, low debugging needs | 1–3 days |

Some shops keep two retention policies: a short one for the working table and periodic exports to a separate "archive" table for longer history.

## Metadata maintenance

### Delta: checkpoints

Every 10 commits by default, Delta automatically writes a **checkpoint** — a Parquet file that summarizes the state of the log up to that point. Readers use the most recent checkpoint plus any newer JSON commits, so they don't have to replay thousands of log entries from scratch.

This is automatic — there's no command to run. But you can tune the checkpoint interval:

```python
spark.conf.set("spark.databricks.delta.properties.defaults.checkpointInterval", "20")
```

### Iceberg: rewrite_manifests

Iceberg's manifests can fragment as the table changes. `rewrite_manifests` consolidates them:

```sql
CALL catalog.system.rewrite_manifests('db.events');
```

This doesn't touch data files — only the metadata layer. Speeds up query planning on tables with thousands of manifest files.

## A reasonable maintenance schedule

For a typical production table with daily writes:

| Cadence | Operation |
|---|---|
| Nightly | Compaction (`OPTIMIZE` / `rewrite_data_files`) on the day's partitions |
| Nightly | Snapshot expiration / VACUUM with the chosen retention window |
| Weekly | `rewrite_manifests` (Iceberg only) |
| Monthly | `remove_orphan_files` (Iceberg) or full-table `OPTIMIZE` (Delta) |

For low-write tables, weekly is fine for most of these. For high-throughput streaming tables, hourly compaction of the most recent partition is sometimes warranted.

## Operational principles

- **Maintenance jobs are separate from data pipelines.** Different schedule, different cluster, different SLAs. Don't tie compaction to the success of an ingest job.
- **Maintenance commits like any other write.** Concurrent readers and writers see consistent snapshots throughout. There's no "maintenance mode" or table lock.
- **Monitor file counts and table size, not just query latency.** Performance degradation from small files is gradual; you'll catch it earlier by tracking the leading indicators.
- **Cleanup is destructive — for time travel.** Once you `VACUUM` or `expire_snapshots`, the older versions are gone. Set retention by what your team actually needs to look back at, not by storage cost alone.
- **Test maintenance on a staging copy of production data.** Especially the first time you run cleanup with shortened retention. Easy to discover too late that a downstream consumer relied on 90 days of history.

## Quick reference

| Operation | Delta | Iceberg |
|---|---|---|
| Compact small files | `OPTIMIZE table` | `CALL system.rewrite_data_files('table')` |
| Sort/cluster within files | `OPTIMIZE table ZORDER BY (col)` | `rewrite_data_files` with `sort_order` |
| Reclaim storage from old versions | `VACUUM table RETAIN N HOURS` | `CALL system.expire_snapshots('table', older_than => ...)` |
| Find orphan files | n/a (less common in Delta) | `CALL system.remove_orphan_files('table')` |
| Compact metadata | Automatic checkpoints | `CALL system.rewrite_manifests('table')` |
| Inspect history | `DESCRIBE HISTORY table` | `SELECT * FROM table.snapshots` |