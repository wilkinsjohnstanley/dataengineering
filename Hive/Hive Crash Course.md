# Hive Crash Course

## Why We're Only Spending a Day on This

Hive was revolutionary in 2010 and is mostly legacy today. You are unlikely to write Hive queries against a running Hadoop cluster in your career. What you *will* do constantly is work with tools that inherited Hive's model — Spark SQL borrows almost all of HiveQL's syntax, Databricks and AWS Glue use Hive-compatible metastores, Azure Data Factory writes to partitioned tables that look exactly like Hive's, and lakehouse formats like Delta and Iceberg are direct descendants of the "table = metadata pointing at files" idea Hive introduced.

So we are not learning Hive to use Hive. We are learning Hive because it is the cleanest, most visible version of concepts you will see over and over in the tools you *will* use. The file system is right there. The metastore is right there. You can poke at it. Spark hides most of this behind abstractions.

This document covers only what carries forward. The other notes in this folder go deeper if you are curious or if you land on a team still running on-prem Hadoop.

## The Mental Model

A Hive table is not a thing that stores data. A Hive table is **metadata that describes files**. The files live in a distributed file system — HDFS historically, or S3 / ADLS / GCS today. The metadata lives in a separate database called the **Hive Metastore**, which tracks:

- What tables exist
- What columns and types they have
- What directory their files live in
- How those files are formatted (text, Parquet, ORC)
- How the data is partitioned

When you run a SELECT, Hive looks up the metadata, finds the files, and reads them. The SQL interface is a fiction laid on top of a pile of files.

This is the single most important idea in the entire Hive ecosystem. Once you understand it, everything else makes sense. It also explains why Spark, Trino, Presto, and Athena can all read the same "Hive table" — the table is just a file path and a schema, and any engine that understands the metastore can use it.

**Schema on read.** Because the data is just files, Hive does not validate anything when you load data. The schema is applied at query time. If the file doesn't match, you get nulls or errors when you SELECT, not when you INSERT. This is the opposite of a traditional RDBMS and it is exactly how Spark, Delta, and Parquet-based lakehouses behave.

## HiveQL: What You Already Know

If you know SQL, you know ~90% of HiveQL. All of this works as expected:

- `CREATE TABLE`, `DROP TABLE`, `ALTER TABLE`
- `CREATE DATABASE`, `USE`
- `SELECT`, `WHERE`, `GROUP BY`, `HAVING`, `ORDER BY`, `LIMIT`
- `INSERT INTO ... VALUES` and `INSERT INTO ... SELECT`
- `INNER`, `LEFT`, `RIGHT`, and `FULL OUTER` joins
- Subqueries and CTEs (`WITH ... AS`)
- Views

Spark SQL inherited essentially all of this. If you write a query in HiveQL today, you can almost always paste it into Spark SQL and it works.

## HiveQL: What's Different

A few things are Hive-specific enough to call out, because you will see them in Spark SQL code that was migrated from Hive pipelines.

### Inspecting Tables

```sql
SHOW DATABASES;
SHOW TABLES;
SHOW CREATE TABLE my_table;
DESCRIBE FORMATTED my_table;
```

`DESCRIBE FORMATTED` is the money command. It tells you the table's type (managed vs external), its storage location, its file format, its partition columns, and its creation metadata. When you are debugging a Spark or Databricks table later and wondering "what actually *is* this thing," this is the command you reach for.

### Storage Formats

In a traditional database you do not choose how rows are stored on disk. In Hive you do.

```sql
CREATE TABLE t_text    (id INT, name STRING) STORED AS TEXTFILE;
CREATE TABLE t_parquet (id INT, name STRING) STORED AS PARQUET;
CREATE TABLE t_orc     (id INT, name STRING) STORED AS ORC;
```

TEXTFILE is human-readable delimited text. Parquet and ORC are columnar binary formats with built-in compression and chunk-level min/max metadata, which lets engines skip data they don't need to read. In any modern system — Spark, Delta, ADF sinks, Snowflake external tables — you will almost always use Parquet. We cover file formats in detail in their own section; for now, know that Hive is where the `STORED AS` syntax comes from and Spark uses the same keywords.

### LOAD DATA

There is no `LOAD DATA` in standard SQL because there are no files in standard SQL. In Hive:

```sql
LOAD DATA LOCAL INPATH '/path/to/file.csv' INTO TABLE my_table;
```

This just moves a file into the table's storage directory. Nothing is parsed or validated. This is the same mental model as Spark's `spark.read.csv(...).write.saveAsTable(...)` — you're putting files in a location that metadata points at.

### INSERT Is Slow

`INSERT INTO ... VALUES` works but every insert kicks off a distributed execution plan. Inserting one row at a time is pathologically slow. In real pipelines, data arrives via bulk loads, `INSERT ... SELECT` from a staging table, or external tools writing files directly. This pattern carries forward exactly to Spark and ADF.

## Managed vs External Tables

This distinction does not exist in traditional databases and it is the single most important Hive concept for cloud data work. Spark, Databricks, and ADF all have the same distinction under different names.

**Managed (internal) tables** — Hive owns the metadata *and* the data files. Drop the table, the files get deleted. This is the default.

**External tables** — Hive owns only the metadata. The files live somewhere you control. Drop the table and the files stay put.

```sql
-- Managed (default)
CREATE TABLE managed_demo (id INT, name STRING);

-- External
CREATE EXTERNAL TABLE external_demo (id INT, name STRING)
LOCATION '/user/hive/external/external_demo';
```

### Why This Matters Beyond Hive

In cloud data platforms this exact concept shows up everywhere:

