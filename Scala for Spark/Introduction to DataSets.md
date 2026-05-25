# Introduction to DataSets

## What is a DataSet?

A **DataSet** is Spark's strongly-typed, distributed collection API. It combines the performance optimizations of DataFrames (Catalyst optimizer, Tungsten memory management) with compile-time type safety. A DataSet knows the exact Scala type of every row at compile time, not just at runtime.

```scala
// DataFrame: rows are generic Row objects
val df: DataFrame = spark.read.parquet("customers.parquet")

// DataSet: rows are typed as Customer objects
case class Customer(id: Long, name: String, email: String, spend: Double)
val ds: Dataset[Customer] = spark.read.parquet("customers.parquet").as[Customer]
```

## DataSets vs DataFrames

Here's the key insight: **a DataFrame is just a DataSet of Row**. Literally:

```scala
type DataFrame = Dataset[Row]
```

That type alias lives in the Spark source code. Every DataFrame is a `Dataset[Row]` — an untyped row where column values are accessed by name or index at runtime. A DataSet of a specific type (like `Dataset[Customer]`) gives us compile-time guarantees.

| Feature | DataFrame (`Dataset[Row]`) | Typed DataSet (`Dataset[T]`) |
|---|---|---|
| Column access | By name/index at runtime | By field name at compile time |
| Error detection | Runtime errors | Compile-time errors |
| Optimized execution | Yes (Catalyst + Tungsten) | Yes (Catalyst + Tungsten) |
| Available in PySpark | Yes | No (JVM only) |
| Serialization overhead | None (operates on raw Tungsten format) | Some (encodes/decodes to JVM objects) |

## Type Safety in Practice

With DataFrames, column name typos are runtime errors:

```scala
// Compiles fine, explodes at runtime
df.select("naem")  // typo — should be "name"
```

With typed DataSets, we get compile-time checks:

```scala
// Won't compile — Customer has no field "naem"
ds.map(c => c.naem)
```

This matters most on large codebases where catching errors at compile time saves significant debugging time.

## Case Classes as Schema

DataSets rely on Scala **case classes** to define the structure of each row. The case class fields map directly to columns:

```scala
case class SalesRecord(
  transactionId: String,
  customerId: Long,
  product: String,
  amount: Double,
  timestamp: java.sql.Timestamp
)
```

Spark uses an **Encoder** to convert between JVM objects and Spark's internal Tungsten binary format. For case classes and common Scala types, these encoders are provided automatically through `spark.implicits._`:

```scala
import spark.implicits._

val sales: Dataset[SalesRecord] = spark.read
  .parquet("sales.parquet")
  .as[SalesRecord]
```

## The Typed API

DataSets expose both the untyped DataFrame API and a typed API. The typed API uses lambda functions over our case class:

```scala
// Untyped (DataFrame-style)
ds.filter($"spend" > 100.0)
  .select($"name", $"email")

// Typed (DataSet-style)
ds.filter(c => c.spend > 100.0)
  .map(c => (c.name, c.email))
```

Both produce correct results. The typed version catches more errors at compile time. The untyped version can be more performant because Spark can optimize column-level operations more aggressively than opaque lambdas.

## When to Use DataSets vs DataFrames

**Prefer DataFrames when:**

- We're doing standard SQL-like operations (filter, group, join, aggregate).
- Performance is the top priority and we want Spark's optimizer to have full visibility.
- We're working in a notebook or exploratory context where fast iteration matters more than compile-time safety.

**Prefer typed DataSets when:**

- We're writing reusable library code or production pipelines where compile-time safety reduces bugs.
- We need complex transformations that are more naturally expressed as operations on typed objects.
- Our transformations involve logic that doesn't map cleanly to SQL or DataFrame expressions.

## Performance Considerations

Typed DataSet operations that use lambdas (`.map`, `.flatMap`, `.filter` with a function) force Spark to deserialize rows from Tungsten format into JVM objects, apply the function, then serialize back. This **serialization overhead** means typed operations are measurably slower than their DataFrame equivalents.

The practical impact varies. For most ETL workloads, the bottleneck is I/O and shuffles, not serialization. But in tight inner loops over large data, the overhead adds up. The general guidance: use the untyped DataFrame API for column-level operations and reach for the typed API when we genuinely need it.

## DataSets Are JVM-Only

Typed DataSets are only available in Scala and Java. PySpark and SparkR work exclusively with DataFrames. This is because the type safety that DataSets provide depends on compile-time type checking in a statically-typed language — something Python's dynamic type system can't offer. Since we've been using PySpark in earlier weeks, this is a genuinely new capability that Scala gives us.
