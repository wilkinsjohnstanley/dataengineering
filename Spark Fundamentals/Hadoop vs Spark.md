# Hadoop vs. Spark

Hadoop MapReduce was the original framework for distributed data processing. Spark was built specifically to address MapReduce's limitations. Since we've already worked with Hadoop, this is a good time to compare the two directly.

## The MapReduce Model

MapReduce processes data in two rigid phases:

1. **Map** — Read input, apply a transformation, emit key-value pairs.
2. **Reduce** — Group by key, aggregate the values.

Between map and reduce, there's a **shuffle** phase where data is sorted and redistributed across the cluster by key. Every phase reads from and writes to **disk** — HDFS specifically.

For a multi-step pipeline (filter → join → aggregate → sort), MapReduce requires **chaining multiple jobs**, where each job writes its output to HDFS and the next job reads it back. This disk I/O at every step is the primary bottleneck.

## Why Spark Replaced MapReduce

### In-Memory Processing

Spark keeps intermediate results in memory between operations. A multi-step pipeline that would require four separate MapReduce jobs — each writing to and reading from HDFS — becomes a single Spark job where data flows through memory.

This is Spark's single biggest advantage. For iterative algorithms (like ML training, which passes over the same data many times), Spark can be **100x faster** than MapReduce.

### DAG Execution vs. Rigid Two-Phase

MapReduce forces everything into the map → shuffle → reduce pattern. Spark uses a **DAG (Directed Acyclic Graph)** scheduler that can express arbitrary computation graphs. Operations can be combined, reordered, and pipelined without the rigid two-phase constraint.

### Simpler API

A word count in MapReduce requires a Mapper class, a Reducer class, a driver class, and configuration boilerplate — roughly 50+ lines of Java. In Spark:

```python
text = spark.read.text("input.txt")
words = text.select(explode(split(col("value"), " ")).alias("word"))
word_counts = words.groupBy("word").count()
word_counts.show()
```

The reduction in boilerplate isn't just about developer convenience — it means faster iteration, fewer bugs, and easier maintenance.

### Unified Engine

MapReduce handles batch processing. For streaming, you need Storm or Flink. For SQL, you need Hive. For ML, you need Mahout. Each has its own API, deployment model, and operational overhead.

Spark provides **batch, streaming, SQL, ML, and graph processing** in a single engine with a unified API. A pipeline that reads batch data, joins it with a stream, and feeds it into an ML model can be written as a single Spark application.

## Side-by-Side Comparison

| Aspect | Hadoop MapReduce | Apache Spark |
|---|---|---|
| **Processing model** | Disk-based, two-phase (map/reduce) | In-memory, DAG-based |
| **Speed** | Slow (disk I/O between steps) | 10–100x faster for most workloads |
| **Ease of use** | Verbose Java code | Concise APIs in Python, Scala, Java, R |
| **Iterative processing** | Very slow (reads from disk each pass) | Fast (data stays in memory) |
| **Real-time processing** | Not supported | Micro-batch streaming |
| **SQL support** | Through Hive (separate system) | Built-in Spark SQL |
| **ML support** | Through Mahout (separate system) | Built-in MLlib |
| **Fault tolerance** | Replication + restart from disk | Lineage-based recomputation |
| **Resource management** | YARN | YARN, Kubernetes, or standalone |

## Where MapReduce Still Shows Up

MapReduce hasn't disappeared entirely:

- **Legacy pipelines** — Many organizations have existing MapReduce jobs that still run. Migrating them costs time and money.
- **Hive backend** — Hive can still use MapReduce as an execution engine, though most deployments have switched to Tez or Spark.
- **Extremely large shuffles** — For jobs that don't fit in memory at all, MapReduce's disk-based approach can be more predictable (though Spark handles this too via spill-to-disk).

For new development, Spark is the standard. MapReduce is important context for understanding how we got here, but it's not the tool we'll reach for going forward.

## The Key Insight

The fundamental shift from MapReduce to Spark is **disk vs. memory**. MapReduce was designed when memory was expensive and disk was the default. Spark was designed for a world where memory is abundant and the bottleneck is I/O. Everything else — the DAG scheduler, the unified API, the interactive shell — follows from that core architectural decision.
