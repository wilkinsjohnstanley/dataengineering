# Driver Configuration

The **driver** is the process that orchestrates a Spark application. It runs your main program, creates the SparkSession, plans the execution DAG, schedules tasks on executors, and collects results. Configuring the driver correctly is essential — an under-resourced driver is a common cause of job failures.

## What the Driver Does

1. **Parses your code** and builds a logical plan
2. **Optimizes the plan** using the Catalyst optimizer
3. **Splits the plan into stages and tasks** based on shuffle boundaries
4. **Sends tasks** to executors and monitors their progress
5. **Collects results** when you call actions like `collect()`, `count()`, or `show()`
6. **Coordinates shuffle metadata** — tells executors where to find shuffle data from other executors

The driver doesn't process data partitions directly. It's a coordinator, not a worker. But it does hold certain things in memory — broadcast variables, collected results, and metadata about the job.

## Key Driver Configuration Parameters

### Memory

```bash
spark-submit --driver-memory 4g my_script.py
```

Or in code:

```python
spark = SparkSession.builder \
    .config("spark.driver.memory", "4g") \
    .getOrCreate()
```

The default is **1GB**, which is often too low. The driver needs memory for:

- The execution plan and metadata
- Broadcast variables (data sent to all executors)
- Results collected to the driver (`collect()`, `toPandas()`)
- Accumulator values

**Common mistake:** Calling `.collect()` on a large DataFrame pulls all the data to the driver. If the DataFrame has millions of rows, the driver runs out of memory and the job crashes with an OOM error.

### Cores

```bash
spark-submit --driver-cores 2 my_script.py
```

The driver typically needs fewer cores than executors — it's coordinating, not crunching. **1-2 cores** is usually sufficient. More cores help if the driver is doing significant local computation (e.g., iterating over collected results).

### Max Result Size

```python
spark.conf.set("spark.driver.maxResultSize", "2g")
```

This caps the total size of results that can be sent back to the driver from all tasks. Default is **1GB**. If a `collect()` or similar action exceeds this, Spark throws an error rather than letting the driver OOM.

## Serialization

Serialization is how Spark converts objects into bytes for transmission between the driver and executors. The default Java serializer works but is slow and produces large payloads.

```python
spark = SparkSession.builder \
    .config("spark.serializer", "org.apache.spark.serializer.KryoSerializer") \
    .getOrCreate()
```

**Kryo serialization** is significantly faster and more compact than Java serialization. It's recommended for production workloads. The downside is that some custom classes need to be explicitly registered:

```python
spark = SparkSession.builder \
    .config("spark.serializer", "org.apache.spark.serializer.KryoSerializer") \
    .config("spark.kryo.registrationRequired", "false") \
    .getOrCreate()
```

## Common Driver Configuration

Here's a reasonable starting configuration for a moderate workload:

```python
spark = SparkSession.builder \
    .appName("my-pipeline") \
    .config("spark.driver.memory", "4g") \
    .config("spark.driver.cores", "2") \
    .config("spark.driver.maxResultSize", "2g") \
    .config("spark.serializer", "org.apache.spark.serializer.KryoSerializer") \
    .config("spark.sql.adaptive.enabled", "true") \
    .getOrCreate()
```

**Adaptive Query Execution (AQE)** — `spark.sql.adaptive.enabled` — is worth highlighting. It lets Spark re-optimize the query plan at runtime based on actual data statistics. It can automatically:
- Coalesce small shuffle partitions
- Switch join strategies (e.g., from sort-merge to broadcast join)
- Handle skewed joins

AQE is enabled by default in Spark 3.2+.

## Driver Failures

If the driver crashes, the entire Spark application fails. There is no automatic driver recovery in standard Spark (unlike executor recovery). This means:

- Size driver memory generously — running out is fatal.
- Avoid pulling large datasets to the driver.
- In production, use cluster deploy mode so the cluster manager can detect a failed driver and report it to your orchestration system.

## Configuration Priority

Spark configuration can be set in multiple places. When there's a conflict, the priority order (highest to lowest):

1. **Code** — `SparkSession.builder.config(...)`
2. **spark-submit flags** — `--driver-memory 4g`
3. **spark-defaults.conf** — Cluster-wide default file
4. **Built-in defaults**

For production jobs, most teams set defaults in `spark-defaults.conf` and override per-job via `spark-submit` flags. Hardcoding configuration in code makes it harder to tune without redeploying.
