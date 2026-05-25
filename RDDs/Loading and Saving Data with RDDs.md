# Loading and Saving Data with RDDs

The RDD API provides methods for reading from and writing to various data sources. While the DataFrame API (covered later) is generally preferred for structured data, the RDD I/O methods are still useful for unstructured text processing, legacy code, and scenarios where you need low-level control.

## Loading Data

### Text Files

The most common RDD input. Each line becomes one element in the RDD.

```python
# Single file — one element per line
rdd = sc.textFile("data/logfile.txt")

# Directory — reads all files in the directory
rdd = sc.textFile("data/logs/")

# Glob patterns
rdd = sc.textFile("data/logs/2024-*.txt")

# With a specific number of partitions
rdd = sc.textFile("data/logfile.txt", minPartitions=10)
```

### Whole Text Files

Reads each file as a single element — useful for small files where you need the entire file content together.

```python
# Returns (filename, content) pairs
rdd = sc.wholeTextFiles("data/documents/")
rdd.first()  # ('file:///data/documents/doc1.txt', 'entire file content...')
```

### JSON Files

There's no built-in JSON reader on the RDD API (that's a DataFrame feature). Instead, read as text and parse:

```python
import json

rdd = sc.textFile("data/events.jsonl")  # JSON Lines format
parsed = rdd.map(lambda line: json.loads(line))

# Access fields
event_types = parsed.map(lambda obj: obj["event_type"])
```

For structured JSON, the DataFrame API (`spark.read.json()`) is significantly easier and more efficient.

### Sequence Files

Hadoop's binary key-value format. Common in Hadoop ecosystems:

```python
rdd = sc.sequenceFile("data/output/part-00000", 
                       "org.apache.hadoop.io.Text",
                       "org.apache.hadoop.io.IntWritable")
```

### CSV (Manual Parsing)

The RDD API has no built-in CSV reader. Read as text and split:

```python
rdd = sc.textFile("data/sales.csv")

# Skip header (if present)
header = rdd.first()
data = rdd.filter(lambda line: line != header)

# Parse
parsed = data.map(lambda line: line.split(","))
```

This is fragile — it doesn't handle quoted fields, embedded commas, or multi-line values. For CSV, always prefer `spark.read.csv()` with the DataFrame API.

### From Python Collections

```python
# From a list
rdd = sc.parallelize([1, 2, 3, 4, 5])

# With specific partition count
rdd = sc.parallelize(range(1000), numPartitions=10)
```

## Saving Data

### Text Files

```python
# Saves one file per partition
rdd.saveAsTextFile("output/results")
# Creates: output/results/part-00000, part-00001, etc.

# With compression
rdd.saveAsTextFile("output/results", 
                    compressionCodecClass="org.apache.hadoop.io.compress.GzipCodec")
```

Each partition writes a separate file. To control the number of output files:

```python
# Reduce to 1 file (use carefully — no parallelism on write)
rdd.coalesce(1).saveAsTextFile("output/single_file")

# Reduce to 10 files
rdd.coalesce(10).saveAsTextFile("output/ten_files")
```

### Sequence Files

```python
# Pair RDD only
pair_rdd = sc.parallelize([("key1", 1), ("key2", 2)])
pair_rdd.saveAsSequenceFile("output/seq")
```

### As Pickled Objects

Python-specific serialization. Only readable by PySpark.

```python
rdd.saveAsPickleFile("output/pickled")
loaded = sc.pickleFile("output/pickled")
```

## RDD I/O vs. DataFrame I/O

| Feature | RDD API | DataFrame API |
|---|---|---|
| **CSV** | Manual parsing | Built-in with schema inference |
| **JSON** | Manual parsing | Built-in with schema inference |
| **Parquet** | Not directly supported | Native, optimized |
| **Schema handling** | None — you manage it | Automatic |
| **Predicate pushdown** | No | Yes |
| **Column pruning** | No | Yes |
| **Compression** | Manual codec specification | Automatic with options |

The DataFrame API handles structured and semi-structured data far better. It reads more formats, infers schemas, and enables query optimizations that the RDD API can't.

## When to Use RDD I/O

- **Unstructured text processing** — Log parsing, text analysis, custom formats where line-by-line processing is natural.
- **Legacy code** — Existing pipelines built on the RDD API.
- **Custom binary formats** — When you need to read a proprietary format with a custom parser.

For everything else — CSV, JSON, Parquet, JDBC, Delta, Iceberg — use the DataFrame reader/writer.
