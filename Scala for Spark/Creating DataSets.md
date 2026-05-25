# Creating DataSets

## From Scala Collections

The simplest way to create a DataSet is from a local Scala collection. This is the go-to approach for testing, prototyping, and creating small reference data.

```scala
import spark.implicits._

// From a sequence of case class instances
case class Employee(id: Long, name: String, department: String, salary: Double)

val employees = Seq(
  Employee(1, "Alice", "Engineering", 95000),
  Employee(2, "Bob", "Marketing", 78000),
  Employee(3, "Carol", "Engineering", 102000)
).toDS()
```

The `.toDS()` method is available because of the `spark.implicits._` import, which provides the implicit **Encoder** needed to serialize our case class into Spark's internal format.

We can also create DataSets of primitive types and tuples:

```scala
val numbers = Seq(1, 2, 3, 4, 5).toDS()
val pairs = Seq(("Alice", 95000), ("Bob", 78000)).toDS()
```

Tuple DataSets get auto-generated column names like `_1`, `_2`, which aren't great for readability. Case classes are almost always the better choice.

## From DataFrames Using `.as[T]`

When we already have a DataFrame (from reading a file, running SQL, etc.), we convert it to a typed DataSet with `.as[T]`:

```scala
case class Transaction(id: String, amount: Double, category: String)

val df = spark.read
  .option("header", "true")
  .option("inferSchema", "true")
  .csv("transactions.csv")

val ds: Dataset[Transaction] = df.as[Transaction]
```

The case class field names must match the DataFrame column names. Types must be compatible — Spark will attempt casting where possible, but mismatches throw `AnalysisException` at runtime.

We can rename columns before converting if the names don't align:

```scala
val ds = df
  .withColumnRenamed("txn_id", "id")
  .withColumnRenamed("txn_amount", "amount")
  .as[Transaction]
```

## Case Class Design

Case classes define the schema for our DataSets. A few rules to keep in mind:

**Supported types** — `String`, `Int`, `Long`, `Double`, `Float`, `Boolean`, `java.sql.Date`, `java.sql.Timestamp`, `BigDecimal`, `Array[T]`, `Seq[T]`, `Map[K, V]`, and nested case classes.

**Nullable fields** — Scala primitive types (`Int`, `Long`, `Double`) can't be null. If data might contain nulls in numeric columns, use `Option` or Java boxed types:

```scala
// Option handles nulls cleanly
case class Measurement(
  sensorId: String,
  reading: Option[Double],
  timestamp: java.sql.Timestamp
)
```

**Nested structures** — case classes can contain other case classes, mapping to Spark's `StructType` within `StructType`:

```scala
case class Address(street: String, city: String, state: String, zip: String)
case class Customer(id: Long, name: String, address: Address)

val customers = Seq(
  Customer(1, "Alice", Address("123 Main St", "Springfield", "IL", "62704"))
).toDS()

// Access nested fields
customers.filter(_.address.state == "IL")
```

## Explicit Schema Definition with StructType

Sometimes we need fine-grained control over the schema — specifying exact types, nullability, or metadata. We define a `StructType` manually and apply it when reading data:

```scala
import org.apache.spark.sql.types._

val schema = StructType(Seq(
  StructField("id", LongType, nullable = false),
  StructField("name", StringType, nullable = false),
  StructField("email", StringType, nullable = true),
  StructField("signup_date", DateType, nullable = true),
  StructField("balance", DoubleType, nullable = true)
))

val df = spark.read
  .schema(schema)
  .option("header", "true")
  .csv("accounts.csv")
```

This avoids `inferSchema`, which requires an extra pass over the data and sometimes guesses wrong (e.g., treating zip codes as integers). For production pipelines, always define schemas explicitly.

After reading with a known schema, we convert to a typed DataSet:

```scala
case class Account(id: Long, name: String, email: String, signup_date: java.sql.Date, balance: Double)
val accounts = df.as[Account]
```

## Using `spark.createDataset()`

An alternative to `.toDS()` is calling `createDataset` directly on the SparkSession:

```scala
import spark.implicits._

val ds = spark.createDataset(Seq(
  Employee(1, "Alice", "Engineering", 95000),
  Employee(2, "Bob", "Marketing", 78000)
))
```

Functionally identical to `.toDS()`. The collection-method style is more common.

## From `spark.range()`

For generating numeric sequences (useful for testing and synthetic data):

```scala
// Creates Dataset[Long] with values 0 to 999
val ids = spark.range(1000)

// With start, end, and step
val evenNumbers = spark.range(0, 100, 2)
```

`spark.range()` returns a `Dataset[Long]`, not a generic DataFrame. We can transform it into a richer DataSet:

```scala
case class TestRecord(id: Long, value: String)

val testData = spark.range(100).map(i => TestRecord(i, s"value_$i"))
```

## From External Data Sources

The most common real-world pattern: read from external storage, then convert to a typed DataSet.

```scala
case class LogEntry(timestamp: String, level: String, message: String)

// From Parquet (schema is embedded in the file)
val logs = spark.read.parquet("logs.parquet").as[LogEntry]

// From JSON
val events = spark.read.json("events.json").as[LogEntry]

// From a database table
val orders = spark.read
  .format("jdbc")
  .option("url", "jdbc:postgresql://host:5432/mydb")
  .option("dbtable", "orders")
  .option("user", "reader")
  .option("password", "secret")
  .load()
  .as[Order]
```

The DataSet API for reading data is identical to the DataFrame API — we just add `.as[T]` at the end.

## Encoders Under the Hood

Every DataSet operation requires an **Encoder** that knows how to serialize and deserialize between JVM objects and Spark's Tungsten binary format. The `spark.implicits._` import provides encoders for:

- All Scala primitives and `String`
- Tuples (up to 22 elements)
- Case classes (including nested ones)
- Common Java types (`java.sql.Date`, `java.sql.Timestamp`, etc.)

If we need an encoder explicitly (rare), we can reference it directly:

```scala
import org.apache.spark.sql.Encoders

val longEncoder = Encoders.scalaLong
val employeeEncoder = Encoders.product[Employee]
```

In practice, `import spark.implicits._` handles everything. We only reach for `Encoders` when doing advanced generic programming or working outside the standard case class pattern.
