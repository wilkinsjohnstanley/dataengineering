# Partitions and Buckets

## The Problem

Hive tables can contain massive amounts of data. When you run a query with a WHERE clause, Hive has to read the data to apply the filter. Without any organizational structure, that means scanning every file in the table — even if you only care about one day's worth of data out of five years.

Partitions and buckets are two ways to physically organize data on disk so that Hive can skip irrelevant data at query time.

## Partitions

### What Partitioning Does

A partitioned table splits its data into separate directories based on the value of one or more columns. Each unique combination of partition column values gets its own subdirectory.

For example, a sales table partitioned by `year` and `month` would have a directory structure like:

```
/warehouse/sales/year=2024/month=01/
/warehouse/sales/year=2024/month=02/
/warehouse/sales/year=2024/month=03/
...
/warehouse/sales/year=2025/month=01/
```

Each directory contains only the data files for that partition. When you query `WHERE year = 2025 AND month = 1`, Hive reads only the `/year=2025/month=01/` directory and skips everything else. This is called **partition pruning**, and on large tables it's the single biggest performance optimization available.

### Creating a Partitioned Table

```sql
CREATE TABLE sales (
    transaction_id  INT,
    customer_id     INT,
    amount          DECIMAL(10,2)
)
PARTITIONED BY (sale_year INT, sale_month INT);
```

The partition columns are declared separately from the regular columns. They don't appear in the data files — they're encoded in the directory structure instead.

### Loading Data into Partitions

You specify the partition when inserting:

```sql
INSERT INTO sales PARTITION (sale_year=2025, sale_month=1)
VALUES (1001, 42, 150.00), (1002, 17, 89.50);

INSERT INTO sales PARTITION (sale_year=2025, sale_month=2)
VALUES (1003, 42, 210.00);
```

Or use dynamic partitioning, where Hive determines partition values from the data itself:

```sql
SET hive.exec.dynamic.partition=true;
SET hive.exec.dynamic.partition.mode=nonstrict;

INSERT INTO sales PARTITION (sale_year, sale_month)
SELECT transaction_id, customer_id, amount, year(sale_date), month(sale_date)
FROM raw_sales;
```

With dynamic partitioning, the partition columns must be the last columns in the SELECT.

### Inspecting Partitions

```sql
SHOW PARTITIONS sales;
```

This lists all partitions that exist. You can also see the directory structure directly on the filesystem to confirm what Hive created.

### Choosing Partition Columns

Good partition columns have **moderate cardinality** — enough distinct values to meaningfully divide the data, but not so many that you create thousands of tiny directories. Date-based columns (year, month, day) and categorical columns (region, department, country) are common choices.

Bad partition columns are things like customer_id or transaction_id — too many distinct values, resulting in one directory per row. This is called **over-partitioning** and it creates a metadata and small-file problem that makes things worse, not better.

A useful guideline: if a partition would contain less than roughly 128MB of data, you're probably partitioning too finely.

## Buckets

### What Bucketing Does

Bucketing divides data within a table (or within a partition) into a fixed number of files based on the hash of a column. Unlike partitions, which create directories based on column values, buckets create a set number of files regardless of the data's content.

A table with 8 buckets on `customer_id` will always produce 8 files. Each row gets assigned to a bucket by computing `hash(customer_id) % 8`.

### Creating a Bucketed Table

```sql
CREATE TABLE sales_bucketed (
    transaction_id  INT,
    customer_id     INT,
    amount          DECIMAL(10,2)
)
CLUSTERED BY (customer_id) INTO 8 BUCKETS;
```

You can combine partitioning and bucketing:

```sql
CREATE TABLE sales_partitioned_bucketed (
    transaction_id  INT,
    customer_id     INT,
    amount          DECIMAL(10,2)
)
PARTITIONED BY (sale_year INT, sale_month INT)
CLUSTERED BY (customer_id) INTO 8 BUCKETS;
```

This creates 8 bucket files within each partition directory.

### Why Bucketing Matters

Bucketing provides two main benefits:

**Efficient sampling.** You can query a single bucket instead of the whole table to get a representative sample. Useful for testing queries or exploratory analysis on large datasets.

```sql
SELECT * FROM sales_bucketed TABLESAMPLE (BUCKET 1 OUT OF 8 ON customer_id);
```

**Optimized joins.** When two tables are bucketed on the same column with the same number of buckets, Hive can perform a **bucket map join** — matching bucket files directly rather than shuffling all the data. This is a significant optimization for large-to-large joins on a shared key.

### Choosing Bucket Columns and Count

Bucket on columns you frequently join on or filter by. The bucket count should be chosen so that each bucket file is a reasonable size — not too many tiny files, not too few huge ones. Powers of 2 are conventional (8, 16, 32, 64) but not required.

## Partitions vs Buckets

Partitions and buckets solve related but different problems:

**Partitions** divide data by value into directories. They're best for columns used in WHERE clauses that have moderate cardinality. The number of partitions is determined by the data — you get one per unique value.

**Buckets** divide data by hash into a fixed number of files. They're best for columns used in joins or sampling, and they work well for high-cardinality columns that would be poor partition choices.

In practice, partitioning is far more common and has a bigger performance impact. Bucketing is an additional optimization you apply when the use case calls for it. Many production tables are partitioned but not bucketed.

## The Role of Columnar File Formats

Partitions and buckets organize data at the directory and file level. There's a third layer of optimization that happens *within* individual files, provided you're using a columnar format like ORC or Parquet rather than plain TEXTFILE.

Both ORC and Parquet store data by column rather than by row, which means a query that only needs three columns out of twenty reads only those three. But the relevant feature here is that both formats divide files into chunks (ORC calls them stripes, Parquet calls them row groups) and store metadata about each chunk — specifically the min and max values for each column. When Hive reads the file, it checks this metadata first and skips any chunk that can't possibly contain matching rows. A query like `WHERE amount > 500` will skip every chunk whose max amount is below 500, without reading the actual data.

For exact-match lookups on high-cardinality columns, both formats also support bloom filters — a compact structure that can definitively say "this value is not in this chunk," avoiding unnecessary reads that min/max alone can't eliminate.

So the full picture of how Hive avoids reading unnecessary data: partitions skip directories, columnar format metadata skips chunks within files, and the actual row-level filtering only happens on data that survived both of those layers. This combination is why Hive's old index feature was removed in version 3.0 — it was redundant.

## How This Connects to Spark

Spark uses the same concepts. Spark DataFrames can be written as partitioned Hive tables, and Spark SQL understands partition pruning. Bucketing in Spark works similarly — pre-shuffled data stored in bucket files that can be joined without a full shuffle. Understanding these concepts in Hive translates directly.