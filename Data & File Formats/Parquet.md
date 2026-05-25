# Parquet

**Apache Parquet** is a columnar binary file format designed for efficient analytical processing. It's the default storage format for most modern data pipelines and the underlying file format for both Delta Lake and Apache Iceberg tables.

## Why Columnar Matters

Traditional row-oriented formats (CSV, JSON) store data one row at a time:

```
Row 1: id=1, name="Acme", revenue=50000, city="Chicago"
Row 2: id=2, name="Globex", revenue=75000, city="Austin"
Row 3: id=3, name="Initech", revenue=30000, city="Chicago"
```

Columnar formats store data one column at a time:

```
id:      [1, 2, 3]
name:    ["Acme", "Globex", "Initech"]
revenue: [50000, 75000, 30000]
city:    ["Chicago", "Austin", "Chicago"]
```

This layout has major advantages for analytical workloads, where queries typically read a few columns across many rows (e.g., `SELECT city, SUM(revenue) FROM companies GROUP BY city`).

## Key Features

### Column Pruning

If a query only needs `city` and `revenue`, Parquet reads only those two columns from disk. The `id` and `name` columns are never touched. With row-oriented formats, every column in every row must be read, even if the query doesn't use them.

For wide tables (50+ columns), this can reduce I/O by 90% or more.

### Predicate Pushdown

Parquet files store **column statistics** — minimum and maximum values for each column in each row group. When a query includes a filter like `WHERE revenue > 60000`, the query engine checks these statistics before reading the data. If a row group's max revenue is 50000, that entire group is skipped.

This is called **predicate pushdown** — the filter is "pushed down" into the file reader, avoiding unnecessary I/O.

### Compression

Columnar storage compresses dramatically better than row storage because values of the same type are stored together. A column of city names has high repetition — encoding "Chicago" once and referencing it is far more efficient than repeating it in every row.

Parquet supports multiple compression codecs:

| Codec | Compression Ratio | Speed | Typical Use |
|---|---|---|---|
| **Snappy** | Good | Fast | Default in most Spark deployments |
| **GZIP** | Better | Slower | When storage cost matters more than speed |
| **ZSTD** | Best | Moderate | Increasingly popular as a balanced choice |
| **LZ4** | Lower | Fastest | When decompression speed is critical |

In practice, Parquet files with Snappy compression are typically **75–90% smaller** than equivalent CSV files.

### Encoding

Beyond compression, Parquet uses **encoding schemes** at the column level to represent data efficiently:

- **Dictionary encoding** — For columns with low cardinality (e.g., status codes, country names), Parquet builds a dictionary and stores integer references instead of repeated strings.
- **Run-length encoding (RLE)** — For sorted or repetitive data, stores the value once with a count.
- **Delta encoding** — For sequential numeric data (timestamps, IDs), stores the difference between consecutive values.

Parquet selects encodings automatically based on the data.

## File Structure

A Parquet file is organized into **row groups**, each containing data for all columns. Within a row group, each column is stored in a **column chunk**, which is further divided into **pages**.

```
Parquet File
├── Row Group 1
│   ├── Column Chunk: id
│   ├── Column Chunk: name
│   ├── Column Chunk: revenue
│   └── Column Chunk: city
├── Row Group 2
│   ├── Column Chunk: id
│   ├── ...
├── Footer
│   ├── Schema
│   ├── Row group metadata
│   └── Column statistics (min, max, null count)
```

The **footer** is critical — it contains the schema and all statistics. Query engines read the footer first, use the statistics to decide which row groups to read, and then fetch only the relevant column chunks.

## Schema Embedded in the File

Unlike CSV, a Parquet file carries its schema with it. Column names, data types, and nullability are stored in the file metadata. There's no ambiguity about whether a column is a string or an integer — the file tells you.

```python
df = spark.read.parquet("data/companies.parquet")
df.printSchema()
```

```
root
 |-- id: integer (nullable = true)
 |-- name: string (nullable = true)
 |-- revenue: long (nullable = true)
 |-- city: string (nullable = true)
```

## Writing Parquet in Spark

```python
# Write a DataFrame as Parquet
df.write.parquet("output/companies")

# With compression
df.write.option("compression", "snappy").parquet("output/companies")

# Partitioned by a column
df.write.partitionBy("city").parquet("output/companies")
```

## Reading Parquet in Spark

```python
df = spark.read.parquet("output/companies")

# Spark automatically uses column pruning and predicate pushdown
df.select("city", "revenue").filter(df.revenue > 60000).show()
```

When we execute that filtered query, Spark:
1. Reads only the `city` and `revenue` columns (column pruning)
2. Checks row group statistics to skip groups where `revenue` can't exceed 60000 (predicate pushdown)
3. Decompresses and decodes only the data it actually needs

## Parquet vs. CSV — Quick Comparison

| Feature | CSV | Parquet |
|---|---|---|
| Format | Text, row-oriented | Binary, columnar |
| Schema | None (inferred) | Embedded in file |
| Compression | Poor (repetitive text) | Excellent (columnar + codecs) |
| Column pruning | Not possible | Built in |
| Predicate pushdown | Not possible | Built in |
| Human-readable | Yes | No |
| Write speed | Fast | Moderate |
| Read speed (analytics) | Slow | Fast |
| Typical file size | Baseline | 75–90% smaller |

## When to Use Parquet

Parquet is the right choice for virtually all analytical storage. It's the standard format in data lakes and lakehouses, and it's the underlying format for Delta Lake and Iceberg tables.

The main exception is human-readability — you can't open a Parquet file in a text editor. For configuration, API responses, and debugging, text formats like JSON still have their place. But for anything that involves storing and querying data at scale, Parquet is the default.
