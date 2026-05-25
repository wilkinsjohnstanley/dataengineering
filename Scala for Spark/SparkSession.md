# SparkSession

**SparkSession** is the single entry point for all Spark functionality. Every Spark application starts by creating one. It replaced the older pattern of juggling separate `SQLContext`, `HiveContext`, and `SparkContext` objects — now everything lives behind one unified API.

## Creating a SparkSession

The standard pattern uses the builder API:

```scala
import org.apache.spark.sql.SparkSession

val spark = SparkSession.builder()
  .appName("MyApp")
  .master("local[*]")
  .getOrCreate()
```

- `appName` — the name that shows up in the Spark UI and cluster manager.
- `master` — where Spark runs. `"local[*]"` means local mode using all available cores. On a cluster, this is set by the submission script, not our code.
- `getOrCreate()` — returns an existing session if one is already running in this JVM, or creates a new one.

In practice, we almost never set `.master()` in production code. That's a deployment concern handled by `spark-submit`. We do set it for local development and testing.

## Configuration

SparkSession accepts configuration through the builder's `.config()` method:

```scala
val spark = SparkSession.builder()
  .appName("ConfiguredApp")
  .config("spark.sql.shuffle.partitions", "50")
  .config("spark.serializer", "org.apache.spark.serializer.KryoSerializer")
  .config("spark.sql.adaptive.enabled", "true")
  .getOrCreate()
```

We can also read and set configuration at runtime:

```scala
// Read a config value
val shufflePartitions = spark.conf.get("spark.sql.shuffle.partitions")

// Set a config value
spark.conf.set("spark.sql.shuffle.partitions", "100")
```

Not all settings can be changed at runtime. Anything that affects cluster resource allocation (executor memory, cores, etc.) must be set at submission time.

## What SparkSession Gives Us

Once we have a SparkSession, we can:

- **Read data** — `spark.read.csv(...)`, `spark.read.parquet(...)`, `spark.read.json(...)`
- **Create DataFrames** — `spark.createDataFrame(...)`, `spark.range(...)`
- **Run SQL** — `spark.sql("SELECT * FROM my_table")`
- **Access the catalog** — `spark.catalog.listDatabases()`, `spark.catalog.listTables()`
- **Get to SparkContext** — `spark.sparkContext` for lower-level RDD operations

## The `spark` Variable in Spark Shell and Notebooks

When we launch `spark-shell` or a Databricks/Jupyter notebook with Spark, a SparkSession is pre-created and bound to a variable called `spark`. We also get a pre-imported `implicits` object:

```scala
// These are already done for us in spark-shell:
// val spark = SparkSession.builder().getOrCreate()
// import spark.implicits._
```

The `import spark.implicits._` line is critical — it enables implicit conversions that let us do things like convert Scala collections to DataSets and use `$"columnName"` syntax. In standalone applications, we need to add this import ourselves after creating the session.

## SparkSession and Hive

If Hive libraries are on the classpath, we can enable Hive support to read/write Hive tables and use HiveQL features:

```scala
val spark = SparkSession.builder()
  .appName("HiveApp")
  .enableHiveSupport()
  .getOrCreate()
```

This gives us access to a persistent Hive metastore, Hive SerDes, and Hive UDFs. Without it, Spark still provides a basic in-memory catalog.

## Stopping the Session

When the application finishes, clean up:

```scala
spark.stop()
```

This shuts down the underlying SparkContext and releases cluster resources. In notebooks and spark-shell we typically don't call this manually — the environment handles it.

## One Session per JVM

A JVM can only have one active SparkSession (and one SparkContext) at a time. Calling `getOrCreate()` multiple times returns the same instance. If we need different configurations, we stop the existing session first, then create a new one. In practice, one session per application is the norm.
