\# From Hive Partitioning to Iceberg Partitioning



\## Quick recap: Hive-style partitioning



In Hive (and plain Parquet on a filesystem, and Delta by default), partitioning means:



\- Pick a column (e.g., `event\_date`).

\- Files get written to directories named after the partition value: `/table/event\_date=2026-04-29/file.parquet`.

\- Query engines prune by reading directory names that match the predicate.



\*\*Pain points:\*\*



\- The partition column has to physically exist in the data and the path. To partition by day from a `timestamp` column, you have to add a derived `event\_date` column yourself and remember to filter on it (`WHERE event\_date = '...'`, not `WHERE event\_ts >= ...`), or the engine can't prune.

\- Changing the partition scheme (e.g., day → hour) means rewriting the entire table.

\- Too many partitions → small-file problems and slow metastore listings. Too few → no pruning benefit.



\## What Iceberg changes



\### 1. Hidden partitioning



You declare partitioning as a \*\*transform\*\* on a source column in the table spec:



```sql

CREATE TABLE events (

&#x20; event\_ts TIMESTAMP,

&#x20; user\_id BIGINT,

&#x20; payload STRING

)

PARTITIONED BY (days(event\_ts), bucket(16, user\_id));

```



There's no derived `event\_date` column. Users query the raw column:



```sql

SELECT \* FROM events WHERE event\_ts >= '2026-04-29';

```



Iceberg applies the `days()` transform internally and prunes correctly. The partition value lives in metadata, not in the directory path.



\*\*Why this matters:\*\* Users don't need to know the partition scheme to get pruning. Filters on the natural column "just work."



\### 2. Partition transforms



Built-in transforms include:



\- `identity(col)` — same as Hive partitioning

\- `year(ts)`, `month(ts)`, `day(ts)`, `hour(ts)` — time bucketing without a derived column

\- `bucket(N, col)` — hash bucketing into N buckets (replaces Hive bucketing, actually works across engines)

\- `truncate(N, col)` — first N chars/digits, useful for prefix-grouping strings or numbers



\### 3. Partition evolution



You can change the partition spec going forward without rewriting old data:



```sql

ALTER TABLE events DROP PARTITION FIELD days(event\_ts);

ALTER TABLE events ADD PARTITION FIELD hours(event\_ts);

```



Old snapshots and files keep their original spec. New writes use the new spec. Each snapshot records which spec it was written under, and readers handle the mix transparently.



In Hive, this would be a full table rewrite or a new table + migration.



\### 4. Sort order as a table property



You can declare a write sort order:



```sql

ALTER TABLE events WRITE ORDERED BY user\_id, event\_ts;

```



Writers sort data within files accordingly. This improves compression (similar values cluster) and predicate pushdown (tighter min/max stats per file → better file skipping). No need to remember to sort on every write.



\## Summary table



| Concern | Hive / plain Parquet | Iceberg |

|---|---|---|

| Partition column | Must exist in data + path | Derived from source column via transform |

| Pruning requires correct filter | Yes (must filter on partition col) | No (filter on natural column works) |

| Change partition scheme | Rewrite whole table | Metadata-only, applies going forward |

| Bucketing | Hive bucketing (engine-incompatible) | `bucket(N, col)` transform, works cleanly |

| Time-based partitioning | Add derived `event\_date` column | `days(ts)` / `hours(ts)` transform |

| Sort order | Per-write responsibility | Table property, writers honor it |



\## Practical guidance



\- Prefer time transforms (`days`, `hours`) over derived date columns.

\- Use `bucket()` for high-cardinality keys (user IDs, etc.) to avoid partition explosion.

\- Start with a coarser partition (`days`) and evolve to finer (`hours`) only if query patterns justify it.

\- Combine partitioning with a declared sort order for best file-skipping.

