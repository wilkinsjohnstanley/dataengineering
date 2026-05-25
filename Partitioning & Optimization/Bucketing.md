# Bucketing

## What Bucketing Does

**Bucketing** distributes rows into a fixed number of files based on the hash of one or more columns. Unlike partitioning, which creates directories by column value, bucketing creates a predetermined number of files and assigns each row to a file using a hash function:

```
hash(column_value) % num_buckets = bucket_id
```

All rows with the same bucket column value always land in the same file. This is a physical guarantee: if we bucket a table on `customer_id` into 200 buckets, then every row with `customer_id = 12345` is always in bucket `hash(12345) % 200`.

## Bucketing vs. Partitioning

These two strategies solve different problems:

| Aspect | Partitioning | Bucketing |
|---|---|---|
| Physical layout | One directory per distinct value | Fixed number of files |
| Column cardinality | Low-to-moderate (hundreds) | Any cardinality (millions is fine) |
| Read benefit | Skips directories (partition pruning) | Avoids shuffle on joins and aggregations |
| File count | Grows with distinct values | Fixed at creation time |
| Small-file risk | Yes, if cardinality is high | No — file count is controlled |

Partitioning is about *skipping data we don't need*. Bucketing is about *pre-organizing data so joins and aggregations don't require a shuffle*.

## Creating a Bucketed Table

Bucketing in Spark requires writing to a **managed table** (or saveAsTable). We can't bucket data written directly to a file path.

```python
# Create a bucketed table
df.write \
  .bucketBy(200, "customer_id") \
  .sortBy("customer_id") \
  .saveAsTable("events_bucketed")
```

This creates a table with exactly 200 files, each containing rows whose `customer_id` hashes to that bucket. The `sortBy` is optional but recommended — it sorts rows within each bucket, improving join performance and compression.

In SQL:

```sql
CREATE TABLE events_bucketed
USING PARQUET
CLUSTERED BY (customer_id) SORTED BY (customer_id) INTO 200 BUCKETS
AS SELECT * FROM events;
```

## How Bucketing Eliminates Shuffles

The most expensive operation in a distributed join is the **shuffle**: redistributing data across the cluster so that matching keys end up on the same executor. A sort-merge join between two large tables requires shuffling *both* sides.

When both tables are bucketed on the join key with the same number of buckets, Spark can perform a **bucket join**: it reads corresponding buckets from each table and joins them locally without any shuffle.

```python
# Both tables bucketed on customer_id into 200 buckets
orders = spark.table("orders_bucketed")       # 200 buckets on customer_id
customers = spark.table("customers_bucketed")  # 200 buckets on customer_id

# This join requires NO shuffle
result = orders.join(customers, "customer_id")
result.explain()
# The plan should show "SortMergeJoin" without an "Exchange" (shuffle) node
```

For this to work:

1. **Both tables** must be bucketed on the join column
2. **Bucket counts must be compatible** — ideally identical, though Spark can handle cases where one is a multiple of the other
3. The tables must be **read as managed tables** (`spark.table()`), not from raw file paths
4. **Bucket pruning must be enabled**: `spark.sql.sources.bucketing.enabled` must be `true` (it is by default)

## Verifying Shuffle Elimination

Check the query plan to confirm the shuffle is gone:

```python
result.explain(True)
```

Look for `Exchange` nodes in the physical plan. An `Exchange` means a shuffle is happening. A bucket join eliminates the `Exchange` on both sides of the join.

Without bucketing:
```
+- Exchange hashpartitioning(customer_id, 200)
   +- FileScan parquet [orders]
+- Exchange hashpartitioning(customer_id, 200)
   +- FileScan parquet [customers]
```

With bucketing:
```
+- FileScan parquet [orders_bucketed]
+- FileScan parquet [customers_bucketed]
```

No `Exchange` — Spark reads each pair of corresponding buckets and joins them directly.

