# Spark Ecosystem

Spark is not a single tool — it's a **unified engine** with several built-in libraries that cover different categories of data processing. All of these share the same core execution engine, the same API patterns, and the same deployment model.

## The Components

### Spark Core

The foundation that everything else is built on. Spark Core provides:

- The **RDD (Resilient Distributed Dataset)** abstraction
- **Task scheduling** and DAG execution
- **Memory management** and fault tolerance
- **I/O** with storage systems (HDFS, S3, local filesystem, databases)

Every other Spark library runs on top of Spark Core.

### Spark SQL

SQL interface for structured data. Spark SQL lets you:

- Query DataFrames and Datasets using SQL syntax
- Read and write structured formats (Parquet, CSV, JSON, ORC, Avro, JDBC)
- Integrate with Hive metastores
- Use the **Catalyst optimizer** — Spark's query planner that automatically optimizes SQL and DataFrame operations

Spark SQL is the most widely used component. In practice, most Spark workloads are either pure SQL or DataFrame operations, both of which go through Spark SQL's optimizer.

```python
# DataFrame API
df.filter(df.age > 30).groupBy("department").count()

# Equivalent SQL
spark.sql("SELECT department, COUNT(*) FROM employees WHERE age > 30 GROUP BY department")
```

Both produce the same optimized execution plan.

### Spark Streaming / Structured Streaming

Processes data in near-real-time. There are two APIs:

- **Spark Streaming (DStreams)** — The original streaming API. Treats a stream as a series of micro-batches (small RDDs). Still supported but considered legacy.
- **Structured Streaming** — The newer, recommended API. Treats a stream as an unbounded table that you query with the same DataFrame/SQL API used for batch. This is a major simplification — the same code works for batch and streaming with minimal changes.

```python
# Structured Streaming — reads from a Kafka topic
stream_df = (
    spark.readStream
    .format("kafka")
    .option("subscribe", "events")
    .load()
)

# Process exactly like a batch DataFrame
result = stream_df.groupBy("event_type").count()

# Write results to a sink
result.writeStream.format("console").start()
```

### MLlib

Spark's machine learning library. Provides:

- Common algorithms: classification, regression, clustering, collaborative filtering
- Feature engineering: tokenization, scaling, vectorization
- Pipelines: chain preprocessing and model training steps together
- Model evaluation and tuning

MLlib operates on DataFrames, so it integrates naturally with the rest of Spark SQL.

### GraphX

Graph processing library for analyzing graph-structured data (social networks, dependency trees, network topology). Provides:

- A graph abstraction built on RDDs
- Common graph algorithms: PageRank, connected components, triangle counting
- Graph-parallel computation patterns

GraphX is the least commonly used component. For serious graph workloads, dedicated graph databases (Neo4j) or libraries (GraphFrames, which uses DataFrames) are often preferred.

## How the Components Relate

```
┌─────────────┬──────────────┬────────────┬──────────┐
│  Spark SQL  │  Streaming   │   MLlib    │  GraphX  │
├─────────────┴──────────────┴────────────┴──────────┤
│                   Spark Core                        │
├─────────────────────────────────────────────────────┤
│           Cluster Manager (YARN / K8s / Standalone) │
└─────────────────────────────────────────────────────┘
```

All components share the same:
- **Execution engine** — DAG scheduler, memory management, shuffle service
- **Deployment model** — Same cluster, same configuration
- **Data abstractions** — DataFrames and RDDs flow between components seamlessly

This is Spark's core value proposition: you don't need separate systems for SQL, streaming, and ML. One engine, one API surface, one operational footprint.

## What We'll Focus On

For this training, we'll spend most of our time on **Spark Core** (RDDs, the execution model) and **Spark SQL** (DataFrames, SQL queries). These are the foundation for data engineering work. Streaming, MLlib, and GraphX are important to know about, but the day-to-day work of building data pipelines centers on Spark SQL and DataFrames.
