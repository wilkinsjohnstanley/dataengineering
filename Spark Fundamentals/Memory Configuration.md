# Memory Configuration

Understanding how Spark uses memory is critical for running reliable jobs. Most production Spark failures come down to memory — either running out of it or misallocating it. Knowing what goes where helps you size your jobs correctly and debug failures when they happen.

## Executor Memory Layout

Each executor's memory is divided into several regions:

```
┌──────────────────────────────────────────────────┐
│                  Executor Memory                  │
│              (spark.executor.memory)              │
│                                                    │
│  ┌──────────────────────────────────────────────┐│
│  │          Unified Memory (60%)                 ││
│  │  ┌──────────────────┬───────────────────┐    ││
│  │  │   Storage        │    Execution       │    ││
│  │  │   (cached data)  │    (shuffles,      │    ││
│  │  │                  │    sorts, joins,    │    ││
│  │  │                  │    aggregations)    │    ││
│  │  └──────────────────┴───────────────────┘    ││
│  └──────────────────────────────────────────────┘│
│  ┌──────────────────────────────────────────────┐│
│  │          User Memory (40%)                    ││
│  │   (data structures, UDFs, internal metadata)  ││
│  └──────────────────────────────────────────────┘│
│  ┌──────────────────────────────────────────────┐│
│  │          Reserved Memory (300MB)              ││
│  │   (Spark internal objects)                    ││
│  └──────────────────────────────────────────────┘│
└──────────────────────────────────────────────────┘

  ┌──────────────────────────────────────────────────┐
  │          Overhead Memory (10% or 384MB min)       │
  │   (JVM overhead, off-heap, interned strings)      │
  └──────────────────────────────────────────────────┘
```

### The Regions

**Unified Memory (default 60% of heap)** — Shared pool for storage and execution. This is where the important work happens.

- **Storage memory** — Holds cached/persisted RDDs and DataFrames, and broadcast variables.
- **Execution memory** — Used for intermediate data during shuffles, sorts, joins, and aggregations.

These two share a pool with a **soft boundary**. If execution needs more memory and storage has spare capacity, execution borrows from storage (and can evict cached data). If storage needs more and execution is idle, storage uses the space. Execution memory can never be fully evicted by storage — Spark guarantees a minimum for execution.

**User Memory (default 40% of heap)** — For your own data structures, UDFs, and Spark's internal metadata. Not managed by Spark's memory manager.

**Reserved Memory (300MB)** — Fixed overhead for Spark's internal bookkeeping. This is why the minimum executor memory should be at least 1GB.

**Overhead Memory** — Memory outside the JVM heap, allocated by the cluster manager. Used for JVM overhead, off-heap storage, and Python processes (for PySpark UDFs). Default is 10% of executor memory or 384MB, whichever is larger.

## Key Configuration Parameters

```python
spark = SparkSession.builder \
    .config("spark.executor.memory", "8g") \
    .config("spark.executor.memoryOverhead", "2g") \
    .config("spark.memory.fraction", "0.6") \
    .config("spark.memory.storageFraction", "0.5") \
    .getOrCreate()
```

| Parameter | Default | What It Controls |
|---|---|---|
| `spark.executor.memory` | 1g | Total JVM heap per executor |
| `spark.executor.memoryOverhead` | 10% or 384MB | Off-heap memory per executor |
| `spark.memory.fraction` | 0.6 | Fraction of heap for unified memory |
| `spark.memory.storageFraction` | 0.5 | Initial split between storage and execution within unified memory |
| `spark.driver.memory` | 1g | JVM heap for the driver |

## Spill to Disk

When execution memory is exhausted and can't borrow more from storage, Spark **spills to disk**. This means intermediate data (from a sort or shuffle) is written to the executor's local disk instead of being held in memory.

Spilling is not a failure — it's a graceful fallback. But it's slow. Disk I/O is orders of magnitude slower than memory access. If a job is spilling heavily, it usually means:

- Executors need more memory
- Partitions are too large (repartition the data)
- A join or aggregation is producing more intermediate data than expected

You can see spill metrics in the Spark UI under the **Stages** tab — look for "Spill (Memory)" and "Spill (Disk)" columns.

## Sizing Guidelines

There are no universal answers, but here are practical starting points:

**Executor memory:** Start with **4–8GB** per executor. Increase if you see spilling or OOM errors.

**Overhead memory:** The default 10% is often insufficient for PySpark workloads (Python processes need extra memory). Try **2GB** or **20%** for PySpark.

**Number of cores per executor:** **4–5 cores** is a sweet spot. Too many cores per executor means too much contention for the executor's memory pool. Too few means underutilization.

**Quick formula for a cluster:**

```
Available memory per node:  64GB
Reserved for OS/YARN:       ~8GB
Usable:                     56GB
Executors per node:         56GB / (8GB + 2GB overhead) = 5 executors
Cores per executor:         20 cores per node / 5 executors = 4 cores
```

## Common Memory Errors

**`java.lang.OutOfMemoryError: Java heap space`**
- Executor ran out of heap memory. Increase `spark.executor.memory` or reduce partition size.

**`Container killed by YARN for exceeding memory limits`**
- The executor (heap + overhead) exceeded what the cluster manager allocated. Increase `spark.executor.memoryOverhead`.

**`java.lang.OutOfMemoryError: GC overhead limit exceeded`**
- The JVM is spending too much time garbage collecting. Usually means the heap is nearly full. Increase memory or reduce the data being held in memory.

**Driver OOM on `collect()` or `toPandas()`**
- Too much data pulled to the driver. Use `.limit()` before collecting, or increase `spark.driver.memory` if the data genuinely needs to be on the driver.

## The Key Principle

The most impactful memory optimization is usually not tuning memory fractions — it's **reducing the amount of data your job processes**. Filter early, select only the columns you need, and use appropriate partition counts. Efficient data access matters more than generous memory allocation.
