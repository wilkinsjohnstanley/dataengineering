# Exercise 1: Employees

A guided walkthrough of the core DataFrame and Spark SQL operations.

We'll build a small analysis pipeline using the DataFrame API, then re-do the same analysis as a single SQL query to see they produce identical results.

---

## Setup

### Environment

Before anything else, make sure you're in a Python 3.11 virtual environment with PySpark installed.

```bash
# Create the venv (one-time)
python3.11 -m venv .venv

# Activate it
# macOS / Linux:
source .venv/bin/activate
# Windows (cmd):
.venv\Scripts\activate.bat
```

Once activated, install PySpark if you haven't:

```bash
pip install pyspark
```

### SparkSession

Now start a SparkSession. If you're on Windows, the `os.environ` lines below tell Spark which Python interpreter to use — without them, Spark may fail to find the right Python.

```python
import os
import sys
from pyspark.sql import SparkSession
from pyspark.sql.functions import col, when, count, avg, max as spark_max

# Spark needs to know which Python to use on Windows
os.environ["PYSPARK_PYTHON"] = sys.executable
os.environ["PYSPARK_DRIVER_PYTHON"] = sys.executable

spark = SparkSession.builder.appName("EmployeesExercise").getOrCreate()
```

> Note: we alias `max` as `spark_max` to avoid clashing with Python's built-in `max`. The Windows `os.environ` lines are harmless on macOS/Linux, so it's safe to leave them in regardless of platform.

---

## Step 1: Create the DataFrames

We'll build two small DataFrames from inline Python data — one for employees, one for departments. We'll also register both as temp views right away so they're ready for our SQL query later.

```python
employees_data = [
    (1, "Alice",   10, 95000, 2019),
    (2, "Bob",     20, 62000, 2021),
    (3, "Carol",   10, 110000, 2017),
    (4, "Dan",     30, 78000, 2020),
    (5, "Eve",     20, 71000, 2022),
    (6, "Frank",   10, 85000, 2023),
    (7, "Grace",   30, 105000, 2018),
    (8, "Heidi",   20, 58000, 2024),
    (9, "Ivan",    30, 92000, 2021),
    (10, "Judy",   10, 130000, 2015),
]

employees = spark.createDataFrame(
    employees_data,
    ["id", "name", "dept_id", "salary", "hire_year"]
)

departments_data = [
    (10, "Engineering", "NYC"),
    (20, "Marketing",   "Chicago"),
    (30, "Sales",       "Austin"),
]

departments = spark.createDataFrame(
    departments_data,
    ["dept_id", "dept_name", "location"]
)

# Register both as temp views for later SQL use
employees.createOrReplaceTempView("employees")
departments.createOrReplaceTempView("departments")
```

> Notice we passed plain Python tuples and a list of column names. Spark inferred the types from the values.

---

## Step 2: Inspect

Quickly look at what we have.

```python
employees.printSchema()
employees.show()
employees.count()

departments.printSchema()
departments.show()
```

> `printSchema()` shows you the column names and inferred types. `show()` gives you the first 20 rows by default. `count()` triggers actual execution — until now, nothing had really run.

---

## Step 3: Select and filter

Pick a few columns and narrow down to a subset of rows. Let's find employees making over $80,000 who were hired in 2018 or later.

```python
employees.select("name", "dept_id", "salary", "hire_year") \
    .filter((col("salary") > 80000) & (col("hire_year") >= 2018)) \
    .show()
```

> Use `&` for AND (not Python's `and`), and wrap each condition in parentheses. This trips people up constantly.

---

## Step 4: Add a derived column

Use `withColumn` and `when().otherwise()` to add a `salary_band` column.

```python
employees.withColumn(
    "salary_band",
    when(col("salary") < 70000, "junior")
    .when(col("salary") < 100000, "mid")
    .otherwise("senior")
).show()
```

> `when().when().otherwise()` is Spark's CASE WHEN. Each `when` is checked in order; `otherwise` is the fallback.

---

## Step 5: Join

Join `employees` with `departments` on `dept_id` so we can see the department name and location for each employee.

```python
joined = employees.join(departments, "dept_id")
joined.show()
```

> Because both DataFrames have a column called `dept_id`, we can pass the column name as a string. Spark figures out the join condition and gives us a single `dept_id` column in the result. Default is an inner join — only rows with a match on both sides.

---

## Step 6: Aggregate

Now group by department and compute some stats.

```python
joined.groupBy("dept_name").agg(
    count("*").alias("headcount"),
    avg("salary").alias("avg_salary"),
    spark_max("salary").alias("max_salary")
).show()
```

> `groupBy` collapses rows that share a value; `agg` computes summary functions across each group. Always use `.alias()` — without it, your column names are things like `avg(salary)`, which are painful to reference downstream.

---

## Step 7: Sort

Order the results by average salary, highest first.

```python
joined.groupBy("dept_name").agg(
    count("*").alias("headcount"),
    avg("salary").alias("avg_salary"),
    spark_max("salary").alias("max_salary")
).orderBy(col("avg_salary").desc()).show()
```

> We chained `orderBy` onto the previous step. This is the idiomatic PySpark style — build up a pipeline as one fluent expression.

---

## Step 8: Same query in SQL

Now let's do the work of Steps 5–7 as a single SQL query. We registered the temp views back in Step 1, so they're ready to query.

```python
spark.sql("""
    SELECT
        d.dept_name,
        COUNT(*) AS headcount,
        AVG(e.salary) AS avg_salary,
        MAX(e.salary) AS max_salary
    FROM employees e
    JOIN departments d
      ON e.dept_id = d.dept_id
    GROUP BY d.dept_name
    ORDER BY avg_salary DESC
""").show()
```

> Compare this output to the result from Step 7. They should be identical — same numbers, same order. That's because both went through the same Catalyst optimizer and produced the same execution plan.

**Discussion:** Which version do you find more readable? When might you prefer one over the other?

---

## What we covered

- Creating DataFrames from Python data
- Inspecting schema and contents
- `select` and `filter` with combined conditions
- `withColumn` with `when().otherwise()` for derived columns
- Joining two DataFrames on a shared key
- `groupBy` + `agg` with multiple aggregate functions and `.alias()`
- Sorting with `orderBy`
- Registering temp views and writing the equivalent query in SQL