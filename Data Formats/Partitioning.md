# Partitioning — Organizing Data for Performance

You've been writing Parquet files to directories. Every query against that directory reads every file, even if the query only cares about a small slice of the data. Partitioning changes that by physically organizing files into subdirectories based on column values, so Spark can skip irrelevant data before reading a single byte.

The concept is simple. The decisions around it are not. Partition well and your queries get dramatically faster. Partition poorly and you create new problems that are worse than what you started with.

---

## What Partitioning Does

When you write data with `.partitionBy("region")`, Spark doesn't put everything in one directory. It creates subdirectories named by the partition column's values:

```
sales/
  region=East/
    part-00000.parquet
  region=West/
    part-00000.parquet
  region=Midwest/
    part-00000.parquet
  region=South/
    part-00000.parquet
```

Each subdirectory contains only the rows matching that value. The `region=East/` directory has every East transaction and nothing else.

When you query this data with a filter like `WHERE region = 'East'`, Spark looks at the directory names, identifies that only `region=East/` is relevant, and reads only that directory. The other three don't get opened. This is **partition pruning** — entire sets of files eliminated based on the directory structure alone, before any data is read.

This is a different mechanism than predicate pushdown inside Parquet files. Predicate pushdown skips row groups within a file based on column statistics. Partition pruning skips entire files and directories based on how the data is physically organized. They work together: partitioning narrows down which files to open, and predicate pushdown narrows down which row groups to read within those files.

---

## Choosing a Partition Column

Not every column makes a good partition key. The right choice depends on how the data gets queried and how many distinct values the column has.

**Cardinality matters.** The number of distinct values in the partition column determines how many subdirectories get created. A `region` column with 4 values creates 4 directories. A `sale_date` column with 365 days of data creates 365 directories. An `order_id` column with 1,500 unique orders creates 1,500 directories.

**Query patterns matter.** Partition pruning only helps if queries actually filter on the partition column. If you partition by region but every query filters by date, the partitioning does nothing — Spark still has to read every region directory to find the right dates.

The ideal partition column has low-to-moderate cardinality and is frequently used in query filters. Date is the most common partition column in practice because time-based filtering is nearly universal in analytical workloads. Region, category, and similar business dimensions are also common choices.

Multi-level partitioning is possible — `.partitionBy("region", "category")` creates nested directories like `region=East/category=Electronics/`. This adds granularity but multiplies the number of directories. Four regions times five categories is 20 directories. Add daily dates and you're into the thousands quickly. Every level you add needs to justify itself against the cost of more directories and smaller files.

---

## The Small Files Problem

Partitioning can go wrong in a specific and common way: too many partitions produce too many tiny files.

Every file on disk has overhead. The file system has to track it. Spark has to list the directory, open the file, read its metadata, and schedule a task for it. When files are large, this overhead is negligible compared to the actual data. When files are tiny — a few kilobytes each — the overhead dominates. Spark spends more time managing files than reading data.

This happens when you partition by a high-cardinality column. Partitioning by `order_id` on 1,500 orders creates 1,500 directories, each with a single small file containing one row. A query against this table forces Spark to list all 1,500 directories and open all 1,500 files. The metadata overhead alone is worse than reading the entire dataset from a single unpartitioned directory.

The small files problem also accumulates over time. A pipeline that appends data daily to a date-partitioned table creates new files in each partition on every run. After months of operation, individual partition directories can contain hundreds of small files from hundreds of append operations. This is one of the problems that compaction — a feature of open table formats like Delta Lake and Iceberg — is designed to solve.

---

## Over-Partitioning vs Under-Partitioning

This is a judgment call, not a formula. But the extremes are clear.

**Over-partitioning** means too many partition values, resulting in many directories with tiny files. Query planning overhead grows, file I/O becomes inefficient, and the directory listing itself becomes slow. The small files problem is the symptom of over-partitioning.

**Under-partitioning** means too few partition values (or no partitioning at all), resulting in large files that queries can't avoid reading. A table with no partitioning forces every query to scan everything. A table partitioned only by year forces a query looking for a single day to read an entire year's worth of data.

A useful guideline: partition files should be large enough that the overhead of opening them is insignificant — generally in the range of 128MB to 1GB per file. If your partition directories contain files much smaller than that, you're probably over-partitioned. If your files are much larger than that and queries routinely scan data they don't need, you're probably under-partitioned.

In practice, you start with the most common query filter (usually date), check the resulting file sizes, and adjust. It's an empirical decision, not a theoretical one.

---

## Thought Questions

- You have 3 years of daily sales data and most queries filter by month. How would you partition this table? What changes if queries also frequently filter by region?

- A colleague partitions a table by `customer_id`. There are 50,000 customers. What problem have they created, and what would you suggest instead?

- Why doesn't Spark automatically determine the best partitioning strategy for you? What would it need to know to make that decision?