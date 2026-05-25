# Table Concepts

Before getting into how Delta Lake and Iceberg work, it's worth being precise about what a "table" actually means in a lakehouse — and what guarantees and capabilities the table format is providing on top of plain Parquet files. These concepts apply to both Delta and Iceberg (and to traditional databases). The table formats are different implementations of the same underlying ideas.

## ACID

ACID is a set of four guarantees that a table makes about how transactions behave. The acronym predates the lakehouse by decades — it comes from relational database theory — but it's exactly what table formats added to data lakes.

| Property | Guarantee |
|---|---|
| **Atomicity** | A transaction either fully succeeds or has no effect. No partial writes. |
| **Consistency** | The table moves from one valid state to another. Constraints (like schema) are enforced. |
| **Isolation** | Concurrent transactions don't see each other's in-progress changes. Each sees a consistent snapshot. |
| **Durability** | Once committed, a transaction survives crashes. The change is persisted. |

### Why this matters for data lakes

Plain Parquet on object storage gives you almost none of this. Consider a job that writes 1,000 Parquet files to a folder:

- **No atomicity.** If the job dies after writing 600 files, you have a half-written dataset. Readers see the partial result.
- **No isolation.** A reader scanning the folder while the writer is mid-write sees whatever subset of files happens to exist at each moment.
- **No consistency.** Nothing checks that the new files have the same schema as the old ones.
- **Durability** is the one Parquet-on-object-storage does give you — once a file is uploaded, it's there.

Table formats fix this with a transaction log (Delta) or metadata snapshots (Iceberg). The trick in both cases is the same: **the act of "publishing" a change is a single atomic operation** — writing one log file or swapping one pointer. Until that atomic step happens, readers don't see the new data files at all. After it happens, they see all of them.

That single atomic publish is the foundation for everything else the table format gives you.

### Isolation in practice

Both Delta and Iceberg use **snapshot isolation**: every reader gets a consistent view of the table as it existed when their query started, even if writers commit new versions during the query. Two readers running at the same time might see different snapshots, and that's fine — each is internally consistent.