## When Bucketing Helps

Bucketing pays off in specific scenarios:

**Repeated joins on the same key.** If we join `orders` to `customers` on `customer_id` in many different queries or pipeline stages, the one-time cost of bucketing is amortized over all future joins.

**Large-to-large joins.** Shuffling two tables with billions of rows is extremely expensive. Bucketing both tables eliminates this cost entirely.

**Aggregations on the bucket column.** A `GROUP BY customer_id` on a table bucketed by `customer_id` can also skip the shuffle, since all rows for a given key are already co-located.

```python
# No shuffle needed for this aggregation
spark.table("events_bucketed") \
    .groupBy("customer_id") \
    .agg({"amount": "sum"}) \
    .show()
```

## When Bucketing Does Not Help

- **Ad-hoc queries on non-bucketed columns**: Bucketing only helps for operations on the bucket column. A join on `product_id` gets no benefit from a table bucketed on `customer_id`.
- **Small tables**: If one side of the join is small enough for a broadcast join, bucketing is unnecessary. Spark will broadcast the small table automatically.
- **One-time queries**: The cost of writing a bucketed table exceeds the cost of a single shuffle. Bucketing only pays off when the table is read repeatedly.
- **File-path reads**: Bucketing metadata is stored in the Hive metastore. Reading bucketed files directly from a path (`spark.read.parquet(...)`) loses the bucketing information.

## Choosing the Number of Buckets

The bucket count is fixed at table creation and determines both file count and join compatibility. Consider:

- **File size**: Total data size / number of buckets = approximate file size. Target 128 MB - 1 GB per file, same as partitioning.
- **Join compatibility**: Both sides of a join need compatible bucket counts. Standardize on a bucket count across related tables (e.g., all fact and dimension tables bucketed into 200 buckets on `customer_id`).
- **Parallelism**: The number of buckets becomes the number of tasks for reading the table. Too few buckets limits parallelism; too many creates small files.

```python
# Rough calculation
total_size_gb = 500  # 500 GB table
target_file_size_gb = 0.25  # 250 MB files
num_buckets = int(total_size_gb / target_file_size_gb)  # 2000 buckets
```

## Combining Bucketing and Partitioning

We can use both strategies together. Partition on a low-cardinality column for pruning, and bucket within each partition for shuffle-free joins:

```python
df.write \
  .partitionBy("date") \
  .bucketBy(200, "customer_id") \
  .sortBy("customer_id") \
  .saveAsTable("events_partitioned_and_bucketed")
```

This gives us the best of both: partition pruning on `date` and shuffle-free joins on `customer_id`. Each partition contains exactly 200 bucket files.

Be mindful of total file count: 365 days * 200 buckets = 73,000 files per year. Make sure each file is still a reasonable size.

## Bucketing in Delta Lake

Delta Lake does not support traditional Hive-style bucketing. Instead, Delta uses **liquid clustering** (in newer versions) or **Z-ordering** to achieve similar data co-location benefits:

```sql
-- Delta Lake alternative: Z-ordering
OPTIMIZE events ZORDER BY (customer_id);

-- Delta Lake liquid clustering (Databricks)
CREATE TABLE events CLUSTER BY (customer_id) USING DELTA;
```

These approaches don't provide the same shuffle-elimination guarantee as bucketing, but they significantly improve data skipping and can reduce shuffle sizes.

## Key Takeaways

| Concept | What It Means |
|---|---|
| Bucketing | Hash-based distribution of rows into a fixed number of files |
| Shuffle elimination | Bucketed tables joined on the bucket key skip the exchange/shuffle step |
| Bucket count | Fixed at creation; determines file count and join compatibility |
| Both sides must match | Bucket joins require both tables bucketed on the join key with compatible counts |
| Managed tables only | Bucketing metadata lives in the metastore; file-path reads lose it |
| Combine with partitioning | Partition for pruning, bucket for join optimization |
