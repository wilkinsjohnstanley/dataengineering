# Reading and Writing Data Sources

Spark provides a unified API for reading from and writing to a wide range of data formats and storage systems. The pattern is consistent: `spark.read` to load, `df.write` to save, with format-specific options in between.

## The Read API

Every read follows the same structure:

```scala
val df = spark.read
  .format("csv")                        // data format
  .option("header", "true")             // format-specific option
  .schema(mySchema)                     // explicit schema (recommended)
  .load("path/to/data")                 // file path or table name
```

Spark also provides shorthand methods for common formats:

```scala
spark.read.csv("data.csv")
spark.read.json("data.json")
spark.read.parquet("data.parquet")
spark.read.orc("data.orc")
spark.read.text("data.txt")
```

## CSV

CSV is ubiquitous but messy. Spark handles most quirks through options:

```scala
import org.apache.spark.sql.types._

val schema = StructType(Seq(
  StructField("id", LongType, nullable = false),
  StructField("name", StringType, nullable = true),
  StructField("amount", DoubleType, nullable = true),
  StructField("date", DateType, nullable = true)
))

val df = spark.read
  .option("header", "true")
  .option("delimiter", ",")
  .option("quote", "\"")
  .option("escape", "\\")
  .option("nullValue", "NA")
  .option("dateFormat", "yyyy-MM-dd")
  .option("mode", "DROPMALFORMED")
  .schema(schema)
  .csv("sales.csv")
```

Key options:

| Option | Default | Purpose |
|---|---|---|
| `header` | `false` | First row contains column names |
| `inferSchema` | `false` | Auto-detect types (requires extra pass — avoid in production) |
| `delimiter` | `,` | Field separator |
| `quote` | `"` | Quote character for fields containing delimiters |
| `escape` | `\` | Escape character inside quoted fields |
| `nullValue` | `""` | String representation of null |
| `mode` | `PERMISSIVE` | Error handling: `PERMISSIVE`, `DROPMALFORMED`, or `FAILFAST` |
| `multiLine` | `false` | Handle fields spanning multiple lines |

Always provide an explicit schema for production reads. `inferSchema` scans the entire file, guesses types, and sometimes gets it wrong.

## JSON

Spark reads newline-delimited JSON (one JSON object per line) by default:

```scala
val df = spark.read
  .option("multiLine", "false")        // default: one JSON object per line
  .option("mode", "FAILFAST")
  .schema(schema)
  .json("events.json")
```

For files containing a single JSON array or a multi-line JSON object, set `multiLine` to `true`. Be aware this forces the entire file to be read by a single task — it can't be split across partitions.

Spark handles nested JSON naturally, mapping nested objects to `StructType` and JSON arrays to `ArrayType`:

```scala
case class Address(city: String, state: String)
case class Customer(id: Long, name: String, addresses: Seq[Address])

import spark.implicits._
val customers = spark.read.json("customers.json").as[Customer]
```

## Parquet

**Parquet** is the default and preferred format for Spark workloads. It's columnar, compressed, and embeds the schema in the file — no need for schema inference or explicit definition.

```scala
// Reading — schema comes from the file metadata
val df = spark.read.parquet("warehouse/customers.parquet")

// Reading with predicate pushdown (Spark pushes filters into the Parquet reader)
val recent = spark.read.parquet("warehouse/orders.parquet")
  .filter($"order_date" > "2025-01-01")
```

Parquet benefits:

- **Columnar storage** — reads only the columns referenced in the query.
- **Predicate pushdown** — skips row groups that can't match the filter.
- **Built-in compression** — Snappy by default, also supports gzip, lz4, zstd.
- **Schema evolution** — adding columns to later files works seamlessly.

## ORC

**ORC** is another columnar format, originally from the Hive ecosystem. It offers similar benefits to Parquet with slightly different trade-offs (often better compression ratios, strong Hive integration):

```scala
val df = spark.read.orc("warehouse/transactions.orc")
```

In most Spark-centric environments, Parquet is the standard. ORC is common in Hive-heavy shops.

## JDBC (Databases)

Read directly from relational databases:

```scala
val df = spark.read
  .format("jdbc")
  .option("url", "jdbc:postgresql://dbhost:5432/analytics")
  .option("dbtable", "public.customers")
  .option("user", "spark_reader")
  .option("password", "secret")
  .option("driver", "org.postgresql.Driver")
  .load()
