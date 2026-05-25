# Introduction to PySpark

**PySpark** is the Python API for Apache Spark. It lets us write Spark applications in Python rather than Scala or Java. For the remainder of this training, PySpark is our primary tool.

## Why Python?

Spark is written in Scala and runs on the JVM. So why use Python?

- **Familiarity** — Python is the dominant language in data engineering and data science. Most teams already know it.
- **Ecosystem** — Python's library ecosystem (pandas, NumPy, scikit-learn, matplotlib) is unmatched. PySpark integrates with all of it.
- **Readability** — Python code is concise and readable, which matters for team collaboration and code review.
- **Performance parity** — For DataFrame and SQL operations (which is most of what we'll do), PySpark performs identically to Scala. The heavy lifting happens in the JVM regardless of which language you use.

The performance caveat: **Python UDFs (User Defined Functions)** are slower than Scala because data must be serialized between the JVM and a Python process. We'll discuss when this matters and how to avoid it.

## How PySpark Works Under the Hood

PySpark doesn't reimplement Spark in Python. Instead, it uses a gateway library called **Py4J** to communicate with the JVM:

```
Python Process              JVM Process
┌──────────────┐           ┌──────────────┐
│  Your Python │  Py4J     │  Spark Core  │
│  Code        │ ◄────────►│  (Scala)     │
│  (PySpark)   │           │  Executors   │
└──────────────┘           └──────────────┘
```

When you call `df.filter(df.age > 30)`, PySpark translates that into a JVM call. The actual filtering happens in the JVM, not in Python. This means DataFrame and SQL operations run at full JVM speed.

The Python process only does the slow path when you use Python UDFs or collect data back to the driver.

## The PySpark API Surface

PySpark mirrors the Scala API closely. The main modules:

- **`pyspark.sql`** — DataFrames, SparkSession, SQL functions, types. This is where we'll spend most of our time.
- **`pyspark.sql.functions`** — Built-in functions (col, lit, sum, avg, when, concat, etc.). Hundreds of functions for data manipulation.
- **`pyspark.sql.types`** — Schema types (StringType, IntegerType, StructType, etc.).
- **`pyspark`** — SparkContext and RDD operations. Used less frequently with the DataFrame API.
- **`pyspark.ml`** — Machine learning library (DataFrame-based).
- **`pyspark.streaming`** — Streaming APIs.

## A Minimal PySpark Program

```python
from pyspark.sql import SparkSession
from pyspark.sql.functions import col, sum as _sum

# Create the entry point
spark = SparkSession.builder \
    .appName("pyspark-intro") \
    .master("local[*]") \
    .getOrCreate()

# Read data
df = spark.read.csv("sales.csv", header=True, inferSchema=True)

# Transform
result = (
    df.filter(col("region") == "West")
      .groupBy("product")
      .agg(_sum("revenue").alias("total_revenue"))
      .orderBy(col("total_revenue").desc())
)

# Action — triggers execution
result.show()

# Clean up
spark.stop()
```

A few things to notice:

- We import `sum` as `_sum` to avoid shadowing Python's built-in `sum`.
- `col("region")` creates a column reference. This is equivalent to `df.region` or `df["region"]`.
- Nothing executes until `.show()` — everything before that is lazy.

## PySpark Shell

For interactive exploration, use the PySpark shell:

```bash
pyspark
```

This launches a Python REPL with a pre-configured `spark` (SparkSession) and `sc` (SparkContext) already available. No setup code needed — just start querying.

```python
>>> df = spark.read.json("data/events.json")
>>> df.printSchema()
>>> df.groupBy("event_type").count().show()
```

## PySpark vs. pandas

PySpark DataFrames and pandas DataFrames look similar but behave differently:

| Aspect | pandas | PySpark |
|---|---|---|
| **Execution** | Eager (runs immediately) | Lazy (builds a plan, executes on action) |
| **Data size** | Must fit in memory | Distributed across a cluster |
| **Mutability** | DataFrames are mutable | DataFrames are immutable |
| **Index** | Row-indexed | No row index |
| **API** | `.iloc`, `.loc`, method chaining | `.select`, `.filter`, `.groupBy` |

The mental shift from pandas to PySpark:
- Stop thinking about rows and start thinking about transformations on columns.
- Don't iterate over rows with loops — use built-in functions.
- Don't `collect()` data to the driver unless you need to — keep data distributed.

## Common Imports

These are the imports you'll use in almost every PySpark script:

```python
from pyspark.sql import SparkSession
from pyspark.sql.functions import col, lit, when, sum, avg, count, max, min
from pyspark.sql.functions import concat, substring, lower, upper, trim
from pyspark.sql.functions import to_date, to_timestamp, datediff, date_format
from pyspark.sql.types import StructType, StructField, StringType, IntegerType, DoubleType
```

We'll explore these functions in detail as we work through DataFrame operations.
