# Lab 5: Functional Programming for Spark (Capstone)

**Author:** Kyle Plummer

This is the payoff lab. Everything you've built up — case classes, lambdas, collection methods, SBT projects — comes together into a real Spark workflow. You'll work with **typed Datasets**, which is the part of the Spark API that's genuinely better in Scala than in PySpark.

## Prerequisites

You should have Lab 4 working. We'll either extend that project or create a new one with the same setup. If creating new, your `build.sbt` should be:

```scala
name := "lab5-spark"
scalaVersion := "2.13.18"
libraryDependencies += "org.apache.spark" %% "spark-sql" % "4.0.0"
```

Project structure:

```
lab5-spark/
├── build.sbt
├── employees.csv
├── departments.csv
└── src/main/scala/Main.scala
```

Create both CSV files at the project root.

**`employees.csv`** (note the empty manager_id for some rows — these will be `null`):

```csv
id,name,department_id,salary,manager_id
1,Alice,10,95000,
2,Bob,10,85000,1
3,Carol,20,70000,
4,Dan,20,75000,3
5,Eve,10,105000,1
6,Frank,30,60000,
7,Grace,20,72000,3
8,Henry,10,88000,1
```

**`departments.csv`**:

```csv
department_id,department_name,location
10,Engineering,Boston
20,Sales,New York
30,HR,Chicago
```

---

## Exercise 1: Define Case Classes for Your Data

Open `src/main/scala/Main.scala` and start with the case classes that mirror the CSV columns. Note `manager_id` uses `Option[Int]` because some rows are missing it.

```scala
import org.apache.spark.sql.SparkSession
import org.apache.spark.sql.functions._

case class Employee(
  id: Int,
  name: String,
  department_id: Int,
  salary: Double,
  manager_id: Option[Int]
)

case class Department(
  department_id: Int,
  department_name: String,
  location: String
)

object Main {
  def main(args: Array[String]): Unit = {
    val spark = SparkSession.builder()
      .appName("Lab5")
      .master("local[*]")
      .getOrCreate()

    import spark.implicits._

    // We'll add code here
    
    spark.stop()
  }
}
```

**What to notice:**
- The case classes are defined **outside** the `object Main`. Spark needs to be able to find them at the top level for encoder generation.
- `manager_id: Option[Int]` — by typing it as `Option[Int]` instead of `Int`, we're telling Spark "this field may be missing." When Spark sees a null in the CSV, it will produce `None`; when there's a value, `Some(n)`.
- `Double` for salary, even though our CSV has integer values — Spark and Scala don't care, the conversion is automatic.

---

## Exercise 2: Load CSV into a Typed `Dataset[Employee]`

Inside `main`, after `import spark.implicits._`, add:

```scala
val employees = spark.read
  .option("header", "true")
  .option("inferSchema", "true")
  .csv("employees.csv")
  .as[Employee]

val departments = spark.read
  .option("header", "true")
  .option("inferSchema", "true")
  .csv("departments.csv")
  .as[Department]

employees.show()
departments.show()
```

Run with `sbt run`.

**What to notice:**
- `.as[Employee]` is the key step. It converts a generic `DataFrame` into a typed `Dataset[Employee]`. The compiler will now know that each row is an `Employee` object.
- For `.as[T]` to work, the case class field names and types must match the schema. Spark uses the encoders unlocked by `import spark.implicits._`.
- The empty `manager_id` cells in the CSV become `null` in the DataFrame, but `None` in the typed Dataset (because we declared the field as `Option[Int]`).

You should see both tables print, with `manager_id` showing as `null` for rows where it's empty.

---

## Exercise 3: Type-Safe `filter` and `map`

This is where typed Datasets shine. You can pass lambdas that work on real `Employee` objects, and the compiler checks them.

```scala
// Filter — high earners
val highEarners = employees.filter(e => e.salary > 80000)
println("High earners:")
highEarners.show()

// Map — extract just names and salaries as a tuple
val nameAndSalary = employees.map(e => (e.name, e.salary))
println("Name and salary:")
nameAndSalary.show()
```

**What to notice:**
- `e => e.salary > 80000` operates on a real `Employee` object — autocomplete works in Metals/IDE, typos are compile-time errors.
- Compare to the DataFrame version: `df.filter($"salary" > 80000)` — same result, but the column name is just a string. If you typo it, you only find out at runtime.
- The `map` produces a `Dataset[(String, Double)]` — automatically inferred from the lambda's return type.
- This is the type safety advantage of Scala Spark over PySpark.

---

## Exercise 4: Handling `Option` (Nullable Data)

The `manager_id` field is an `Option[Int]`. Let's use it.