```

For large tables, configure parallel reads by partitioning on a numeric column:

```scala
val df = spark.read
  .format("jdbc")
  .option("url", "jdbc:postgresql://dbhost:5432/analytics")
  .option("dbtable", "public.orders")
  .option("user", "spark_reader")
  .option("password", "secret")
  .option("partitionColumn", "order_id")
  .option("lowerBound", "1")
  .option("upperBound", "10000000")
  .option("numPartitions", "20")
  .load()
```

Without partitioning, a single JDBC connection reads the entire table sequentially — a major bottleneck. With partitioning, Spark creates `numPartitions` parallel queries, each covering a range of the partition column.

We can also push a subquery instead of a table name:

```scala
val df = spark.read
  .format("jdbc")
  .option("dbtable", "(SELECT id, name, amount FROM orders WHERE status = 'active') AS t")
  .option("url", "jdbc:postgresql://dbhost:5432/analytics")
  .option("user", "spark_reader")
  .option("password", "secret")
  .load()
```

## The Write API

Writing follows a parallel structure to reading:

```scala
df.write
  .format("parquet")
  .mode("overwrite")
  .option("compression", "snappy")
  .save("output/customers.parquet")
```

Shorthand methods:

```scala
df.write.parquet("output/data.parquet")
df.write.csv("output/data.csv")
df.write.json("output/data.json")
```

## Save Modes

The `.mode()` method controls behavior when the output path already exists:

| Mode | Behavior |
|---|---|
| `"overwrite"` | Delete existing data, write new data |
| `"append"` | Add new files to the existing output |
| `"ignore"` | Do nothing if data already exists |
| `"error"` (default) | Throw an exception if data already exists |

```scala
df.write.mode("overwrite").parquet("output/daily_summary")
```

## Writing CSV

CSV writes have their own options:

```scala
df.write
  .option("header", "true")
  .option("delimiter", "|")
  .option("nullValue", "NULL")
  .option("dateFormat", "yyyy-MM-dd")
  .option("quoteAll", "true")
  .mode("overwrite")
  .csv("output/export.csv")
```

## Writing to JDBC

```scala
df.write
  .format("jdbc")
  .option("url", "jdbc:postgresql://dbhost:5432/analytics")
  .option("dbtable", "public.daily_summary")
  .option("user", "spark_writer")
  .option("password", "secret")
  .mode("append")
  .save()
```

For large writes, `batchsize` (default 1000) controls how many rows are inserted per JDBC batch.

## Partition Strategies

### Writing with Partitions

**Partitioning** organizes output files into directories based on column values. This is essential for large datasets — it enables partition pruning, where Spark reads only the directories that match a query filter.

```scala
df.write
  .partitionBy("year", "month")
  .mode("overwrite")
  .parquet("output/events")
```

This creates a directory structure like:

```
output/events/
  year=2025/
    month=01/
      part-00000.parquet
      part-00001.parquet
    month=02/
      ...
  year=2026/
    month=01/
      ...
```

When we later read this data and filter by `year` or `month`, Spark skips irrelevant directories entirely.

### Controlling Output File Count

Spark writes one file per partition of the DataFrame (not to be confused with data partitioning above — this is the internal parallelism partitioning). To control the number of output files:

```scala
// Write exactly 10 files
df.repartition(10)
  .write.parquet("output/data")

// Write 1 file per partition value
df.repartition($"date")
  .write.partitionBy("date")
  .parquet("output/data")

// Use coalesce for fewer files without a full shuffle
df.coalesce(5)
  .write.parquet("output/data")
```

### Bucketing

**Bucketing** pre-sorts and groups data by a column into a fixed number of files. It's useful when we repeatedly join or aggregate on the same column — Spark can skip the shuffle on subsequent operations:

```scala
df.write
  .bucketBy(32, "customer_id")
  .sortBy("customer_id")
  .saveAsTable("bucketed_orders")
```

Bucketing only works with `saveAsTable`, not `save`. The bucket metadata is stored in the Hive metastore.

## Schema Merging with Parquet

When Parquet files in the same directory have different schemas (e.g., a column was added over time), Spark can merge them:

```scala
val df = spark.read
  .option("mergeSchema", "true")
  .parquet("output/events")
```

Missing columns in older files are filled with nulls. This is disabled by default because it requires reading all file footers, which adds overhead.
