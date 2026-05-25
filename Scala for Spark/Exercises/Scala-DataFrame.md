# Spark DataFrame API in Scala

You've used the Spark DataFrame API in PySpark. Now you'll do the same kinds of transformations, but in Scala. The API is nearly identical — what changes is the syntax.

This lab gives you the setup code outright. The exercises themselves provide hints (function names, syntax patterns) but not full solutions — you'll have to write those yourself.

## Setup

### Create the Project from a Template

From wherever you want the project to live, run:

```bash
sbt new scala/scala-seed.g8
```

When prompted for a project name, enter something like `dataframe-lab`. SBT will scaffold a standard project structure for you.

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
    name := "dataframe-lab",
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
import org.apache.spark.sql.functions._

object Main {
  def main(args: Array[String]): Unit = {
    val spark = SparkSession.builder()
      .appName("DataFrameLab")
      .master("local[*]")
      .getOrCreate()

    spark.sparkContext.setLogLevel("WARN")
    import spark.implicits._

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

### Scala-Specific Syntax to Know

A quick reference for things that differ from PySpark:

- **Column references:** `$"column_name"` (requires `import spark.implicits._`)
- **Equality in filters:** `===` (not `==`)
- **Inequality:** `=!=`
- **Logical AND / OR:** `&&` and `||`
- **Aliasing:** `.alias("new_name")` or `.as("new_name")`
- **Aggregation functions** (`sum`, `avg`, `count`, `max`, `min`, `when`): live in `org.apache.spark.sql.functions._` — already imported above

Example syntax pattern:

```scala
df.filter($"age" > 21 && $"status" === "active")
  .select($"name", $"age".alias("years"))
```

---

## Exercise 1: Load and Inspect

Read both CSVs into DataFrames. Print the schema and show the first few rows of each.

**Hints:**
- `spark.read.option(...).option(...).csv(path)`
- Need both `"header"` and `"inferSchema"` options set to `"true"`
- `.printSchema()` and `.show()` for inspection

**Expected output:** schemas with proper types (Int for IDs and salary, String for names/locations), and the first 10 employee rows / 3 department rows.

---

## Exercise 2: Simple Filter

Find all employees in the Engineering department (department_id = 10).

**Hints:**
- `.filter(...)` with a column comparison
- Remember `===` for equality, not `==`

**Expected output:** 4 rows — Alice, Bob, Eve, Henry.

---

## Exercise 3: Projection

From the employees DataFrame, return just the `name` and `salary` columns.

**Hints:**
- `.select($"col1", $"col2")`
- Show the result

**Expected output:** 10 rows, 2 columns.

---

## Exercise 4: Filter + Sort

Find employees earning more than 80,000, sorted by salary descending.

**Hints:**
- Chain `.filter(...)` and `.orderBy(...)`
- For descending order: `$"salary".desc`

**Expected output:** 5 rows in this order: Eve (105000), Alice (95000), Jack (91000), Henry (88000), Bob (85000).

---

## Exercise 5: Aggregation

For each `department_id`, compute headcount, average salary, and max salary.

**Hints:**
- `.groupBy($"department_id")` followed by `.agg(...)`
- Inside `.agg(...)`: `count("*")`, `avg($"salary")`, `max($"salary")`
- Use `.alias("...")` to give the resulting columns sensible names

**Expected output:** 3 rows (one per department) with named columns for headcount, avg_salary, max_salary.

---

## Exercise 6: Join

Join employees with departments to enrich each employee row with department name and location.

**Hints:**
- `.join(otherDf, "join_column")` — when the column has the same name in both, this is the simplest form
- Default join type is inner — that's what you want here

**Expected output:** 10 rows, with all original employee columns plus `department_name` and `location`.

---

## Exercise 7: Conditional Logic

Add a new column `salary_band` to the employees DataFrame:
- "high" if salary > 90,000
- "medium" if salary is 70,000-90,000 (inclusive)
- "low" if salary < 70,000

**Hints:**
- `.withColumn("new_col", expression)`
- Use `when(condition, value).when(condition, value).otherwise(value)` to build a chained conditional
- `when` and `otherwise` come from `org.apache.spark.sql.functions._` (already imported)

Example pattern:
```scala
when($"col" > X, "labelA")
  .when($"col" > Y, "labelB")
  .otherwise("labelC")
```

**Expected output:** 10 rows with the original columns plus `salary_band`. Frank (60000) and Ivy (65000) should be "low"; Alice (95000), Eve (105000), and Jack (91000) should be "high"; the rest medium.

---

## Exercise 8: Combined Operation

Build the final report. For each department name, show:
- Total headcount
- Average salary
- Number of "high" salary employees (using the band logic from Exercise 7)

Sort the result by average salary descending.

**Hints:**
- Start by joining employees and departments (Exercise 6).
- Add the salary band column (Exercise 7).
- Group by `department_name` and aggregate.
- For "high salary count," use `sum(when($"salary_band" === "high", 1).otherwise(0))` — this is a common pattern for conditional counting.
- End with `.orderBy($"avg_salary".desc)`.

**Expected output:** 3 rows (Engineering, Sales, HR) ordered by avg salary descending. Engineering should have the highest average and the most "high" salary employees.

---

## Wrap-Up

This is the same kind of work you did in PySpark — the operations, the order, the mental model are all identical. The differences are purely syntactic: `$"col"` instead of `df.col`, `===` instead of `==`, and `import spark.implicits._` for the column reference syntax.

When you do the SQL version of this lab next, you'll get the same answers using a completely different style.