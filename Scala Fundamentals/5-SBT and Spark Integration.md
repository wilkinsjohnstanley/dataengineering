# SBT and Spark Integration

To run Scala code as a real application — and to bring in Spark as a dependency — we need a build tool. The standard for Scala is **SBT** (Simple Build Tool). It compiles our code, manages dependencies, and packages our project for deployment.

---

## What SBT Does

SBT plays the same role for Scala that Maven or Gradle play for Java, or that pip and a `requirements.txt` play for Python — but bundled with a build orchestrator. It:

- Downloads and caches dependencies from Maven Central and other repositories
- Compiles our Scala source code into JVM bytecode
- Runs tests, builds JARs, and launches our application
- Manages the Scala compiler version itself

Most data engineering teams use SBT for Scala/Spark projects because it's the de facto standard and integrates well with Spark's release artifacts.

---

## Project Structure

A standard SBT project follows this layout:

```
my-spark-app/
├── build.sbt
├── project/
│   └── build.properties
└── src/
    ├── main/
    │   └── scala/
    │       └── com/example/
    │           └── Main.scala
    └── test/
        └── scala/
            └── com/example/
                └── MainSpec.scala
```

- `build.sbt` — the build configuration (project name, version, dependencies).
- `project/build.properties` — pins the SBT version itself.
- `src/main/scala/` — production source code, organized into package directories.
- `src/test/scala/` — test code, mirroring the package structure of `main`.

This layout is convention, not configuration. SBT finds source files automatically as long as they live under `src/main/scala/` and `src/test/scala/`.

---

## Minimal `build.sbt`

A barebones `build.sbt` looks like this:

```scala
name := "my-spark-app"
version := "0.1.0"
scalaVersion := "2.13.12"
```

This sets the project name, our version, and which Scala compiler version to use. SBT will download the appropriate compiler automatically.

---

## Adding Spark as a Dependency

Spark is published as a set of Maven artifacts. We add it via `libraryDependencies`:

```scala
name := "my-spark-app"
version := "0.1.0"
scalaVersion := "2.13.12"

val sparkVersion = "3.5.0"

libraryDependencies ++= Seq(
  "org.apache.spark" %% "spark-core" % sparkVersion,
  "org.apache.spark" %% "spark-sql"  % sparkVersion
)
```

Reading the dependency syntax:

- `"org.apache.spark"` — the **groupId**, identifying the publisher.
- `%%` — append the Scala binary version (e.g. `_2.13`) to the artifact name automatically. This matters because Scala libraries are compiled per Scala version.
- `"spark-core"` — the **artifactId**, the library name.
- `% sparkVersion` — the version we want.

The `%%` is doing real work: behind the scenes it expands `"spark-core"` to `"spark-core_2.13"`. If we wrote `%` (single percent) instead, we'd have to spell out the suffix ourselves.

---

## Common SBT Commands

From the project root:

```
sbt compile      Compile the source code
sbt run          Compile and run main()
sbt test         Run the test suite
sbt clean        Delete build artifacts
sbt package      Build a JAR (in target/scala-2.13/)
sbt console      Open a REPL with project classes on the classpath
```

We can also start an interactive SBT shell by running `sbt` with no arguments and then issuing commands inside it. The interactive shell is faster for repeated commands because it avoids restarting the JVM each time.

---

## Putting It Together: Scala in Spark

Once Spark is on the classpath, the Scala features we've covered start composing in specific ways. A few patterns come up constantly.

### Case Classes Become Datasets

Define a case class for a row, and Spark can build a typed `Dataset` from it:

```scala
import org.apache.spark.sql.SparkSession

case class Sale(product: String, amount: Double, region: String)

object SalesApp {
  def main(args: Array[String]): Unit = {
    val spark = SparkSession.builder()
      .appName("SalesApp")
      .master("local[*]")
      .getOrCreate()

    import spark.implicits._   // Brings in the encoders we need

    val sales = Seq(
      Sale("Widget", 29.99, "North"),
      Sale("Gadget", 49.99, "South")
    ).toDS()

    sales.show()
  }
}
```

The case class fields define the column names and types. The compiler checks our queries against that schema at compile time.

### Lambdas in Spark Transformations

Anywhere Spark expects a function, we pass a Scala lambda:

```scala
val highValue = sales.filter(s => s.amount > 30.0)
val totals = sales.map(s => (s.region, s.amount))
```

The underscore shorthand often shortens these:

```scala
val highValue = sales.filter(_.amount > 30.0)
```

These are the same `map` and `filter` we already use on Scala collections — Spark's API mirrors the standard collections API by design.

### Tuples in Pair RDDs

When working with the lower-level RDD API, key-value pairs are expressed as tuples:

```scala
val rdd = spark.sparkContext.parallelize(Seq("apple", "banana", "apple", "cherry"))
val counts = rdd.map(word => (word, 1)).reduceByKey(_ + _)
// RDD[(String, Int)]
```

The `(word, 1)` constructs a `Tuple2`, and `reduceByKey` is one of the operations only available on RDDs of pairs.

---

## Common Gotchas

A few things tend to trip people up the first few times.

**`import spark.implicits._` is required for `.toDS` and `.toDF`.** This import brings the encoders Spark needs to convert Scala collections to Datasets. Without it, calls like `Seq(...).toDF()` won't compile. The import has to come *after* the `SparkSession` is created, because we're importing from the specific instance.

**Scala version mismatches break the build.** Spark artifacts are published per Scala version. If `build.sbt` declares `scalaVersion := "2.13.12"`, all Spark dependencies need to match (`spark-core_2.13`, `spark-sql_2.13`). Mixing versions produces confusing `NoSuchMethodError`s at runtime. Using `%%` instead of `%` in `libraryDependencies` keeps everything in sync.

**Closures must be serializable.** When we pass a lambda to a Spark transformation, that lambda gets shipped to executor JVMs across the cluster. Anything the lambda captures from its surrounding scope must be `Serializable`. Capturing a non-serializable object — like a database connection or a reference to a non-`Serializable` class — produces a `Task not serializable` exception at runtime. Defining the lambda inside an `object` (which is automatically serializable) is the simplest workaround.

**`local[*]` for development.** When running Spark locally, `master("local[*]")` tells Spark to run in-process using all available cores. We can drop this configuration when deploying to a real cluster, where the master is provided externally.
