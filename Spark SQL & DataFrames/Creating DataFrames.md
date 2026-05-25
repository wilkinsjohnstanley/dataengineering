# Creating DataFrames

A **DataFrame** is Spark's primary abstraction for structured data — a distributed collection of rows organized into named, typed columns. Think of it as a distributed database table that you manipulate with a fluent API or SQL. DataFrames go through Spark's Catalyst optimizer, which means Spark can automatically optimize your queries regardless of how you write them.

## From Files

The most common way to create a DataFrame is by reading a file.

### Parquet

```python
df = spark.read.parquet("data/events.parquet")

# Parquet carries its schema — no configuration needed
df.printSchema()
```

### CSV

```python
# Basic read with header and type inference
df = spark.read.csv("data/sales.csv", header=True, inferSchema=True)

# More explicit
df = spark.read \
    .option("header", "true") \
    .option("inferSchema", "true") \
    .option("delimiter", ",") \
    .option("quote", '"') \
    .option("nullValue", "NA") \
    .csv("data/sales.csv")
```

`inferSchema=True` reads the file twice — once to determine types, once to load data. For large files, providing an explicit schema is faster.

### JSON

```python
# JSON Lines format (one object per line) — the default
df = spark.read.json("data/events.jsonl")

# Single JSON array
df = spark.read.option("multiLine", "true").json("data/array.json")
```

### Other Formats

```python
# ORC
df = spark.read.orc("data/events.orc")

# Avro (requires the spark-avro package)
df = spark.read.format("avro").load("data/events.avro")

# JDBC (database)
df = spark.read \
    .format("jdbc") \
    .option("url", "jdbc:postgresql://host:5432/mydb") \
    .option("dbtable", "public.events") \
    .option("user", "reader") \
    .option("password", "secret") \
    .load()

# Delta Lake
df = spark.read.format("delta").load("data/delta_table")
```

## Schema Inference vs. Explicit Schema

**Schema inference** is convenient but has downsides:

- Reads the data twice for CSV (once to infer, once to load)
- Can guess wrong — a column of "1", "2", "3" might be inferred as integers, but "1", "2", "N/A" breaks that
- Non-deterministic with inconsistent data — the inferred schema can change depending on which rows Spark samples

**Explicit schemas** are more reliable and faster:

```python
from pyspark.sql.types import StructType, StructField, StringType, IntegerType, DoubleType, TimestampType

schema = StructType([
    StructField("event_id", StringType(), nullable=False),
    StructField("event_type", StringType(), nullable=True),
    StructField("user_id", IntegerType(), nullable=True),
    StructField("amount", DoubleType(), nullable=True),
    StructField("timestamp", TimestampType(), nullable=True)
])

df = spark.read.schema(schema).csv("data/events.csv", header=True)
```

You can also define schemas using DDL strings — shorter and often easier to read:

```python
schema = "event_id STRING, event_type STRING, user_id INT, amount DOUBLE, timestamp TIMESTAMP"
df = spark.read.schema(schema).csv("data/events.csv", header=True)
```

**Best practice:** Use schema inference during exploration. Use explicit schemas in production pipelines.

## From Python Collections

Useful for testing and creating small reference DataFrames:

```python
# From a list of tuples with column names
data = [("Alice", 30, "Engineering"), ("Bob", 25, "Marketing"), ("Carol", 35, "Engineering")]
df = spark.createDataFrame(data, ["name", "age", "department"])

# From a list of Row objects
from pyspark.sql import Row
data = [Row(name="Alice", age=30), Row(name="Bob", age=25)]
df = spark.createDataFrame(data)

# From a list of dictionaries
data = [{"name": "Alice", "age": 30}, {"name": "Bob", "age": 25}]
df = spark.createDataFrame(data)
```

## From an RDD

Convert an existing RDD to a DataFrame by providing a schema:

```python
rdd = sc.parallelize([("Alice", 30), ("Bob", 25)])

# With column names (types inferred)
df = rdd.toDF(["name", "age"])

# With an explicit schema
from pyspark.sql.types import StructType, StructField, StringType, IntegerType

schema = StructType([
    StructField("name", StringType()),
    StructField("age", IntegerType())
])
df = spark.createDataFrame(rdd, schema)
```

## From SQL

Register a DataFrame as a view, then create new DataFrames from SQL queries:

```python
df.createOrReplaceTempView("events")

# New DataFrame from SQL
active_users = spark.sql("""
    SELECT user_id, COUNT(*) as event_count
    FROM events
    WHERE event_type = 'purchase'
    GROUP BY user_id
""")
```

## Empty DataFrames

Occasionally needed for initializing accumulation patterns:

```python
from pyspark.sql.types import StructType, StructField, StringType, IntegerType

schema = StructType([
    StructField("name", StringType()),
    StructField("age", IntegerType())
])

empty_df = spark.createDataFrame([], schema)
```

## Inspecting a DataFrame

After creating a DataFrame, a few methods help you understand what you have:

```python
df.printSchema()          # Column names, types, nullability
df.show(5)                # First 5 rows, formatted as a table
df.show(5, truncate=False)  # Don't truncate long values
df.columns                # List of column names
df.dtypes                 # List of (column_name, type) tuples
df.count()                # Number of rows (triggers execution)
df.describe().show()      # Summary statistics for numeric columns
```
