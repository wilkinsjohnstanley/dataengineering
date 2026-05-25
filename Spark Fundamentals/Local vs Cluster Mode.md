# Local vs. Cluster Mode

Spark can run on a single machine or distributed across hundreds of nodes. Understanding the difference matters because the code is the same — what changes is how resources are allocated and where failures can occur.

## Local Mode

In local mode, everything runs in a **single JVM process** on one machine. The driver and all executors share the same process.

```python
spark = SparkSession.builder \
    .master("local[*]") \
    .getOrCreate()
```

The `local[*]` setting tells Spark to use all available CPU cores. Each core simulates an executor thread.

**When to use local mode:**
- Development and testing
- Small datasets that fit on one machine
- Debugging — easier to set breakpoints and inspect state
- Learning — focus on the API without cluster complexity

**Limitations:**
- Bounded by a single machine's CPU, memory, and disk
- No real network shuffles (data moves between threads, not nodes)
- Performance characteristics don't match production

## Cluster Mode

In cluster mode, Spark distributes work across **multiple machines**. The architecture has three key components:

```
┌──────────────────────────────────────────────────┐
│                 Cluster Manager                    │
│            (YARN / Kubernetes / Standalone)        │
└────────┬─────────────────────────────┬────────────┘
         │                             │
    ┌────▼─────┐                 ┌─────▼────┐
    │  Driver   │                │  Driver   │
    │ (App 1)   │                │ (App 2)   │
    └────┬──────┘                └─────┬─────┘
         │                             │
    ┌────▼─────┐  ┌──────────┐   ┌────▼─────┐
    │Executor 1│  │Executor 2│   │Executor 3│
    │(Worker 1)│  │(Worker 1)│   │(Worker 2)│
    └──────────┘  └──────────┘   └──────────┘
```

- **Cluster Manager** — Allocates resources (CPU, memory) across the cluster. YARN (Hadoop), Kubernetes, or Spark's built-in standalone manager.
- **Driver** — The process that runs your main program, builds the DAG, and coordinates execution. One driver per Spark application.
- **Executors** — Worker processes that run tasks and store data. Each executor runs on a worker node and is dedicated to a single application.

## What Changes Between Local and Cluster

| Aspect | Local Mode | Cluster Mode |
|---|---|---|
| **Driver location** | Same process as executors | Separate process (possibly separate machine) |
| **Data movement** | Between threads (fast) | Between machines over the network (slower) |
| **Failures** | Process crash = everything lost | Individual executor failures can be recovered |
| **Parallelism** | Limited by one machine's cores | Scales with cluster size |
| **Configuration** | `master("local[*]")` | `master("yarn")` or `master("k8s://...")` |
| **Debugging** | Easy — single process | Harder — logs spread across nodes |

## The Key Implication: Shuffles

The most important practical difference is **shuffles**. A shuffle is when data needs to be redistributed across partitions — for example, during a `groupBy`, `join`, or `repartition`.

In local mode, a shuffle moves data between threads within the same process. It's fast and invisible.

In cluster mode, a shuffle moves data **across the network** between machines. This is expensive — it involves serializing data, writing it to disk, sending it over the network, and deserializing it on the other end. Shuffles are often the bottleneck in Spark jobs.

Code that seems fast locally can be slow on a cluster because of shuffle overhead. This is why understanding the execution model matters even when developing locally.

## Writing Portable Code

The same PySpark code runs in both modes without modification:

```python
# This works identically in local and cluster mode
df = spark.read.parquet("s3://my-bucket/data/")
result = df.groupBy("category").agg(sum("amount"))
result.write.parquet("s3://my-bucket/output/")
```

The only difference is how you start the SparkSession:

```python
# Local
spark = SparkSession.builder.master("local[*]").getOrCreate()

# Cluster (typically set via spark-submit, not in code)
# spark-submit --master yarn my_script.py
```

In practice, you leave the `master` setting out of your code and let `spark-submit` set it at runtime. This keeps the code environment-agnostic.
