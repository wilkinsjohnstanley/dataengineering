# Lab 4: SBT + Spark Setup

**Author:** Kyle Plummer

In this lab you'll leave behind single-file `scalac`/`scala` and set up a real Scala project with SBT. You'll add Spark as a dependency, write a small Spark program, and run a few queries against a CSV file.

This is the lab where everything starts to look like real-world Scala for Spark work.

## Prerequisites

Before starting, verify you have:

```bash
scala -version    # should be 2.13.18
sbt --version     # any recent 1.x version is fine
java -version     # 17 or 21
```

If any of these fail, refer to the install reference doc.

---

## Exercise 1: Create the Project Structure

SBT projects follow a standard layout. Create the following folders and files manually (or you can use `mkdir -p` if you're on a Unix shell):

```
my-spark-job/
├── build.sbt
└── src/
    └── main/
        └── scala/
            └── Main.scala
```

You can create this on Windows (PowerShell):

```powershell
mkdir my-spark-job\src\main\scala
cd my-spark-job
ni build.sbt
ni src\main\scala\Main.scala
```

On Mac/Linux:

```bash
mkdir -p my-spark-job/src/main/scala
cd my-spark-job
touch build.sbt src/main/scala/Main.scala
```

**What to notice:**
- `build.sbt` lives at the project root and describes the project (name, Scala version, dependencies).
- Source files live under `src/main/scala/`. This convention is inherited from Maven and is non-negotiable.
- Test files would go under `src/test/scala/` (we won't use that today).

---

## Exercise 2: Write `build.sbt`

Open `build.sbt` and add:

```scala
name := "my-spark-job"

scalaVersion := "2.13.18"

libraryDependencies += "org.apache.spark" %% "spark-sql" % "4.0.0"
```

**What to notice:**
- `name := "..."` — the project name. The `:=` is sbt's assignment operator (not regular Scala).
- `scalaVersion := "2.13.18"` — pins the Scala version. Critical for Spark compatibility.
- `libraryDependencies += "..."` — adds a dependency. The `+=` appends to the existing list.
- `"org.apache.spark" %% "spark-sql" % "4.0.0"` — the dependency in three parts:
  - `"org.apache.spark"` — the organization (groupId in Maven terms)
  - `%%` — special operator that automatically appends the Scala version (so this becomes `spark-sql_2.13`)
  - `"spark-sql"` — the artifact name
  - `% "4.0.0"` — the version

The `%%` is important. If you used a single `%`, you'd have to write `"spark-sql_2.13"` yourself. Always use `%%` for Scala libraries.

---

## Exercise 3: Write a Minimal Spark Program

Open `src/main/scala/Main.scala` and add:

```scala
import org.apache.spark.sql.SparkSession

object Main {
  def main(args: Array[String]): Unit = {
    val spark = SparkSession.builder()
      .appName("MySparkJob")
      .master("local[*]")
      .getOrCreate()

    import spark.implicits._

    val data = Seq(
      ("Alice", 30),
      ("Bob", 25),
      ("Carol", 35)
    )

    val df = data.toDF("name", "age")

    df.show()

    spark.stop()
  }
}
```

**What to notice:**
- `import org.apache.spark.sql.SparkSession` — imports the Spark entry point.
- `SparkSession.builder()...getOrCreate()` — same builder pattern as PySpark.
- `.master("local[*]")` — runs Spark locally using all available cores. For real cluster jobs, you'd omit this and let `spark-submit` set it.
- `import spark.implicits._` — **this line must come after `spark` is created**, because it references the value. Unlocks `.toDF()` and `$"col"` syntax.
- `Seq(...)` is a list-like collection. `.toDF("name", "age")` converts it to a DataFrame with those column names.
- `spark.stop()` — clean shutdown. Optional for short scripts, good practice.

---

## Exercise 4: Run It

From the project root (`my-spark-job/`), run:

```bash
sbt run
```

**The first run will take a while** — sbt is downloading Spark, all of its dependencies, and the Scala 2.13.18 compiler. Expect 1-3 minutes depending on your connection. Subsequent runs will be fast (cached).

You should eventually see (among a lot of Spark log output):

```
+-----+---+
| name|age|
+-----+---+
|Alice| 30|
|  Bob| 25|
|Carol| 35|
+-----+---+
```

**Troubleshooting:**
- If you see `error: object apache is not a member of package org`, your `build.sbt` didn't load correctly. Make sure it's at the project root and you're running `sbt` from there.
- If you see Java version errors, make sure you have JDK 17 or 21 (not 8 or 11).
- A flood of `WARN` and `INFO` log messages is normal — Spark is chatty by default.

---

## Exercise 5: Read a CSV File

Create a file `employees.csv` at the project root (same folder as `build.sbt`):

```csv
name,department,salary
Alice,Engineering,95000
Bob,Engineering,85000
Carol,Sales,70000
Dan,Sales,75000
Eve,Engineering,105000
Frank,HR,60000
```

Update `Main.scala` to read it. Replace the `data`/`df` lines with:

```scala
val df = spark.read
  .option("header", "true")
  .option("inferSchema", "true")
  .csv("employees.csv")

df.show()
df.printSchema()
```

Run with `sbt run` again.

**What to notice:**
- `.option("header", "true")` — tells Spark the first row is column names.
- `.option("inferSchema", "true")` — tells Spark to guess column types (without this, everything is `String`).
- `.csv("employees.csv")` — the path is relative to where you ran `sbt` from.
- `printSchema()` shows the inferred types.

Expected output:

```
+-----+-----------+------+
| name| department|salary|
+-----+-----------+------+
|Alice|Engineering| 95000|
|  Bob|Engineering| 85000|
|Carol|      Sales| 70000|
|  Dan|      Sales| 75000|
|  Eve|Engineering|105000|
|Frank|         HR| 60000|
+-----+-----------+------+

root
 |-- name: string (nullable = true)
 |-- department: string (nullable = true)
 |-- salary: integer (nullable = true)
```

---

## Exercise 6: Run Some Basic Queries

Add these queries after the `printSchema()` call:

```scala
// Filter — employees in Engineering
println("Engineering employees:")
df.filter($"department" === "Engineering").show()

// Select specific columns
println("Names and salaries only:")
df.select($"name", $"salary").show()

// Group and aggregate
println("Average salary by department:")
df.groupBy($"department")
  .avg("salary")
  .show()
```

Run with `sbt run`.

**What to notice:**
- `$"department"` — the column-reference syntax we covered earlier. Requires `import spark.implicits._`.
- `===` — Spark's column equality operator. `==` would compare the column object itself, not its values, which is not what you want.
- `.filter`, `.select`, `.groupBy`, `.avg` — all the same names as PySpark. The Scala API mirrors the Python one almost exactly.

You should see three tables printed: filtered, selected, and grouped.

---

## Recap

You now have a working SBT + Spark project. The skeleton you built here is the foundation for any real Scala Spark job:

- A `build.sbt` declaring Scala version and Spark dependency
- A `Main.scala` with a `SparkSession`
- Standard project layout under `src/main/scala/`
- `sbt run` to compile and execute

For real production jobs, you'd also use `sbt package` to build a JAR file that you submit to a cluster with `spark-submit`. We won't do that today, but the project structure is ready for it.