# SparkSession

**SparkSession** is the single entry point to all Spark functionality. Every PySpark program starts by creating one. It's the object through which we read data, create DataFrames, run SQL queries, access configuration, and manage the Spark application.

## Creating a SparkSession

```python
from pyspark.sql import SparkSession

spark = SparkSession.builder \
    .appName("my-application") \
    .master("local[*]") \
    .getOrCreate()
```

- **`appName`** — A human-readable name for your application. Shows up in the Spark UI and cluster manager.
- **`master`** — Where to run. `local[*]` for local mode, `yarn` or `k8s://...` for cluster mode. In production, this is usually set via `spark-submit` rather than in code.
- **`getOrCreate`** — Returns an existing SparkSession if one exists, or creates a new one. This is important — there's only one active SparkSession per JVM.

## Why SparkSession Exists

Before Spark 2.0, there were three separate entry points:

- **SparkContext** — Low-level interface for RDD operations and cluster interaction
- **SQLContext** — Interface for SQL queries and DataFrames
- **HiveContext** — Extended SQLContext with Hive metastore integration

Using all three was common and confusing:

```python
# The old way (pre-Spark 2.0)
from pyspark import SparkContext, SparkConf
from pyspark.sql import SQLContext

conf = SparkConf().setAppName("old-style").setMaster("local[*]")
sc = SparkContext(conf=conf)
sqlContext = SQLContext(sc)
# ... and sometimes you needed HiveContext too
```

SparkSession **unified all three** into a single object. The underlying SparkContext still exists (accessible via `spark.sparkContext`), but you rarely need to touch it directly.

## What SparkSession Gives You

### Reading Data

```python
# Read from various formats
df = spark.read.parquet("data/events.parquet")
df = spark.read.csv("data/sales.csv", header=True, inferSchema=True)
df = spark.read.json("data/logs.json")
df = spark.read.format("delta").load("data/delta_table")
```

### Running SQL

```python
# Register a DataFrame as a temporary view
df.createOrReplaceTempView("events")

# Run SQL queries
result = spark.sql("SELECT event_type, COUNT(*) FROM events GROUP BY event_type")
result.show()
```

### Creating DataFrames Programmatically

```python
from pyspark.sql.types import StructType, StructField, StringType, IntegerType

schema = StructType([
    StructField("name", StringType()),
    StructField("age", IntegerType())
])

data = [("Alice", 30), ("Bob", 25)]
df = spark.createDataFrame(data, schema)
```

### Accessing Configuration

```python
# Get a config value
shuffle_partitions = spark.conf.get("spark.sql.shuffle.partitions")

# Set a config value at runtime
spark.conf.set("spark.sql.shuffle.partitions", "8")
```

### Accessing the Underlying SparkContext

```python
sc = spark.sparkContext

# Use for RDD operations
rdd = sc.parallelize([1, 2, 3, 4, 5])
rdd.map(lambda x: x * 2).collect()
```

## Configuration via SparkSession

Common configurations set at creation time:

```python
spark = SparkSession.builder \
    .appName("configured-app") \
    .master("local[*]") \
    .config("spark.sql.shuffle.partitions", "8") \
    .config("spark.driver.memory", "4g") \
    .config("spark.serializer", "org.apache.spark.serializer.KryoSerializer") \
    .config("spark.sql.adaptive.enabled", "true") \
    .getOrCreate()
```

Configuration can also be set via `spark-submit` flags or `spark-defaults.conf`. The priority order (highest to lowest):

1. Settings in code (`.config(...)`)
2. Flags passed to `spark-submit`
3. `spark-defaults.conf` file
4. Built-in defaults

## Stopping the Session

```python
spark.stop()
```

Always stop the session when you're done. In scripts, this cleans up resources. In notebooks, the session typically stays alive for the duration of the notebook kernel.

## Key Takeaway

If you're writing PySpark, the SparkSession is the first thing you create and the object you use most. It's the gateway to everything: reading data, running SQL, configuring Spark, and creating DataFrames. When you see `spark.` in PySpark code, that's the SparkSession.
