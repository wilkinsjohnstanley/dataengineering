# Spark Troubleshooting

Spark jobs fail. Understanding the common failure modes — and how to diagnose them — is a core skill. Most issues fall into a few categories: memory, data skew, and misconfiguration.

## The Spark UI

The Spark UI is your primary diagnostic tool. When a Spark application is running, the UI is available at **http://localhost:4040** (local mode) or through the cluster manager's web interface.

**Key tabs:**

- **Jobs** — Shows all jobs triggered by actions. A red job means something failed.
- **Stages** — Each job is broken into stages (separated by shuffles). Shows task counts, duration, and data metrics per stage.
- **Tasks** — Within a stage, shows every individual task. Look for tasks that are much slower than others (data skew) or that failed.
- **Storage** — Shows cached DataFrames/RDDs and their memory usage.
- **Executors** — Memory usage, GC time, shuffle data, and task counts per executor.
- **SQL** — For DataFrame/SQL operations, shows the physical execution plan and per-operator metrics.

## Common Issues and Fixes

### Out of Memory (OOM) Errors

**Symptom:** `java.lang.OutOfMemoryError: Java heap space` or `Container killed by YARN for exceeding memory limits`

**Common causes:**

1. **Collecting too much data to the driver** — `collect()`, `toPandas()`, or `show()` on a large DataFrame pulls data to the driver process.

   ```python
   # Bad — pulls entire DataFrame to driver
   all_rows = huge_df.collect()

   # Better — limit first
   sample = huge_df.limit(100).collect()
   ```

2. **Large broadcast variables** — Broadcasting a table that's too large.

3. **Executor memory too low for the workload** — Increase `spark.executor.memory` or `spark.executor.memoryOverhead`.

4. **Too few partitions** — Each partition must fit in memory for processing. If you have 10GB of data in 2 partitions, each partition is 5GB.

   ```python
   # Repartition to spread data across more partitions
   df = df.repartition(200)
   ```

### Data Skew

**Symptom:** Most tasks in a stage finish quickly, but one or two take much longer. In the Spark UI, the median task time might be 5 seconds while the max is 10 minutes.

**What's happening:** Data is unevenly distributed across partitions. A `groupBy` or `join` on a skewed key (e.g., one customer has 90% of the records) concentrates most of the data in a single partition.

**Fixes:**

1. **Salt the key** — Add a random prefix to the skewed key, aggregate, then re-aggregate without the prefix.

   ```python
   from pyspark.sql.functions import concat, lit, floor, rand

   # Add a random salt (0-9) to the key
   salted = df.withColumn("salted_key", concat(col("key"), lit("_"), floor(rand() * 10).cast("int")))

   # Aggregate with salt
   partial = salted.groupBy("salted_key").agg(sum("value").alias("partial_sum"))

   # Remove salt and re-aggregate
   result = partial.withColumn("key", split(col("salted_key"), "_")[0]) \
                   .groupBy("key").agg(sum("partial_sum").alias("total"))
   ```

2. **Use Adaptive Query Execution (AQE)** — Spark 3.0+ can automatically handle some skew.

   ```python
   spark.conf.set("spark.sql.adaptive.enabled", "true")
   spark.conf.set("spark.sql.adaptive.skewJoin.enabled", "true")
   ```

3. **Filter out the skewed key** and process it separately if it's a known outlier.

### Slow Shuffles

**Symptom:** Stages that involve shuffles (after `groupBy`, `join`, `repartition`) are slow. Large "Shuffle Read" and "Shuffle Write" values in the Spark UI.

**Fixes:**

- **Reduce the data before the shuffle** — Filter rows and select columns before joining or grouping.
- **Use broadcast joins** when one side of a join is small enough to fit in memory.

  ```python
  from pyspark.sql.functions import broadcast

  # Small dimension table — broadcast it to avoid a shuffle
  result = big_df.join(broadcast(small_df), "key")
  ```

- **Adjust shuffle partitions** — The default is 200, which may be too many or too few.

  ```python
  spark.conf.set("spark.sql.shuffle.partitions", "100")
  ```

### Small File Problem

**Symptom:** A write operation produces thousands of tiny files (< 1MB each). Downstream reads are slow because of file listing and opening overhead.

**Cause:** Too many partitions at write time. Each partition writes one file.

**Fix:** Coalesce before writing:

```python
# Reduce to a reasonable number of output files
df.coalesce(10).write.parquet("output/")
```

Use `coalesce` (doesn't trigger a shuffle) for reducing partitions. Use `repartition` (triggers a shuffle) when you need even distribution.

### Job Hangs / No Progress

**Possible causes:**

- **Waiting for resources** — The cluster manager hasn't allocated executors yet. Check the cluster manager UI.
- **GC pauses** — Executors are spending all their time garbage collecting. Check the Executors tab for high GC time. Solution: increase memory or reduce data per partition.
- **Network issues** — Executors can't communicate. Check for firewall or DNS issues.

## Reading Error Messages

Spark error messages are notoriously verbose — a single error produces a stack trace that can be dozens of lines. The useful information is usually:

1. **The last "Caused by" line** — This is typically the root cause.
2. **The class of the exception** — `OutOfMemoryError`, `SparkException`, `AnalysisException`, etc.
3. **The stage and task number** — Tells you where in the DAG the failure occurred.

```
Caused by: java.lang.OutOfMemoryError: Java heap space
    at java.util.Arrays.copyOf(Arrays.java:3236)
    ...
```

Skip the top of the stack trace and go straight to "Caused by."

## Troubleshooting Checklist

1. **Check the Spark UI** — Which stage failed? Which tasks are slow?
2. **Look at the error message** — Scroll to "Caused by."
3. **Check memory** — Is the executor OOMing? Is the driver OOMing?
4. **Check for skew** — Are task durations wildly uneven?
5. **Check partition count** — Too many? Too few? (`df.rdd.getNumPartitions()`)
6. **Check the execution plan** — `df.explain(True)` shows how Spark plans to execute the query. Look for unexpected full scans or missing predicate pushdown.
