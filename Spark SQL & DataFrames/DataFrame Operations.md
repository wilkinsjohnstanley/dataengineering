# DataFrame Operations

DataFrame operations are the core of everyday PySpark work. These are the transformations we use to filter, reshape, join, and derive new data. All DataFrame operations are **lazy** — they build a plan that executes only when an action is triggered.

## Selecting Columns

```python
from pyspark.sql.functions import col

# Select specific columns
df.select("name", "age")
df.select(col("name"), col("age"))

# Rename on select
df.select(col("name").alias("full_name"), col("age"))

# Select all columns
df.select("*")

# Select with expressions
df.selectExpr("name", "age", "age * 12 as age_months")
```

## Filtering Rows

```python
# Single condition
df.filter(col("age") > 30)
df.filter(df.age > 30)       # Equivalent
df.where(col("age") > 30)    # where() is an alias for filter()

# Multiple conditions
df.filter((col("age") > 30) & (col("department") == "Engineering"))
df.filter((col("age") > 30) | (col("department") == "Marketing"))

# Negation
df.filter(~(col("status") == "inactive"))

# String operations
df.filter(col("name").startswith("A"))
df.filter(col("name").contains("Corp"))
df.filter(col("name").like("%Inc%"))

# Null handling
df.filter(col("email").isNotNull())
df.filter(col("email").isNull())

# In list
df.filter(col("department").isin("Engineering", "Marketing", "Sales"))

# Between
df.filter(col("age").between(25, 35))
```

**Important:** Use `&` and `|` for AND/OR (not Python's `and`/`or`), and always wrap each condition in parentheses.

## Adding and Modifying Columns

```python
from pyspark.sql.functions import lit, when, concat, upper

# Add a new column
df.withColumn("country", lit("US"))

# Derived column
df.withColumn("age_months", col("age") * 12)

# Conditional column
df.withColumn("age_group", when(col("age") < 30, "young")
                           .when(col("age") < 50, "mid")
                           .otherwise("senior"))

# Transform an existing column (overwrites)
df.withColumn("name", upper(col("name")))

# Concatenate columns
df.withColumn("full_name", concat(col("first_name"), lit(" "), col("last_name")))
```

## Renaming Columns

```python
# Rename a single column
df.withColumnRenamed("name", "full_name")

# Rename multiple — chain calls
df.withColumnRenamed("name", "full_name") \
  .withColumnRenamed("dept", "department")

# Using alias in select (often cleaner for multiple renames)
df.select(
    col("name").alias("full_name"),
    col("dept").alias("department"),
    col("age")
)
```

## Dropping Columns

```python
# Drop one column
df.drop("temp_column")

# Drop multiple
df.drop("temp1", "temp2", "temp3")
```

## Sorting

```python
from pyspark.sql.functions import asc, desc

# Ascending (default)
df.orderBy("age")
df.orderBy(col("age").asc())

# Descending
df.orderBy(col("age").desc())

# Multiple columns
df.orderBy(col("department").asc(), col("age").desc())

# sort() is an alias for orderBy()
df.sort("age")
```

## Removing Duplicates

```python
# Remove fully duplicate rows
df.distinct()

# Remove duplicates based on specific columns
df.dropDuplicates(["email"])
df.dropDuplicates(["first_name", "last_name"])
```

## Joins

Joins combine two DataFrames based on matching column values.

```python
# Inner join (default) — only matching rows from both sides
result = orders.join(customers, orders.customer_id == customers.id)

# Or if the column name is the same in both DataFrames
result = orders.join(customers, "customer_id")

# Left outer join — all rows from left, matching from right (nulls where no match)
result = orders.join(customers, "customer_id", "left")

# Right outer join
result = orders.join(customers, "customer_id", "right")

# Full outer join — all rows from both sides
result = orders.join(customers, "customer_id", "outer")

# Left anti join — rows from left that have NO match in right
result = orders.join(customers, "customer_id", "left_anti")

# Left semi join — rows from left that have a match in right (no right columns included)
result = orders.join(customers, "customer_id", "left_semi")

# Cross join — every row paired with every other row (use with caution)
result = df1.crossJoin(df2)
```

### Join with Different Column Names

```python
result = orders.join(
    customers,
    orders.cust_id == customers.customer_id,
    "inner"
)
```

### Handling Ambiguous Column Names

After a join, if both DataFrames have a column with the same name (other than the join key), you get ambiguous references:

```python
# Use aliases to disambiguate
from pyspark.sql.functions import col

o = orders.alias("o")
c = customers.alias("c")

result = o.join(c, col("o.customer_id") == col("c.customer_id")) \
          .select(col("o.customer_id"), col("o.amount"), col("c.name"))
```

### Broadcast Joins

When one side of a join is small, broadcast it to avoid a shuffle:

```python
from pyspark.sql.functions import broadcast

# Broadcast the small DataFrame — sent to all executors
result = large_df.join(broadcast(small_df), "key")
```

Spark auto-broadcasts DataFrames smaller than `spark.sql.autoBroadcastJoinThreshold` (default 10MB).

## Union

Stack two DataFrames with the same schema:

```python
# By position (column order must match)
combined = df1.union(df2)

# By name (safer — matches on column names, not position)
combined = df1.unionByName(df2)

# Allow missing columns (fills with null)
combined = df1.unionByName(df2, allowMissingColumns=True)
```

## Handling Nulls

```python
# Drop rows with any null
df.dropna()

# Drop rows where specific columns are null
df.dropna(subset=["email", "phone"])

# Fill nulls with a value
df.fillna(0)                           # All numeric columns
df.fillna({"age": 0, "name": "Unknown"})  # Column-specific

# Replace values
df.replace("N/A", None)
df.replace({"old_value": "new_value"}, subset=["column_name"])
```

## Chaining Operations

DataFrame operations are designed to be chained into readable pipelines:

```python
result = (
    spark.read.parquet("data/transactions.parquet")
    .filter(col("year") == 2024)
    .filter(col("status") == "completed")
    .join(broadcast(customers), "customer_id")
    .select("customer_id", "name", "amount", "category")
    .withColumn("amount_usd", col("amount") * col("exchange_rate"))
    .groupBy("category")
    .agg(sum("amount_usd").alias("total"))
    .orderBy(col("total").desc())
)

result.show()
```

Each method returns a new DataFrame, so they chain naturally. This style is idiomatic PySpark.
