# Spark SQL in Scala

You've used Spark SQL before. Now you'll do the same kinds of queries from a Scala application — registering DataFrames as temporary views and querying them with `spark.sql(...)`.

This lab gives you the setup code outright. The exercises themselves provide hints (function names, SQL patterns) but not full solutions — you'll need to write those yourself.

## Setup

### Create the Project from a Template

From wherever you want the project to live, run:

```bash
sbt new scala/scala-seed.g8
```

When prompted for a project name, enter something like `spark-sql-lab`. SBT will scaffold a standard project structure for you.

`cd` into the new folder.

### Update `build.sbt`

The generated `build.sbt` uses an older Scala version and doesn't include Spark. Open it and add the Spark dependency, and update the Scala version to match:

```scala
import Dependencies._

ThisBuild / scalaVersion     := "2.13.18"
ThisBuild / version          := "0.1.0-SNAPSHOT"
ThisBuild / organization     := "com.example"
ThisBuild / organizationName := "example"

lazy val root = (project in file("."))
  .settings(
    name := "spark-sql-lab",
    libraryDependencies += munit % Test,
    libraryDependencies += "org.apache.spark" %% "spark-sql" % "4.0.0"
  )
```

Note the comma at the end of the `munit` line — `.settings(...)` takes a comma-separated list.

### Update the Main File

The template generates `src/main/scala/example/Hello.scala` with sample code. Replace its contents with:

```scala
package example

import org.apache.spark.sql.SparkSession

object Main {
  def main(args: Array[String]): Unit = {
    val spark = SparkSession.builder()
      .appName("SparkSqlLab")
      .master("local[*]")
      .getOrCreate()

    spark.sparkContext.setLogLevel("WARN")

    // Exercises go here

    spark.stop()
  }
}
```

You can rename the file to `Main.scala` to match, or leave it as-is — the filename doesn't matter as long as the object name does.

To run:

```bash
sbt "runMain example.Main"
```

(Or just `sbt run` if `Main` is the only main method in the project.)

### Data Generation

Create the two CSV files at the project root.

**`employees.csv`:**

```csv
id,name,department_id,salary
1,Alice,10,95000
2,Bob,10,85000
3,Carol,20,70000
4,Dan,20,75000
5,Eve,10,105000
6,Frank,30,60000
7,Grace,20,72000
8,Henry,10,88000
9,Ivy,30,65000
10,Jack,20,91000
```

**`departments.csv`:**

```csv
department_id,department_name,location
10,Engineering,Boston
20,Sales,New York
30,HR,Chicago
```

### Spark SQL in Scala — Quick Reference

The pattern is always the same:

1. Read data into DataFrames.
2. Register each DataFrame as a temp view: `df.createOrReplaceTempView("name")`.
3. Query with `spark.sql("SELECT ...")` — returns a DataFrame.
4. `.show()` to print results.

Example:

```scala
val df = spark.read.option("header", "true").csv("data.csv")
df.createOrReplaceTempView("my_table")

val result = spark.sql("SELECT * FROM my_table WHERE col > 5")
result.show()
```

For multi-line SQL, use Scala's triple-quoted strings:

```scala
val result = spark.sql("""
  SELECT col1, col2
  FROM my_table
  WHERE col3 > 5
""")
```

The SQL itself is standard ANSI SQL with Spark extensions — same as what you've used before.

---

## Exercise 1: Load and Register

Read both CSVs into DataFrames, then register each as a temporary view (e.g., `employees` and `departments`). Print the schema of each and show the first few rows by querying the views with `SELECT *`.

**Hints:**
- `spark.read.option(...).option(...).csv(path)` — need both `"header"` and `"inferSchema"` set to `"true"`
- `df.createOrReplaceTempView("view_name")`
- `spark.sql("SELECT * FROM employees").show()`
- `df.printSchema()` still works for inspecting types

**Expected output:** schemas with proper types (Int for IDs and salary, String for names/locations), and 10 employee rows / 3 department rows printed.

---

## Exercise 2: Simple Filter

Find all employees in the Engineering department (department_id = 10).

**Hints:**
- Standard SQL `WHERE` clause
- `spark.sql("SELECT * FROM employees WHERE ...")`

**Expected output:** 4 rows — Alice, Bob, Eve, Henry.

---

## Exercise 3: Projection

From the employees view, return just the `name` and `salary` columns.

**Hints:**
- `SELECT col1, col2 FROM ...`

**Expected output:** 10 rows, 2 columns.

---

## Exercise 4: Filter + Sort

Find employees earning more than 80,000, sorted by salary descending.

**Hints:**
- `WHERE` clause for the filter
- `ORDER BY salary DESC` for the sort

**Expected output:** 5 rows in this order: Eve (105000), Alice (95000), Jack (91000), Henry (88000), Bob (85000).

---

## Exercise 5: Aggregation

For each `department_id`, compute headcount, average salary, and max salary.

**Hints:**
- `GROUP BY department_id`
- Aggregate functions: `COUNT(*)`, `AVG(salary)`, `MAX(salary)`
- Use `AS` to give aggregated columns sensible aliases

**Expected output:** 3 rows (one per department) with named columns for headcount, avg_salary, max_salary.

---

## Exercise 6: Join

Join employees with departments to enrich each employee row with department name and location.

**Hints:**
- `JOIN ... ON ...` syntax
- Default `JOIN` is `INNER JOIN` — that's what you want here
- You may need to use table aliases (`employees e JOIN departments d ON e.department_id = d.department_id`)

**Expected output:** 10 rows, with all original employee columns plus `department_name` and `location`.

---

## Exercise 7: Conditional Logic

Add a column `salary_band` to a result set based on each employee's salary:
- "high" if salary > 90,000
- "medium" if salary is 70,000-90,000 (inclusive)
- "low" if salary < 70,000

**Hints:**
- Use a `CASE WHEN ... THEN ... ELSE ... END` expression
- Place it in the `SELECT` clause, with an `AS salary_band` alias

Example pattern:
```sql
SELECT
  name,
  salary,
  CASE
    WHEN col > X THEN 'labelA'
    WHEN col > Y THEN 'labelB'
    ELSE 'labelC'
  END AS new_col
FROM employees
```

**Expected output:** 10 rows with name, salary, and the new salary_band column. Frank (60000) and Ivy (65000) should be "low"; Alice (95000), Eve (105000), and Jack (91000) should be "high"; the rest medium.

---

## Exercise 8: Combined Operation

Build the final report. For each department name, show:
- Total headcount
- Average salary
- Number of "high" salary employees

Sort the result by average salary descending.

**Hints:**
- Join `employees` and `departments`.
- Group by `department_name`.
- For "high salary count," use `SUM(CASE WHEN salary > 90000 THEN 1 ELSE 0 END)` — a common SQL pattern for conditional counting.
- End with `ORDER BY avg_salary DESC`.
- This is a multi-line query; use triple-quoted strings to keep it readable.

**Expected output:** 3 rows (Engineering, Sales, HR) ordered by avg salary descending. Engineering should have the highest average and the most "high" salary employees.

---

## Wrap-Up

The SQL itself is the same SQL you've been writing all along — the only Scala-specific parts are calling `spark.sql(...)` and registering DataFrames as views first. Everything inside the query string is standard SQL.

Compare this to the DataFrame API version of the same exercises. Notice where SQL feels more natural (joins and aggregations often read better in SQL) versus where the DataFrame API wins (programmatic chaining, type-safe column references, easier to compose dynamically).