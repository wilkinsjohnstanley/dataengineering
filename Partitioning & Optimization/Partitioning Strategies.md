# Partitioning Strategies

## Choosing Partition Keys

The partition key we choose determines whether queries benefit from pruning or suffer from file-management overhead. The decision comes down to one question: **what columns do our queries filter on most often?**

If 90% of queries filter on `event_date`, partitioning by `event_date` gives us pruning on nearly every read. If we partition by `region` instead, those date-filtered queries still scan every partition.

A good mental model: partitioning is a physical index baked into the directory layout. We get exactly one "index" (the partition columns), so we need to choose the columns that matter most.

## Cardinality and File Counts

**Cardinality** — the number of distinct values in a column — directly controls how many directories Spark creates.

| Partition Column | Approximate Cardinality | Directories Created (1 year of data) |
|---|---|---|
| `year` | ~1 | 1 |
| `month` | ~12 | 12 |
| `date` | ~365 | 365 |
| `hour` | ~8,760 | 8,760 |
| `user_id` | ~1,000,000 | 1,000,000 |

Multi-column partitioning multiplies this out. Partitioning by `(date, hour)` produces `365 * 24 = 8,760` directories per year. Partitioning by `(date, region)` with 50 regions produces `365 * 50 = 18,250` directories.

Each directory contains at least one file, and often several. The total file count grows fast.

## The Over-Partitioning Problem

When partition cardinality is too high, we end up with thousands or millions of tiny files. This is the **small files problem**, and it hurts in several ways:

- **Slow reads**: Each file requires its own metadata lookup, file open, and possibly a network round-trip. Opening 100,000 tiny files is far slower than reading 100 well-sized files.
- **Driver overhead**: Spark's driver must track every partition and file in memory during planning. Millions of partitions can cause the driver to run out of memory or spend minutes just building the execution plan.
- **Poor compression**: Compression algorithms work better with larger blocks of data. Tiny files compress poorly, wasting storage.
- **Object store throttling**: Cloud storage systems (S3, ADLS, GCS) throttle based on request count. Many small files means many requests.

A practical rule of thumb: aim for **partition files in the 128 MB to 1 GB range**. If files are consistently under 10 MB, the table is over-partitioned.

## Example: Spotting Over-Partitioning

```python
from pyspark.sql.functions import input_file_name, length

# Check file sizes in a partitioned table
df = spark.read.parquet("/data/events")
file_stats = (
    df.withColumn("file", input_file_name())
    .groupBy("file")
    .count()
)
file_stats.describe("count").show()
```

If the average row count per file is very small relative to the total dataset, we likely have too many partitions.

We can also check the partition count directly:

```python
# Count distinct partition values
spark.read.parquet("/data/events") \
    .select("year", "month", "day") \
    .distinct() \
    .count()
```

## Strategies for Common Scenarios

### Time-Series Data (Most Common)

Partition by date at the appropriate granularity:

```python
# Daily partitioning — good default for most workloads
df.write.partitionBy("date").parquet("/data/events")

# Monthly partitioning — when daily produces files under ~50 MB
df.write.partitionBy("year", "month").parquet("/data/events")
```

Choose the granularity that keeps individual files in the 128 MB - 1 GB sweet spot. If a single day's data is only 5 MB, partition by month instead.

### Multi-Tenant or Regional Data

When queries almost always filter on both tenant/region and date:

```python
# Partition by region first, then date
df.write.partitionBy("region", "date").parquet("/data/events")
```

Put the lower-cardinality column first. This keeps the directory tree shallower.

### High-Cardinality Columns

Columns like `user_id`, `transaction_id`, or `session_id` should almost never be partition keys. If we need fast lookups by a high-cardinality column, consider:

- **Bucketing** (covered in a separate document)
- **Z-ordering** (covered in the Sorting document)
- **Bloom filter indexes** (available in Delta Lake)

## Rebalancing Partition File Sizes

Even with a good partition key, data skew can produce uneven file sizes. Some partitions hold far more data than others. We can control output file sizes with `repartition` or `coalesce` before writing:

```python
# Control the number of output files per partition
df.repartition("date") \
  .write \
  .partitionBy("date") \
  .parquet("/data/events")

# Or set a target file size (Delta Lake)
spark.conf.set("spark.databricks.delta.optimizeWrite.enabled", "true")
spark.conf.set("spark.databricks.delta.targetFileSize", "134217728")  # 128 MB
```

Using `repartition` on the partition column before writing ensures Spark groups all rows for a given partition value into the same tasks, reducing the number of output files.

## Compaction for Existing Tables

If a table already has too many small files, we can compact it after the fact:

```python
# Read and rewrite with fewer, larger files
spark.read.parquet("/data/events") \
    .repartition(100) \
    .write \
    .mode("overwrite") \
    .partitionBy("date") \
    .parquet("/data/events_compacted")
```

Delta Lake provides a built-in `OPTIMIZE` command that handles this without a full rewrite:

```sql
OPTIMIZE events;
```

## Decision Framework

```
Is the column in most WHERE clauses?
  No  --> Don't partition on it
  Yes --> How many distinct values?
            < ~1,000   --> Good candidate
            1,000-10,000 --> Possibly fine if data volume is large
            > 10,000   --> Too many — use bucketing or Z-ordering instead
          Are partition files > 100 MB each?
            Yes --> Good partition choice
            No  --> Reduce granularity (e.g., day -> month)
```

## Key Takeaways

| Principle | Guideline |
|---|---|
| Match query patterns | Partition on columns that appear in `WHERE` clauses |
| Control cardinality | Keep distinct partition values in the hundreds, not millions |
| Target file sizes | Aim for 128 MB - 1 GB per file |
| Avoid high-cardinality keys | `user_id`, `transaction_id`, etc. cause small-file problems |
| Lower cardinality first | In multi-column partitions, put the lower-cardinality column first |
| Compact when needed | Use `repartition` at write time or `OPTIMIZE` after the fact |
