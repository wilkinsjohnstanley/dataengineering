# SparkContext

**SparkContext** is the original entry point to Spark, predating SparkSession. It represents the connection to the Spark cluster and is responsible for coordinating job execution, managing resources, and creating RDDs. While SparkSession is what we use day-to-day, SparkContext is still the engine underneath.

## Relationship to SparkSession

SparkSession wraps SparkContext. When we create a SparkSession, a SparkContext is created internally. We access it through:

```scala
val sc = spark.sparkContext
```

This is the same object — there's only ever one SparkContext per JVM. SparkSession added the DataFrame/DataSet API and SQL capabilities on top of what SparkContext already provided.

## When We Access SparkContext Directly

Most modern Spark code works through SparkSession and DataFrames. We reach for SparkContext in a few specific situations:

- **Working with RDDs directly** — SparkContext is the only way to create RDDs from scratch.
- **Broadcasting variables** — distributing read-only data to all executors.
- **Using accumulators** — shared counters and aggregators across the cluster.
- **Controlling job-level settings** — setting job groups, cancelling jobs, accessing the status tracker.
- **Adding files/JARs to the cluster** — distributing dependencies at runtime.

## Creating RDDs

SparkContext provides the methods for building RDDs from local collections or external storage:

```scala
val sc = spark.sparkContext

// From a local Scala collection
val numbersRDD = sc.parallelize(Seq(1, 2, 3, 4, 5))

// From a text file
val linesRDD = sc.textFile("hdfs:///data/logs.txt")

// From a whole directory of text files
val allFilesRDD = sc.wholeTextFiles("hdfs:///data/logs/")
```

`parallelize` is mainly for testing and prototyping. For real workloads, we read from external storage.

## Broadcast Variables

**Broadcast variables** let us send a read-only copy of data to every executor, avoiding the cost of shipping it with every task:

```scala
val lookupMap = Map("US" -> "United States", "CA" -> "Canada", "MX" -> "Mexico")
val broadcastMap = sc.broadcast(lookupMap)

// Inside a transformation, use .value to access the data
val enrichedRDD = rdd.map(row => {
  val countryName = broadcastMap.value.getOrElse(row.countryCode, "Unknown")
  (row, countryName)
})
```

Without broadcasting, Spark serializes and ships the lookup map with every single task. For large reference data (megabytes or more), broadcasting avoids redundant network transfer and memory overhead.

## Accumulators

**Accumulators** are write-only variables on executors that get aggregated back to the driver. They're useful for counters and diagnostics:

```scala
val malformedRecords = sc.longAccumulator("malformed")

val cleanedRDD = rdd.filter(record => {
  if (record.isValid) {
    true
  } else {
    malformedRecords.add(1)
    false
  }
})

// Force evaluation
cleanedRDD.count()

// Read the result on the driver
println(s"Dropped ${malformedRecords.value} malformed records")
```

Important: accumulator values are only guaranteed to be accurate after an **action** (like `count()` or `collect()`). If a stage is retried due to failure, accumulators can be incremented more than once. Use them for monitoring, not for business logic.

## Job Management

SparkContext provides tools for managing running jobs:

```scala
// Group related jobs for easier tracking in the UI
sc.setJobGroup("etl-pipeline", "Daily customer ETL")

// Cancel all jobs in a group
sc.cancelJobGroup("etl-pipeline")

// Set a human-readable description for the next job
sc.setJobDescription("Loading customer dimension")
```

These are especially helpful when debugging long-running applications through the Spark UI.

## Adding Dependencies at Runtime

We can distribute additional files and JARs to executors:

```scala
// Add a JAR to the classpath of all executors
sc.addJar("hdfs:///libs/custom-udf.jar")

// Add a file that executors can access
sc.addFile("hdfs:///config/lookup.csv")

// Access the file on executors
import org.apache.spark.SparkFiles
val path = SparkFiles.get("lookup.csv")
```

## SparkContext Configuration

SparkContext reads its configuration from a **SparkConf** object. When using SparkSession, we don't create SparkConf directly — the session builder handles it. But we can inspect the active configuration:

```scala
val conf = sc.getConf
println(conf.get("spark.app.name"))
println(conf.get("spark.master"))
conf.getAll.foreach { case (k, v) => println(s"$k = $v") }
```

## The Bottom Line

SparkContext is the foundational layer. SparkSession is the everyday interface. We only drop down to SparkContext when we need RDDs, broadcast variables, accumulators, or job management features that SparkSession doesn't expose directly. For the vast majority of data processing work, SparkSession and DataFrames are the right level of abstraction.