```scala
// Employees who have a manager
val withManager = employees.filter(e => e.manager_id.isDefined)
println("Employees with a manager:")
withManager.show()

// Employees who don't have a manager (the bosses)
val noManager = employees.filter(e => e.manager_id.isEmpty)
println("Top-level employees (no manager):")
noManager.show()

// Extract manager IDs, ignoring missing ones
val managerIds = employees.flatMap(e => e.manager_id)
println("All referenced manager IDs:")
managerIds.show()
```

**What to notice:**
- `e.manager_id.isDefined` returns `true` for `Some(n)` and `false` for `None`. `isEmpty` is the inverse.
- `flatMap(e => e.manager_id)` is a clever idiom: `Option` is treated as a 0-or-1 element collection. `Some(3)` contributes `3` to the output; `None` contributes nothing. This neatly drops the missing values.
- This is the "no-null" pattern in action — you literally cannot accidentally call `.toString` or do arithmetic on a missing manager_id without acknowledging it might be absent.

---

## Exercise 5: Group and Aggregate

Now let's do some aggregation. We'll use the DataFrame-style API since it's the most common pattern.

```scala
// Average salary by department_id
println("Average salary by department:")
employees
  .groupBy($"department_id")
  .agg(
    avg($"salary").alias("avg_salary"),
    count("*").alias("headcount")
  )
  .show()

// Total payroll
println("Total payroll:")
employees.agg(sum($"salary").alias("total_payroll")).show()
```

**What to notice:**
- `.groupBy` and `.agg` work on Datasets just like on DataFrames — typed Datasets are a superset of DataFrames.
- `avg`, `count`, `sum` come from `org.apache.spark.sql.functions._` (we imported it at the top).
- `count("*")` counts all rows; `count($"col")` counts non-null values of a column.
- `.alias("avg_salary")` renames the resulting column. Without it, you'd get something like `avg(salary)`.

---

## Exercise 6: Join Two Datasets

Combine `employees` and `departments` to enrich the employee data with department names.

```scala
val enriched = employees.join(departments, "department_id")

println("Employees with department info:")
enriched.show()
```

**What to notice:**
- `.join(departments, "department_id")` joins on a shared column name. Spark figures out the rest.
- The result is a `DataFrame` — joins lose the typed-Dataset shape because the result has columns from both case classes. (You'd need to define a third case class to get a typed result back.)
- Default join type is `inner`. For left/right/outer, pass a third argument: `.join(departments, Seq("department_id"), "left")`.

Now combine the join with an aggregation:

```scala
println("Average salary by department name:")
enriched
  .groupBy($"department_name")
  .agg(avg($"salary").alias("avg_salary"))
  .orderBy($"avg_salary".desc)
  .show()
```

**What to notice:**
- `.orderBy($"avg_salary".desc)` sorts by the aggregated column, descending.
- This is the kind of transformation chain you'll write all the time: filter → group → aggregate → sort.

---

## Exercise 7: Write Results Out

Spark wouldn't be useful if you couldn't save anything. Let's write the joined data to disk.

```scala
enriched
  .write
  .mode("overwrite")
  .option("header", "true")
  .csv("output/enriched_employees")
```

Run, then check the `output/enriched_employees/` folder in your project root.

**What to notice:**
- `.mode("overwrite")` — replace the directory if it already exists. Other options: `"append"`, `"ignore"`, `"error"` (default).
- The output is a **directory**, not a single file. Spark writes one file per partition. For local data this small, you'll see one CSV file plus some metadata files (`_SUCCESS`, etc.).
- For production, Parquet is preferred over CSV: `.parquet("output/enriched_employees")`. It's smaller, faster, and preserves types.

---

## Capstone Challenge: Department Salary Report

Combine everything you've learned. Produce a report showing, for each department:

- Department name
- Location
- Headcount
- Average salary
- Maximum salary
- Number of employees with no manager (top-level employees)

Sort the report by average salary, descending. Print it and write it to a CSV.

**Hints:**
- Start by joining `employees` and `departments`.
- `.groupBy($"department_name", $"location")` — you can group by multiple columns.
- For "no-manager count," you'll need a conditional count. Try: `sum(when($"manager_id".isNull, 1).otherwise(0)).alias("no_manager_count")`.
- `when` and `otherwise` come from `org.apache.spark.sql.functions._` and let you build conditional column expressions.
- Use `max($"salary")` for max salary.

**Expected output (something like):**

```
+---------------+--------+---------+----------+----------+----------------+
|department_name|location|headcount|avg_salary|max_salary|no_manager_count|
+---------------+--------+---------+----------+----------+----------------+
|    Engineering|  Boston|        4|   93250.0|  105000.0|               1|
|          Sales|New York|        3|   72333.33|   75000.0|               1|
|             HR| Chicago|        1|   60000.0|   60000.0|               1|
+---------------+--------+---------+----------+----------+----------------+
```

(Exact decimal formatting may vary.)

If you finish this and the output looks right, you've written a complete Scala Spark pipeline using typed Datasets, lambdas, Options, joins, and aggregations. This is the shape of real Spark engineering work.