# Aggregations

Aggregations compute summary values across groups of rows — totals, averages, counts, minimums, maximums. In Spark, aggregations typically use `groupBy` followed by `agg`, and Spark handles the distributed execution automatically.

## Basic groupBy

```python
from pyspark.sql.functions import sum, avg, count, min, max

# Single aggregation
df.groupBy("department").count().show()

# Multiple aggregations
df.groupBy("department").agg(
    sum("salary").alias("total_salary"),
    avg("salary").alias("avg_salary"),
    count("*").alias("headcount"),
    min("salary").alias("min_salary"),
    max("salary").alias("max_salary")
).show()
```

The `alias()` call names the output column. Without it, Spark generates names like `sum(salary)`, which are cumbersome to reference downstream.

## Group By Multiple Columns

```python
df.groupBy("department", "location").agg(
    count("*").alias("headcount"),
    avg("salary").alias("avg_salary")
).show()
```

## Built-in Aggregate Functions

Spark provides a wide set of aggregate functions in `pyspark.sql.functions`:

| Function | Description |
|---|---|
| `count("*")` or `count(col)` | Count rows (including or excluding nulls) |
| `countDistinct(col)` | Count unique values |
| `sum(col)` | Sum |
| `avg(col)` / `mean(col)` | Average |
| `min(col)` / `max(col)` | Minimum / Maximum |
| `first(col)` / `last(col)` | First / Last value in the group |
| `collect_list(col)` | Collect all values into an array (with duplicates) |
| `collect_set(col)` | Collect unique values into an array |
| `stddev(col)` | Standard deviation |
| `variance(col)` | Variance |
| `approx_count_distinct(col)` | Approximate distinct count (faster, uses HyperLogLog) |

```python
from pyspark.sql.functions import countDistinct, collect_list, approx_count_distinct

df.groupBy("department").agg(
    countDistinct("location").alias("num_locations"),
    collect_list("name").alias("employee_names"),
    approx_count_distinct("customer_id").alias("approx_customers")
).show(truncate=False)
```

## Aggregating Without groupBy

To aggregate across the entire DataFrame (no grouping):

```python
df.agg(
    count("*").alias("total_rows"),
    sum("revenue").alias("total_revenue"),
    avg("revenue").alias("avg_revenue")
).show()
```

This returns a single row with the global aggregates.

## Conditional Aggregation

Use `when` inside aggregate functions to count or sum conditionally:

```python
from pyspark.sql.functions import when, sum as _sum, count

df.groupBy("department").agg(
    count("*").alias("total"),
    count(when(col("status") == "active", 1)).alias("active_count"),
    _sum(when(col("region") == "West", col("revenue")).otherwise(0)).alias("west_revenue")
).show()
```

This is the Spark equivalent of SQL's `COUNT(CASE WHEN ... END)` or `SUM(CASE WHEN ... END)`.

## Pivot Tables

Pivot turns row values into columns — like a SQL PIVOT or an Excel pivot table:

```python
# Before pivot: rows with (department, quarter, revenue)
# After pivot: one row per department, with columns for each quarter

df.groupBy("department").pivot("quarter").agg(
    sum("revenue")
).show()
```

Output:

```
+------------+------+------+------+------+
| department |   Q1 |   Q2 |   Q3 |   Q4 |
+------------+------+------+------+------+
| Engineering| 50000| 55000| 60000| 58000|
| Marketing  | 30000| 35000| 32000| 40000|
+------------+------+------+------+------+
```

For performance on large datasets, specify the pivot values explicitly:

```python
df.groupBy("department").pivot("quarter", ["Q1", "Q2", "Q3", "Q4"]).agg(
    sum("revenue")
)
```

Without the explicit list, Spark has to scan the data first to discover all distinct values — an extra pass over the data.

## How Spark Executes Aggregations

Aggregations happen in two phases:

1. **Partial aggregation** — Each partition computes local aggregates independently. If a partition has 1,000 rows for department "Engineering", it reduces them to a single partial result locally.
2. **Final aggregation** — Partial results are shuffled by the group key and combined into final results.

```
Partition 1: Eng→50k, Mktg→30k  ─┐
Partition 2: Eng→55k, Sales→20k  ─┼─ Shuffle by key ─→ Eng: [50k,55k,60k] → 165k
Partition 3: Eng→60k, Mktg→35k  ─┘                    Mktg: [30k,35k]    → 65k
                                                        Sales: [20k]       → 20k
```

This two-phase approach minimizes data movement. The partial aggregation significantly reduces the amount of data that crosses the network during the shuffle.

## SQL Equivalent

Every DataFrame aggregation can be expressed as SQL:

```python
df.createOrReplaceTempView("sales")

spark.sql("""
    SELECT 
        department,
        COUNT(*) AS headcount,
        SUM(salary) AS total_salary,
        AVG(salary) AS avg_salary
    FROM sales
    GROUP BY department
    HAVING COUNT(*) > 10
    ORDER BY total_salary DESC
""").show()
```

The DataFrame API and SQL API produce the same execution plan — use whichever you find more readable for the task at hand.

## Window Functions (Brief Preview)

Window functions compute aggregates **without collapsing rows** — they add a new column to each row based on a window of related rows:

```python
from pyspark.sql.window import Window
from pyspark.sql.functions import row_number, rank, dense_rank, lag, lead

window = Window.partitionBy("department").orderBy(col("salary").desc())

df.withColumn("rank", rank().over(window)) \
  .withColumn("dept_max", max("salary").over(Window.partitionBy("department"))) \
  .show()
```

Window functions are powerful for ranking, running totals, and comparing each row to its group — without the data loss that comes with `groupBy`.
