# UDFs — User Defined Functions

A **UDF (User Defined Function)** lets us inject custom Scala logic into Spark SQL and DataFrame operations. When Spark's built-in functions don't cover what we need, we write a UDF.

## Writing a Basic UDF

A UDF is a regular Scala function wrapped with `udf()`:

```scala
import org.apache.spark.sql.functions.udf

// Define the function
val cleanPhone = (raw: String) => {
  if (raw == null) null
  else raw.replaceAll("[^0-9]", "")
}

// Register as a UDF
val cleanPhoneUDF = udf(cleanPhone)

// Use in a DataFrame operation
val cleaned = df.withColumn("phone_clean", cleanPhoneUDF($"phone"))
```

That's the core pattern: write a function, wrap it with `udf()`, call it on columns.

## Registering UDFs for SQL

To use a UDF in Spark SQL strings, register it with the session:

```scala
spark.udf.register("clean_phone", cleanPhone)

df.createOrReplaceTempView("contacts")
val result = spark.sql("SELECT name, clean_phone(phone) AS phone_clean FROM contacts")
```

After registration, the UDF is available in any SQL query within that SparkSession.

## UDFs with Multiple Arguments

UDFs can accept multiple columns as input:

```scala
val fullName = udf((first: String, last: String) => {
  s"${Option(first).getOrElse("")} ${Option(last).getOrElse("")}".trim
})

val df2 = df.withColumn("full_name", fullName($"first_name", $"last_name"))
```

## Handling Nulls

Spark passes `null` values to UDFs. If we don't handle them, we get `NullPointerException`:

```scala
// Unsafe — will NPE on null input
val upper = udf((s: String) => s.toUpperCase)

// Safe — handle null explicitly
val upperSafe = udf((s: String) => {
  if (s == null) null else s.toUpperCase
})

// Safe — use Option
val upperOption = udf((s: String) => {
  Option(s).map(_.toUpperCase).orNull
})
```

Always assume any column could contain nulls unless we've explicitly filtered them out.

## Returning Complex Types

UDFs can return complex types — structs, arrays, maps:

```scala
import org.apache.spark.sql.types._

// Return an array
val splitTags = udf((tags: String) => {
  if (tags == null) Array.empty[String]
  else tags.split(",").map(_.trim)
})

val tagged = df.withColumn("tag_array", splitTags($"tags"))
```

For returning a struct (multiple fields), define a case class and use it as the return type:

```scala
case class ParsedName(first: String, last: String)

val parseName = udf((fullName: String) => {
  if (fullName == null) ParsedName("", "")
  else {
    val parts = fullName.split(" ", 2)
    ParsedName(parts(0), parts.lift(1).getOrElse(""))
  }
})

import spark.implicits._
val parsed = df.withColumn("parsed", parseName($"name"))
  .select($"parsed.first", $"parsed.last")
```

## Performance Considerations

UDFs are a **performance escape hatch**, not a first choice. Here's why:

**Catalyst can't optimize UDFs.** Spark's query optimizer treats UDFs as black boxes. It can't push filters through them, reorder operations around them, or combine them with other expressions. The optimizer effectively stops at the UDF boundary.

**Serialization overhead.** Data stored in Spark's Tungsten binary format must be deserialized into JVM objects for the UDF, then serialized back. For DataFrames that normally stay in Tungsten format, this is added cost.

**No vectorization.** Spark's built-in functions operate on batches of rows at once using optimized code generation. UDFs process one row at a time.

A rough comparison:

```scala
// FAST: built-in function — optimized, vectorized, no serialization
df.withColumn("upper_name", upper($"name"))

// SLOWER: UDF — row-at-a-time, serialization overhead
val myUpper = udf((s: String) => if (s == null) null else s.toUpperCase)
df.withColumn("upper_name", myUpper($"name"))
```

For this example, the built-in `upper()` function is strictly better. The performance gap widens with data volume.

## When to Avoid UDFs

Before writing a UDF, check whether the job can be done with built-in functions. Spark provides hundreds of them in `org.apache.spark.sql.functions`:

```scala
import org.apache.spark.sql.functions._

// String manipulation
df.select(upper($"name"), trim($"email"), regexp_replace($"phone", "[^0-9]", ""))

// Date/time
df.select(year($"date"), date_add($"date", 30), datediff($"end", $"start"))

// Conditional logic
df.withColumn("tier", when($"spend" > 1000, "gold").when($"spend" > 500, "silver").otherwise("bronze"))

// Arrays
df.select(size($"tags"), array_contains($"tags", "urgent"), explode($"items"))

// Aggregation
df.groupBy($"department").agg(sum($"salary"), avg($"salary"), collect_list($"name"))
```

These all stay within Catalyst's optimization scope and Tungsten's memory management. A combination of `when`/`otherwise`, `regexp_replace`, `coalesce`, and column expressions handles the vast majority of transformation logic without ever needing a UDF.

## When UDFs Are the Right Choice

UDFs make sense when:

- **Complex business logic** can't be expressed with built-in functions — e.g., custom parsing, proprietary algorithms, or stateful string processing.
- **Calling external libraries** — we need to use a Scala/Java library (hashing, encoding, domain-specific calculations) inside a Spark transformation.
- **Readability** — sometimes a clear, well-named UDF is more maintainable than a deeply nested chain of built-in function calls, and the performance cost is acceptable.

## Typed UDFs with DataSets

With typed DataSets, we often don't need UDFs at all. The `.map()` method accepts regular Scala functions:

```scala
case class RawRecord(id: Long, name: String, value: String)
case class CleanRecord(id: Long, name: String, value: Double)

val cleaned: Dataset[CleanRecord] = rawDS.map(r => {
  CleanRecord(
    id = r.id,
    name = r.name.trim.toUpperCase,
    value = r.value.toDoubleOption.getOrElse(0.0)
  )
})
```

This has the same performance characteristics as a UDF (serialization in and out of Tungsten) but is more natural in typed DataSet code. The trade-off is the same: we lose Catalyst optimization inside the lambda.

## Deterministic vs Non-Deterministic UDFs

By default, Spark assumes UDFs are **deterministic** — calling them with the same input always produces the same output. This lets Spark cache and reuse results. If our UDF depends on something external (current time, random numbers, external service calls), mark it as non-deterministic:

```scala
val randomTag = udf(() => java.util.UUID.randomUUID().toString).asNondeterministic()

val tagged = df.withColumn("batch_id", randomTag())
```

Without `.asNondeterministic()`, Spark might evaluate the UDF once and reuse the result across rows, which is not what we want for a UUID generator.

## Summary

| Approach | Optimization | Performance | Use When |
|---|---|---|---|
| Built-in functions | Full Catalyst + Tungsten | Best | Always prefer if possible |
| UDF | None (black box) | Slower | Custom logic that built-ins can't express |
| DataSet `.map()` | None (black box) | Slower | Typed transformations on DataSets |

The hierarchy is clear: exhaust built-in functions first, then reach for UDFs when genuinely needed. The performance cost is real but often acceptable — most pipelines are I/O-bound, not CPU-bound. The bigger concern is losing optimization opportunities on large, complex query plans.
