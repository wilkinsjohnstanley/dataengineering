# Executors

**Executors** are the worker processes that do the actual data processing in a Spark application. Each executor runs on a node in the cluster (or as a thread in local mode), processes tasks assigned by the driver, and stores data in memory or on disk.

## What an Executor Does

Each executor is responsible for:

1. **Running tasks** — The driver breaks each stage into tasks (one per partition). Executors pick up tasks, execute them, and report results back to the driver.
2. **Storing data** — When you cache a DataFrame or RDD, the data is stored in executor memory. Executors also hold shuffle data that needs to be exchanged between stages.
3. **Reporting status** — Executors send heartbeats to the driver so it knows they're alive. If an executor stops sending heartbeats, the driver considers it lost and reschedules its tasks.

## Executor Architecture

```
┌─────────────────────────────────────────┐
│              Executor                    │
│                                          │
│  ┌─────────┐  ┌─────────┐  ┌─────────┐ │
│  │  Task   │  │  Task   │  │  Task   │ │
│  │ Slot 1  │  │ Slot 2  │  │ Slot 3  │ │
│  └─────────┘  └─────────┘  └─────────┘ │
│                                          │
│  ┌──────────────────────────────────┐   │
│  │        Memory                     │   │
│  │  ┌────────────┬────────────────┐ │   │
│  │  │  Storage   │   Execution    │ │   │
│  │  │  (cached   │   (shuffles,   │ │   │
│  │  │   data)    │   sorts, aggs) │ │   │
│  │  └────────────┴────────────────┘ │   │
│  └──────────────────────────────────┘   │
└─────────────────────────────────────────┘
```

Each executor has:
- **Task slots** — One slot per core assigned to the executor. A 4-core executor can run 4 tasks simultaneously.
- **Memory** — Split between storage (for cached data) and execution (for shuffles, sorts, and aggregations). These share a unified pool.

## How Executors Are Allocated

You control executor allocation through configuration:

```python
spark = SparkSession.builder \
    .config("spark.executor.instances", "10") \
    .config("spark.executor.cores", "4") \
    .config("spark.executor.memory", "8g") \
    .getOrCreate()
```

Or via `spark-submit`:

```bash
spark-submit \
    --num-executors 10 \
    --executor-cores 4 \
    --executor-memory 8g \
    my_script.py
```

This requests 10 executors, each with 4 cores and 8GB of memory. Total cluster resources used: 40 cores and 80GB.

### Dynamic Allocation

Instead of requesting a fixed number of executors, Spark can scale up and down based on workload:

```python
spark = SparkSession.builder \
    .config("spark.dynamicAllocation.enabled", "true") \
    .config("spark.dynamicAllocation.minExecutors", "2") \
    .config("spark.dynamicAllocation.maxExecutors", "20") \
    .getOrCreate()
```

With dynamic allocation, Spark requests more executors when there are pending tasks and releases idle executors after a timeout. This is the default in many managed environments (Databricks, EMR).

## How Many Executors Should You Request?

There's no universal answer, but here are guidelines:

- **More executors with fewer cores** gives you more parallelism but more overhead from inter-executor communication.
- **Fewer executors with more cores** reduces communication overhead but may leave resources idle if tasks are unevenly distributed.
- A common starting point: **4-5 cores per executor** with memory sized to the workload.

The real answer depends on the job. Wide joins and aggregations benefit from more executors. Narrow transformations (map, filter) care less.

## What Happens Inside an Executor

When the driver sends a task to an executor:

1. The executor **deserializes** the task (the code to run and the partition it should process).
2. It **reads the data** for that partition — from storage (HDFS, S3), from a shuffle, or from cache.
3. It **executes** the transformations in the task.
4. It **writes the output** — either to a shuffle file (for the next stage), to cache (if persistence was requested), or to the final output location.
5. It **reports completion** to the driver.

If a task fails (out of memory, data corruption, node failure), the driver reschedules it on another executor. Spark retries failed tasks up to `spark.task.maxFailures` times (default: 4).

## Executor Failures

When an executor dies:

- Its in-progress tasks are rescheduled on surviving executors.
- Any cached data on that executor is lost and must be recomputed from lineage.
- Shuffle data on that executor may need to be recomputed if downstream stages need it.

This is Spark's fault tolerance in action — it doesn't checkpoint to disk between stages (unlike MapReduce). Instead, it recomputes lost partitions by replaying the DAG from the source data.

## Monitoring Executors

The **Spark UI** (http://localhost:4040 in local mode) → **Executors** tab shows:

- Number of active executors
- Memory usage (storage and execution) per executor
- Tasks completed and failed per executor
- Shuffle read/write per executor
- GC (garbage collection) time

If one executor is doing significantly more work than others, or if GC time is high, those are signals to investigate.
