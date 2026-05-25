# Introduction to Spark

**Apache Spark** is a unified analytics engine for large-scale data processing. It provides a single framework for batch processing, stream processing, SQL queries, machine learning, and graph computation — all using the same core engine and API.

## What Problem Does Spark Solve?

Before Spark, processing large datasets meant using Hadoop MapReduce. MapReduce works, but it's slow and painful to develop with. Every operation writes intermediate results to disk, jobs require verbose Java code, and chaining multiple operations together means running multiple sequential MapReduce jobs.

Spark solves these problems:

- **In-memory processing** — Intermediate results stay in memory between operations instead of being written to disk. This alone makes Spark 10–100x faster than MapReduce for many workloads.
- **Unified API** — One framework handles batch, streaming, SQL, ML, and graph processing. No need to stitch together separate tools.
- **Developer-friendly** — Write in Python, Scala, Java, or R. A transformation that takes 50 lines of MapReduce Java can be expressed in 5 lines of PySpark.
- **Lazy evaluation** — Spark builds up a plan (a DAG) of all the transformations you've requested and optimizes the entire plan before executing anything. This means it can combine operations, skip unnecessary work, and choose efficient execution strategies.

## Core Concepts

### The DAG (Directed Acyclic Graph)

When you write Spark code, you're not executing operations immediately. Instead, Spark records each transformation as a node in a **DAG** — a directed acyclic graph that represents the full computation plan. Spark only executes the DAG when you trigger an **action** (like `count()`, `show()`, or `write()`).

This is powerful because it means Spark can optimize the entire chain of operations before running anything. It can reorder steps, combine filters, and eliminate unnecessary shuffles.

### Distributed Processing

Spark splits data into **partitions** and processes those partitions in parallel across multiple cores (locally) or multiple machines (on a cluster). You write code as if you're working with a single dataset; Spark handles the distribution automatically.

### Fault Tolerance

If a node fails during processing, Spark doesn't need to restart the entire job. Because the DAG records the lineage of every partition (how it was derived from the source data), Spark can recompute just the lost partitions from the original data.

## A Quick Example

```python
from pyspark.sql import SparkSession

spark = SparkSession.builder.appName("example").getOrCreate()

# Read a CSV file into a DataFrame
df = spark.read.csv("sales_data.csv", header=True, inferSchema=True)

# Filter and aggregate — these are transformations (lazy, not executed yet)
result = (
    df.filter(df.region == "West")
      .groupBy("product")
      .sum("revenue")
)

# This is an action — triggers execution of the entire DAG
result.show()
```

Nothing happens until `.show()` is called. At that point, Spark optimizes the full plan (read → filter → group → sum) and executes it.

## Where Spark Runs

Spark can run:

- **Locally** — On a single machine, using multiple cores. This is how we'll start — it's ideal for development, testing, and small datasets.
- **On a cluster** — Distributed across many machines using a cluster manager (YARN, Kubernetes, or Spark's standalone cluster manager). This is how Spark runs in production.

The same code works in both modes. The difference is scale, not syntax.

## What Spark Is Not

- **Spark is not a database.** It doesn't store data persistently. It reads from storage systems (HDFS, S3, local files, databases) and writes results back to them.
- **Spark is not real-time in the traditional sense.** Spark Streaming uses micro-batches (very small batches processed frequently), not true event-at-a-time processing like Apache Flink.
- **Spark is not a replacement for all tools.** For simple SQL queries on small data, a relational database is simpler. Spark shines when data is too large for a single machine or when you need to combine batch, streaming, and ML in one pipeline.
