# Sorting

## Why Sort Order Matters

**Sorting** controls the physical order of rows within files. While partitioning determines *which directory* a row lives in, sorting determines *where within a file* that row sits — and this has a direct impact on read performance, compression, and predicate pushdown effectiveness.

When data is sorted on a column, consecutive rows share similar values. This enables two things:

1. **Min/max statistics** become much more useful — a file or row group whose `customer_id` ranges from 1 to 50 can be skipped entirely when we filter for `customer_id = 9000`.
2. **Compression ratios improve** — columns with repeated or sequential values compress far better than randomly ordered data.

## Sorting Within Partitions

We can sort data before writing by using `sortWithinPartitions` or `orderBy`:

```python
# Sort within each partition by event_timestamp
df.repartition("date") \
  .sortWithinPartitions("event_timestamp") \
  .write \
  .partitionBy("date") \
  .parquet("/data/events")
```

`sortWithinPartitions` sorts rows within each Spark partition (task) independently. This avoids a global sort across the cluster while still organizing data within each output file.

`orderBy` performs a global sort, which is more expensive and usually unnecessary for write optimization — we care about order *within* files, not across the entire dataset.

## How Sort Order Enables Predicate Pushdown

Columnar formats like Parquet and ORC store **min/max statistics** for each row group (a chunk of rows within a file, typically ~128 MB in Parquet). When we run a query with a filter, the reader checks these statistics and skips row groups whose min/max range doesn't overlap with the filter value.

Consider a file with 1 million rows and a `customer_id` column:

| Scenario | Row Group 1 Range | Row Group 2 Range | Filter: `customer_id = 500` |
|---|---|---|---|
| Unsorted | 1 - 999,000 | 2 - 998,500 | Must read both |
| Sorted | 1 - 500,000 | 500,001 - 1,000,000 | Reads only group 1 |

With sorted data, row group ranges don't overlap, so the statistics eliminate entire chunks. With unsorted data, every row group's range spans nearly the full value space, making statistics useless.

This is sometimes called **data skipping** — the engine skips data it can prove is irrelevant based on file-level or row-group-level metadata.

## Sort Order and Compression

Sorted data compresses better because compression algorithms exploit patterns in adjacent values:

- **Run-length encoding (RLE)**: Consecutive identical values compress to a single value + count. Sorting groups identical values together, maximizing runs.
- **Delta encoding**: Consecutive values that differ by a small, predictable amount (e.g., sorted timestamps) compress to just the deltas.
- **Dictionary encoding**: Columns with repeated values in a row group use a dictionary. Sorting concentrates distinct values, making dictionaries smaller.

The compression improvement can be substantial — 30-50% smaller files is common when sorting on high-repetition columns.

## Choosing Sort Columns

We want to sort on columns that:

- Are used in `WHERE` clauses (to benefit from data skipping)
- Have moderate-to-high cardinality within a partition (to create tight min/max ranges)
- Benefit compression (repeated values, sequential values)

A common pattern: partition by date, then sort by a secondary filter column:

```python
df.repartition("date") \
  .sortWithinPartitions("date", "customer_id") \
  .write \
  .partitionBy("date") \
  .parquet("/data/events")
```

This gives us partition pruning on `date` and data skipping on `customer_id`.

## Multi-Column Sort Limitations

Standard sorting imposes a strict column priority. If we sort by `(col_a, col_b)`, the data is perfectly ordered on `col_a` but only locally ordered on `col_b` within each group of identical `col_a` values. Filters on `col_b` alone get little benefit.

This is fine when one column dominates our query patterns. But when queries filter on different columns unpredictably, we need a different approach.

## Z-Ordering

**Z-ordering** (also called multi-dimensional clustering) interleaves the bits of multiple columns to create a single sort key that preserves locality across all of them simultaneously.

Instead of a strict priority like `(col_a, col_b)`, Z-ordering balances the sort across both columns. Rows that are close together in `col_a` *and* `col_b` end up physically close in the file. This means min/max statistics are useful for filters on *any* of the Z-ordered columns, not just the first one.

### Z-Ordering in Delta Lake

Z-ordering is most commonly used through Delta Lake's `OPTIMIZE` command:

```sql
-- Z-order a Delta table on two columns
OPTIMIZE events
ZORDER BY (customer_id, product_id);
```

This rewrites the table's files so that data is clustered across both dimensions. After Z-ordering:

```sql
-- Both of these queries benefit from data skipping
SELECT * FROM events WHERE customer_id = 12345;
SELECT * FROM events WHERE product_id = 'ABC';
SELECT * FROM events WHERE customer_id = 12345 AND product_id = 'ABC';
```

### When to Use Z-Ordering vs. Standard Sort

| Scenario | Recommendation |
|---|---|
| Queries always filter on the same column | Standard sort on that column |
| Queries filter on 2-4 different columns unpredictably | Z-order on those columns |
| Queries filter on 5+ columns | Z-order on the 3-4 most common; diminishing returns beyond that |
| Column is already a partition key | Don't Z-order on it — partitioning already handles it |

Z-ordering works best with 2-4 columns. Each additional column dilutes the clustering effectiveness of the others.

### Z-Ordering is Not Free

Z-ordering requires rewriting data files, which is an expensive operation. It's typically run as a periodic maintenance job, not on every write:

```sql
-- Z-order just the recent partitions
OPTIMIZE events
WHERE date >= '2025-01-01'
ZORDER BY (customer_id, product_id);
```

## Sorting in Spark SQL

For managed tables, we can control sort order at table creation:

```sql
-- Create a table with a sort order (Delta Lake)
CREATE TABLE events (
  event_id BIGINT,
  customer_id BIGINT,
  product_id STRING,
  event_timestamp TIMESTAMP,
  date DATE
)
USING DELTA
PARTITIONED BY (date)
-- Data will be sorted within each partition on write
TBLPROPERTIES ('delta.autoOptimize.optimizeWrite' = 'true');
```

For explicit sorting during INSERT operations:

```sql
INSERT INTO events
SELECT * FROM staging
DISTRIBUTE BY date
SORT BY customer_id;
```

`DISTRIBUTE BY` controls which reducer gets which rows (like `repartition`), and `SORT BY` controls the order within each reducer's output (like `sortWithinPartitions`). Together, they give us partitioned, sorted output files.

## Verifying Data Skipping

We can check whether data skipping is effective by examining query metrics:

```python
# In Databricks, after running a query on a Delta table
spark.sql("SELECT * FROM events WHERE customer_id = 12345").explain()
# Look for "dataFilters" and "partitionFilters" in the plan

# Delta Lake also exposes metrics
spark.sql("DESCRIBE DETAIL events").show()
```

In the Spark UI, the "number of files read" metric reveals how many files were actually opened. Compare this against the total file count to see how much was skipped.

## Key Takeaways

| Concept | What It Does |
|---|---|
| Sorting within partitions | Orders rows in output files to tighten min/max statistics |
| Data skipping | Readers skip row groups or files whose statistics don't match the filter |
| Compression benefit | Sorted data compresses 30-50% better due to value locality |
| Z-ordering | Multi-dimensional clustering that benefits filters on any of the Z-ordered columns |
| `sortWithinPartitions` | Sorts within Spark tasks — preferred over `orderBy` for write optimization |
| `DISTRIBUTE BY` + `SORT BY` | SQL equivalent of `repartition` + `sortWithinPartitions` |