- **Databricks** distinguishes managed vs external tables in Unity Catalog with the same semantics.
- **Azure Data Factory** writes to storage paths; a downstream Spark or Synapse table pointing at that path is effectively an external table.
- **Delta Lake** tables can be managed or external in the same way.
- **Snowflake** has external tables for exactly the same use case — pointing at files in S3 or ADLS without taking ownership.

In production, external tables are far more common because data is usually landed by *some other process* (ADF, Kafka, Spark streaming, upstream systems) and multiple tools need to read the same files. Managed tables are for throwaway intermediates.

### The Rule of Thumb

If dropping the table should delete the data: managed. If dropping the table should only remove the pointer: external. Get this wrong in production and you either lose data or leak storage costs indefinitely.

## Partitioning

This is the other big idea that carries forward. Partitioning is how Hive (and Spark, and Delta, and every sensible big-data table format) avoids reading data it doesn't need.

### What It Does

A partitioned table splits its data into **separate directories based on a column value**. A sales table partitioned by year and month looks like this on disk:

```
/warehouse/sales/year=2024/month=11/
/warehouse/sales/year=2024/month=12/
/warehouse/sales/year=2025/month=01/
/warehouse/sales/year=2025/month=02/
```

Each directory holds only the data files for that partition. When you query `WHERE year = 2025 AND month = 1`, Hive reads only that one directory. This is **partition pruning** and on large tables it is the single biggest performance win available — not by a little, by orders of magnitude.

### Syntax

```sql
CREATE TABLE sales (
    transaction_id  INT,
    customer_id     INT,
    amount          DECIMAL(10,2)
)
PARTITIONED BY (sale_year INT, sale_month INT);
```

Partition columns are declared *separately* from regular columns and do not appear in the data files — they are encoded in the directory names.

Insert with explicit partition values:

```sql
INSERT INTO sales PARTITION (sale_year=2025, sale_month=1)
VALUES (1001, 42, 150.00);
```

Or let Hive figure them out from the data (dynamic partitioning):

```sql
SET hive.exec.dynamic.partition=true;
SET hive.exec.dynamic.partition.mode=nonstrict;

INSERT INTO sales PARTITION (sale_year, sale_month)
SELECT transaction_id, customer_id, amount, year(sale_date), month(sale_date)
FROM raw_sales;
```

### Choosing Partition Columns

Good partition columns have **moderate cardinality** — enough distinct values to meaningfully divide the data, but not so many that you create thousands of tiny directories with a few rows each.

- **Good:** date (year, month, day), region, department, country
- **Bad:** customer_id, transaction_id, timestamp-to-the-second

Rule of thumb: if a partition would contain less than roughly 128 MB of data, you are partitioning too finely. This creates the dreaded "small file problem" — lots of metadata overhead, slow file listing, terrible read performance. The same rule applies in Spark and Delta.

### This Is Everywhere You Look

- **Spark** writes partitioned tables with `.write.partitionBy("year", "month").saveAsTable(...)` and the on-disk layout is identical.
- **Delta Lake** uses the same directory structure underneath and adds a transaction log on top.
- **Azure Data Factory** sinks let you write partitioned output to Parquet using the same column-based directory scheme.
- **Athena / BigQuery / Snowflake external tables** all discover partitions from `col=value` directory paths.

If you understand Hive partitioning, you understand partitioning in every tool we cover for the rest of the course.

## File Formats: The One-Paragraph Version

Partitions skip entire directories. Inside each file, columnar formats (Parquet, ORC) skip entire chunks. Both formats store data by column instead of by row, compress well, and keep per-chunk min/max statistics that let engines skip chunks that can't possibly match a `WHERE` clause. In practice, your tables should almost always be Parquet. We cover file formats properly in the Data Formats section — this is just a flag that the `STORED AS PARQUET` decision in Hive is the same decision you make (often implicitly) in Spark and ADF.

## What We're Deliberately Skipping

For completeness, these Hive topics exist but will not pay off for the rest of this course:

- **MapReduce internals.** Hive originally compiled to MapReduce jobs. It doesn't anymore (Tez or Spark under the hood). The shuffle-sort-reduce mental model matters for Spark; the Java MapReduce API does not.
- **Bucketing.** Divides data into a fixed number of files by hash. It's a real optimization for specific join patterns, but in modern Spark/Delta workflows it is rarely used and there are simpler alternatives. Covered in the deeper notes if you want it.
- **Hive UDFs in Java.** You will write UDFs in Scala or Python against Spark. The Hive Java UDF API is not something you need.
- **Tez / LLAP tuning, HiveServer2 operations, cluster config.** If you inherit a Hadoop cluster, you will learn this on the job. It will not come up in this course.
- **Hive ACID tables.** Hive added transactional tables in 3.0+. In practice, the industry solved the "transactions on files" problem with Delta Lake, Iceberg, and Hudi — which you will see in the Spark section. Hive ACID is not where to invest.

## What Carries Forward

Three things are worth cementing in your head before we move on:

1. **A table is metadata pointing at files.** The metastore holds the metadata. Multiple engines can read the same files through the same metadata.
2. **Managed vs external controls who owns the files.** Drop a managed table, lose the data. Drop an external table, keep the data. This distinction exists in every cloud platform we will cover.
3. **Partitioning splits data by column value into directories so engines can skip what they don't need.** This is the single highest-leverage performance optimization in big-data SQL, and the syntax and on-disk layout are the same in Hive, Spark, Delta, and every cloud tool that writes columnar output.

Everything else about Hive is detail. When you see `STORED AS PARQUET`, `PARTITIONED BY`, `EXTERNAL`, or a `year=2025/month=01/` path in any tool for the rest of this course — that's Hive's fingerprint, and now you know what it means.