Concurrent writers use **optimistic concurrency**: each writer prepares its commit, then attempts to publish. If another writer published first, the second one detects the conflict and either retries (if the changes don't actually conflict — e.g., both appended to different partitions) or fails (if they do — e.g., both updated the same row).

## Designing schemas

A schema is the shape of your table: the column names, their types, and which are nullable. Designing a schema well matters more in a lakehouse than in a transactional database, because lakehouse tables tend to be large, immutable-ish, and queried by many different teams over years.

### Types matter

Picking the right type isn't just about correctness — it affects storage size, query performance, and what operations are possible.

| Concern | Guidance |
|---|---|
| **Numeric precision** | Use `INT` when `INT` is enough; `BIGINT` only when needed. `DOUBLE` for measurements, `DECIMAL(p,s)` for money. |
| **Strings vs. enums** | If a column has a fixed small set of values (e.g., `status`), keep it as a string but document the allowed values. Don't invent enum types — they don't exist in Parquet. |
| **Dates and timestamps** | Use `DATE` for calendar dates, `TIMESTAMP` for points in time. Avoid storing dates as strings — you lose range queries and partitioning options. |
| **Identifiers** | Strings if the IDs are external (UUIDs, account numbers); integers if internal and dense. |
| **Nested structures** | Parquet supports `STRUCT`, `ARRAY`, `MAP`. Use them when the data is genuinely nested; flatten when it isn't. |

### Nullability

Mark a column nullable if `null` is a valid, meaningful value (e.g., `closed_at` on an order — null means "still open"). Mark it non-nullable if `null` would indicate a bug. Both Delta and Iceberg enforce nullability constraints on writes.

### Partition columns

Partitioning physically splits the table's data files into groups based on a column's value (or a transform of it, like `month(created_at)`). Queries that filter on a partition column can skip entire partitions without reading them — this is called **partition pruning**.

Good partition columns:

- **Selective enough** to prune meaningfully (filtering eliminates most of the table)
- **Coarse enough** that you don't get thousands of tiny partitions (each partition is at minimum one file; many small partitions = the small files problem)
- **Commonly used in WHERE clauses** — partitioning by something nobody filters on is wasted overhead
- Often **time-based** (`day`, `month`) since most analytical queries are bounded in time

A common mistake is partitioning by something high-cardinality like `user_id` — you get one partition per user, each containing one tiny file. Performance is worse than no partitioning at all.

> Iceberg's partition transforms (`days(ts)`, `bucket(16, id)`) and partition evolution make partition design less of a one-shot decision than it used to be. Delta's partitioning is closer to the traditional "pick once, live with it" model.

### Column ordering and naming

- Put commonly-filtered columns early in the schema. Some engines optimize column reads better when relevant columns are clustered.
- Use snake_case consistently. Mixed conventions across a table make queries painful.
- Avoid columns with the same name as SQL keywords (`order`, `select`, `from`). Even when escapable with backticks, it bites you eventually.

## Schema evolution and enforcement

Tables outlive the team that designed them. Requirements change: a new column gets added, a column gets renamed, a type needs to widen. Schema evolution is how you make those changes without rewriting the entire table or breaking existing readers. Schema enforcement is what stops accidental changes from corrupting the table in the meantime.

### Enforcement

By default, both Delta and Iceberg **reject writes whose schema doesn't match the table's schema**. If you try to write a DataFrame with an extra column, a missing required column, or a type mismatch, the write fails.

This is the right default. It catches a huge class of bugs — a typo in a column name, a downstream job that drifted out of sync with its source, a malformed record — at write time, before the bad data is in the table.

### Evolution: what's safe vs. what isn't

| Change | Safe? | Why |
|---|---|---|
| Add a new column | Yes | Old files don't have it; reads return null. No rewrite needed. |
| Drop a column | Yes (metadata only) | Old files still contain the data on disk; the table just stops exposing it. |
| Rename a column | Yes in Iceberg, risky in Delta | Iceberg tracks columns by internal ID, so a rename is metadata-only. Delta tracks by name and needs column mapping enabled to rename safely. |
| Widen a type (`INT` → `BIGINT`) | Usually yes | Existing values still fit in the wider type. |
| Narrow a type (`BIGINT` → `INT`) | No | Existing values may not fit. Requires a rewrite. |
| Change semantics of an existing column | No | Not really a schema change — it's a data change pretending to be one. Versioning the column name is safer. |

### Opting in to evolution

Because enforcement is the default, evolving the schema usually requires an explicit opt-in. In Delta:

```python
df.write.format("delta") \
    .mode("append") \
    .option("mergeSchema", "true") \
    .save("/tmp/table")
```

In Iceberg, schema changes are explicit `ALTER TABLE` statements:

```sql
ALTER TABLE catalog.db.events ADD COLUMN session_id STRING;
ALTER TABLE catalog.db.events RENAME COLUMN ts TO event_ts;
```

The explicit-opt-in approach prevents the most common failure mode: a job upstream changes its output schema and silently corrupts the downstream table for weeks before anyone notices.

### Why "by ID" matters (Iceberg)

Iceberg assigns every column a stable internal ID at creation. The column's *name* is just a label that maps to that ID. This means:

- A renamed column keeps its ID — no data files need to be rewritten, and time travel queries still work across the rename.
- A dropped column's ID is retired and never reused — even if you later add a new column with the same name, it gets a new ID. So a query that time-travels to before the drop sees the original column; one that runs against the new schema sees the new column. They don't get confused.

Delta's name-based tracking is simpler conceptually but has these edge cases that "column mapping" mode addresses — turning it on makes Delta more like Iceberg in this respect.

## Time travel and snapshots

A **snapshot** (Iceberg's term) or **version** (Delta's term) is the complete state of the table at one point in its history. Every write creates a new snapshot. Old snapshots remain readable until they're explicitly expired.

This is possible because table formats never modify or delete data files in place. An update writes new files and marks the old ones as no longer current; a delete just marks files as removed. The data files themselves stay on disk. The metadata records, for each snapshot, which files were active at that point.

### What time travel is good for

- **Debugging**: "What did this table look like before yesterday's pipeline ran?" Compare versions to find what changed.
- **Auditing**: Reproduce a report exactly as it was generated last quarter, even though the underlying table has been updated since.
- **Recovery from bad writes**: A pipeline wrote garbage at 2am. Roll the table back to last night's snapshot.
- **Reproducible ML training**: Train a model against a specific snapshot ID so retraining gives the same result.
- **Slow change comparisons**: Diff two snapshots to see what records changed between them.

### How to read an old version

Both formats let you read a previous snapshot by version/snapshot ID or by timestamp. The syntax differs but the idea is identical.

```python
# Delta
old = spark.read.format("delta").option("versionAsOf", 5).load(path)
old = spark.read.format("delta").option("timestampAsOf", "2024-12-01").load(path)
```

```sql
-- Iceberg
SELECT * FROM catalog.db.events VERSION AS OF 1234567890;
SELECT * FROM catalog.db.events TIMESTAMP AS OF '2024-12-01 00:00:00';
```

### Rollback

You can also make an old snapshot the new current state:

```sql
-- Iceberg
CALL catalog.system.rollback_to_snapshot('db.events', 1234567890);
```

```python
# Delta — restore is the equivalent
from delta.tables import DeltaTable
DeltaTable.forPath(spark, path).restoreToVersion(5)
```

This creates a *new* snapshot whose contents match the old one. The intervening snapshots aren't deleted; they remain in history. So rollback itself is reversible.

### The cost: storage

Every snapshot you keep means keeping the data files it references. A table that's been updated heavily for a year, with full retention, can be many times larger on disk than the current state would suggest.

This is the tension: **time travel costs storage, and the operational tool to reclaim that storage is also the tool that destroys time travel.** Iceberg's `expire_snapshots` and Delta's `VACUUM` are how you draw the line — keep N days of history, drop everything older. That's covered in the maintenance notes.

### Snapshots vs. backups

Snapshots are not a backup. They live in the same storage as the active table; if that storage is lost or corrupted, the snapshots go with it. Snapshots protect against logical errors (bad writes, accidental deletes, schema mistakes); real backups protect against physical loss. Production lakehouses need both.