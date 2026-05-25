# Scala for Spark — Crash Course for PySpark Devs

For Python developers who already know Spark via PySpark, transitioning to writing Spark jobs in Scala. Scala 2.13, Spark 4.x.

---

## 1. The Big Picture

The Spark API is fundamentally the same in Scala and Python. `DataFrame`, `Dataset`, `RDD`, `SparkSession`, `groupBy`, `filter`, `select`, `join` — all there, all named the same. What changes is **how you write it**: Scala's syntax, type system, and a few Spark-specific idioms that don't exist in PySpark.

If you can read PySpark, you can mostly read Scala Spark. The friction comes from new syntax, not new concepts.

---

## 2. SparkSession

Nearly identical to PySpark:

```scala
import org.apache.spark.sql.SparkSession

val spark = SparkSession.builder()
  .appName("MyJob")
  .master("local[*]")
  .getOrCreate()
```

Notable differences:
- `val` instead of just `spark = ...`
- Method chaining looks the same
- Imports go at the top of the file (like Python, just different syntax)

---

## 3. The Magic Import: `import spark.implicits._`

This single line unlocks several Spark features that feel "built in":

```scala
import spark.implicits._
```

After this import:
- `$"columnName"` syntax works (column references)
- `.toDF()` and `.toDS()` work on local Scala collections
- `.as[CaseClass]` works on DataFrames to get typed Datasets

You'll see this in **every** Scala Spark file. Just include it. The `_` means "import everything from this scope."

---

## 4. Column References — The Biggest Visual Difference

This is what trips up PySpark devs first. There are several ways to reference columns:

```scala
// PySpark equivalent: df.filter(df.age > 21)

df.filter($"age" > 21)            // $"..." string interpolation, requires implicits
df.filter(col("age") > 21)        // explicit col() function
df.filter(df("age") > 21)         // calling df like a function
```

The `$"age"` is Scala-specific syntax — a custom string interpolator that produces a `Column` object. PySpark has nothing like it.

In `select`, `groupBy`, etc.:

```scala
df.select($"name", $"age" + 1)
df.groupBy($"department").agg(avg($"salary"))
```

You'll need: `import org.apache.spark.sql.functions._` for `avg`, `col`, `lit`, `when`, etc. — same functions as PySpark, just imported differently.

---

## 5. Case Classes & Typed Datasets

This is where Scala Spark genuinely surpasses PySpark. PySpark has `DataFrame` only. Scala has both `DataFrame` and `Dataset[T]` — a typed version where rows are actual Scala objects.

```scala
case class Person(name: String, age: Int)

// Read JSON into a typed Dataset
val people: Dataset[Person] = spark.read.json("people.json").as[Person]

// Now you get type-safe transformations
people.filter(_.age > 21)             // compile-time checked
people.map(p => p.name.toUpperCase)   // returns Dataset[String]
```

Key things:
- Define a `case class` matching your schema
- Use `.as[Person]` to convert a DataFrame to a Dataset
- Lambdas now work on real objects, not Row objects
- Errors caught at compile time, not runtime

You can still call DataFrame APIs (`select`, `groupBy`) on Datasets — they're a superset.

---

## 6. Lambdas in Transformations

Compare PySpark and Scala:

```python
# PySpark
df.rdd.map(lambda row: row[0])
df.rdd.map(lambda x: (x.name, x.age * 2))
```

```scala
// Scala
df.rdd.map(row => row.getString(0))
df.rdd.map(row => (row.getAs[String]("name"), row.getAs[Int]("age") * 2))

// With case class / Dataset, much cleaner
people.map(p => (p.name, p.age * 2))
people.map(_.name)                  // underscore shorthand
```

Underscore (`_`) shorthand is everywhere in Scala Spark code:
- `_.name` = `x => x.name`
- `_._1` = `x => x._1` (first element of a tuple)
- `_ + 1` = `x => x + 1`

---

## 7. Tuples for Pair RDDs

If you're doing key-value RDD work:

```scala
val pairs = rdd.map(x => (x.key, x.value))    // creates pair RDD
pairs.reduceByKey(_ + _)                       // sum values by key
pairs.groupByKey()
```

Tuple syntax: `(a, b)` makes a `Tuple2`. Access with `._1`, `._2`, etc.

