# Partitioning

## What Partitioning Does

**Partitioning** splits data into separate directories based on the values of one or more columns. Instead of storing an entire table in a single location, we organize files into a directory tree where each subdirectory corresponds to a distinct column value.

A partitioned table on disk looks like this:

```
/data/events/
  year=2024/
    month=01/
      part-00000.parquet
      part-00001.parquet
    month=02/
      part-00000.parquet
  year=2025/
    month=01/
      part-00000.parquet
```

Each leaf directory contains only the rows matching that combination of partition values. The partition columns (`year`, `month`) are encoded in the directory path rather than stored inside the data files themselves.

## Hive-Style Partitioning

This `column=value` directory naming convention is called **Hive-style partitioning**. Spark, Hive, Presto, and most lakehouse engines all understand it natively.

When we write partitioned data, Spark creates these directories automatically:

```python
df.write \
  .partitionBy("year", "month") \
  .mode("overwrite") \
  .parquet("/data/events")
```

When we read the data back, Spark reconstructs the partition columns from the directory names:

```python
df = spark.read.parquet("/data/events")
df.printSchema()
# root
#  |-- event_id: long
#  |-- event_type: string
#  |-- year: integer
#  |-- month: integer
```

We never explicitly define the partition structure on read — Spark discovers it by scanning the directory tree. This is called **partition discovery**.

## Partition Pruning

The real payoff of partitioning is **partition pruning**: when a query filters on a partition column, Spark skips entire directories that cannot contain matching rows. It never reads those files at all.

```python
# Only reads files under year=2025/month=01/
df.filter("year = 2025 AND month = 1").show()
```

Without partitioning, Spark would have to open and scan every file in the table. With partitioning on the right columns, we can eliminate the vast majority of I/O before any data is read.

We can confirm pruning is happening by examining the physical plan:

```python
df.filter("year = 2025 AND month = 1").explain()
# Look for "PartitionFilters: [isnotnull(year), (year = 2025), (month = 1)]"
```

If `PartitionFilters` appears in the plan, Spark is pruning. If the filter columns show up only under `PushedFilters` instead, the engine is reading all partitions and filtering after the fact.

## Partition Pruning in SQL

The same mechanics apply when working with Spark SQL and managed tables:

```sql
-- Create a partitioned managed table
CREATE TABLE events (
  event_id BIGINT,
  event_type STRING
)
PARTITIONED BY (year INT, month INT)
STORED AS PARQUET;

-- Insert with static partition values
INSERT INTO events PARTITION (year=2025, month=3)
SELECT event_id, event_type FROM staging;

-- This query prunes to only year=2025
SELECT * FROM events WHERE year = 2025;
```

## Dynamic vs. Static Partition Inserts

When writing into a partitioned table, Spark supports two modes:

**Static partitioning** — we specify the exact partition values at write time:

```sql
INSERT INTO events PARTITION (year=2025, month=3)
SELECT event_id, event_type FROM staging;
```

**Dynamic partitioning** — Spark determines partition values from the data:

```sql
-- Spark derives year and month from the SELECT columns
INSERT INTO events PARTITION (year, month)
SELECT event_id, event_type, year, month FROM staging;
```

Dynamic partitioning is more flexible but can produce a very large number of output files if the data has high cardinality in the partition columns. We control this behavior with:

```python
spark.conf.set("spark.sql.sources.partitionOverwriteMode", "dynamic")
```

When set to `dynamic`, an overwrite only replaces the partitions that appear in the new data, leaving other partitions untouched. The default `static` mode replaces the entire table.

## What Qualifies as a Good Partition Column

Not every column makes a good partition key. The ideal partition column:

- Appears frequently in `WHERE` clauses
- Has **low-to-moderate cardinality** (tens to low thousands of distinct values)
- Produces partitions of roughly equal size
- Aligns with how data arrives (e.g., date-based ingestion)

Date columns (`year`, `month`, `day`) are the most common partition keys because they naturally satisfy all four criteria.

## Key Takeaways

| Concept | What It Means |
|---|---|
| Partitioning | Splitting data into directories by column value |
| Hive-style layout | `column=value/` directory naming convention |
| Partition discovery | Spark infers partition columns from directory structure on read |
| Partition pruning | Skipping entire directories when filters match partition columns |
| Dynamic partitioning | Partition values derived from the data at write time |
