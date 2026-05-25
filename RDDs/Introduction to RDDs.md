# Introduction to RDDs

The **Resilient Distributed Dataset (RDD)** is Spark's original data abstraction — the foundation everything else is built on. An RDD is an immutable, distributed collection of objects that can be processed in parallel across a cluster.

## Core Properties

Every RDD has five properties:

1. **A list of partitions** — The data is split into chunks that can be processed independently on different nodes.
2. **A function to compute each partition** — The logic for deriving this RDD from its parent (e.g., a map or filter function).
3. **A list of dependencies on other RDDs** — The lineage graph that tracks how this RDD was derived. This is what enables fault tolerance.
4. **A partitioner** (optional) — For key-value RDDs, defines how data is distributed across partitions (e.g., hash partitioning).
5. **Preferred locations** (optional) — Hints about where each partition should be computed (data locality).

## Immutability and Lineage

RDDs are **immutable** — once created, they cannot be modified. Every transformation creates a new RDD. This seems wasteful, but it's what enables Spark's fault tolerance.

Because Spark records the chain of transformations (the **lineage**) that produced each RDD, it can reconstruct any lost partition by replaying those transformations from the source data. No need for replication or checkpointing — just recompute.

```python
sc = spark.sparkContext

# Create an RDD from a list
numbers = sc.parallelize([1, 2, 3, 4, 5, 6, 7, 8, 9, 10])

# Each transformation creates a new RDD — the original is unchanged
evens = numbers.filter(lambda x: x % 2 == 0)
doubled = evens.map(lambda x: x * 2)

# Nothing has executed yet — these are just a lineage graph
# Calling an action triggers execution
doubled.collect()  # [4, 8, 12, 16, 20]
```

## Lazy Evaluation

RDD transformations are **lazy** — they don't execute when you call them. Instead, Spark records the transformation in the DAG and waits. Execution only happens when an **action** is called (like `collect()`, `count()`, or `saveAsTextFile()`).

This lets Spark optimize the entire chain of operations before running anything.

## Creating RDDs

**From a Python collection:**

```python
rdd = sc.parallelize([1, 2, 3, 4, 5])
rdd = sc.parallelize([1, 2, 3, 4, 5], numPartitions=4)  # Control partition count
```

**From a file:**

```python
rdd = sc.textFile("data/logfile.txt")           # One element per line
rdd = sc.wholeTextFiles("data/documents/")       # One element per file
```

**From another RDD:**

```python
filtered = rdd.filter(lambda x: "ERROR" in x)
```

## When to Use RDDs vs. DataFrames

DataFrames are the preferred abstraction for most work — they're higher-level, optimize better (via the Catalyst optimizer), and are easier to read. But RDDs still have their place:

**Use RDDs when:**
- You need fine-grained control over physical data placement (custom partitioning)
- You're working with unstructured data that doesn't fit a tabular schema
- You need low-level transformations that aren't expressible in the DataFrame API
- You're working with legacy code that uses the RDD API

**Use DataFrames when:**
- Your data is structured or semi-structured (rows and columns)
- You want Spark's query optimizer to improve your execution plan
- You're doing SQL-like operations (filter, join, group, aggregate)
- Performance matters — DataFrames generate optimized JVM bytecode, while RDD lambdas in PySpark require Python serialization

In practice, the vast majority of data engineering work uses DataFrames. We cover RDDs because they're the foundation — understanding them helps you understand how DataFrames work under the hood and what Spark is actually doing when it processes your data.

## RDDs Under DataFrames

Every DataFrame is backed by an RDD internally. You can access it:

```python
df = spark.read.parquet("data/events.parquet")
underlying_rdd = df.rdd  # RDD of Row objects
```

Going the other direction — converting an RDD to a DataFrame — requires defining a schema:

```python
from pyspark.sql import Row

rdd = sc.parallelize([
    Row(name="Alice", age=30),
    Row(name="Bob", age=25)
])
df = spark.createDataFrame(rdd)
```

This connection between RDDs and DataFrames is useful for debugging and for the occasional operation that's easier to express with RDD transformations.