---

## 8. Imports You'll Always Need

A typical Scala Spark file starts with:

```scala
import org.apache.spark.sql.{SparkSession, Dataset, DataFrame}
import org.apache.spark.sql.functions._     // col, lit, avg, when, etc.
import spark.implicits._                    // $"...", .toDS(), .as[T]
```

The `{A, B, C}` syntax imports multiple things from the same package. The `_` is the wildcard (like Python's `from foo import *`).

---

## 9. Building & Submitting Jobs

In PySpark you `spark-submit my_job.py`. In Scala you submit a JAR built with SBT.

Minimal `build.sbt`:

```scala
name := "my-spark-job"
scalaVersion := "2.13.18"
libraryDependencies += "org.apache.spark" %% "spark-sql" % "4.0.0" % "provided"
```

The `%% "provided"` means: Spark is on the cluster, don't bundle it. Use `% "compile"` (default) for local runs.

Build and submit:

```bash
sbt package                                    # creates target/.../my-spark-job.jar
spark-submit --class com.example.MyJob \
  target/scala-2.13/my-spark-job.jar
```

---

## 10. Serialization Gotcha

This catches everyone moving from PySpark. Scala closures (the lambdas in `map`, `filter`, etc.) get **serialized and shipped to executors**. If your closure references something non-serializable, you get a runtime `NotSerializableException`.

Classic failure:

```scala
class MyJob {
  val helper = new SomeNonSerializableThing()

  def run(df: DataFrame) = {
    df.map(row => helper.process(row))   // BOOM: ships `this` (the job class) to executors
  }
}
```

Fixes:
- Make the class extend `Serializable`
- Pull the variable inside the lambda's scope as a local val
- Use objects (singletons) instead of classes for stateless helpers

PySpark has its own version of this with `cloudpickle`, but it's generally more forgiving.

---

## 11. UDFs

```scala
import org.apache.spark.sql.functions.udf

val upper = udf((s: String) => s.toUpperCase)

df.select(upper($"name"))
```

Same idea as PySpark, but Scala UDFs are faster (no JVM↔Python boundary). Use built-in functions when possible; UDFs are an escape hatch.

---

## 12. Common Patterns Side-by-Side

**Read CSV:**
```python
df = spark.read.option("header", "true").csv("data.csv")
```
```scala
val df = spark.read.option("header", "true").csv("data.csv")
```
(literally the same, minus `val`)

**Filter + select:**
```python
df.filter(df.age > 21).select("name", "age")
```
```scala
df.filter($"age" > 21).select($"name", $"age")
```

**Group + aggregate:**
```python
df.groupBy("dept").agg(avg("salary").alias("avg_salary"))
```
```scala
df.groupBy($"dept").agg(avg($"salary").alias("avg_salary"))
```

**Join:**
```python
employees.join(departments, "dept_id", "left")
```
```scala
employees.join(departments, Seq("dept_id"), "left")
```

---

## 13. What to Watch Out For

- **`null` in DataFrames** — nullable columns can be `null` even when you `.as[CaseClass]`. Use `Option[T]` in case class fields if you want null safety.
- **Type errors at compile time** — embrace them, they're catching bugs PySpark would let through to runtime.
- **Cryptic implicit errors** — "could not find implicit value for parameter encoder" usually means you forgot `import spark.implicits._`.
- **Scala version mismatches** — your `build.sbt` Scala version must match the Spark build's Scala version (2.13.x for Spark 4.x).
- **Don't use `var`** in distributed code — closures capture references, mutating shared state across executors does not do what you think it does.

---

## 14. Minimal Working Example

```scala
import org.apache.spark.sql.SparkSession
import org.apache.spark.sql.functions._

object WordCount {
  def main(args: Array[String]): Unit = {
    val spark = SparkSession.builder()
      .appName("WordCount")
      .master("local[*]")
      .getOrCreate()

    import spark.implicits._

    val lines = spark.read.text("input.txt").as[String]

    val counts = lines
      .flatMap(_.split("\\s+"))
      .filter(_.nonEmpty)
      .groupByKey(identity)
      .count()

    counts.show()
    spark.stop()
  }
}
```

That's a complete, runnable Scala Spark job. If you can read this and recognize what's happening, you're ready to start modifying real codebases.