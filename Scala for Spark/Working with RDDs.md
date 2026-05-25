# Working with RDDs

## What is an RDD?

A **Resilient Distributed Dataset (RDD)** is Spark's original and lowest-level data abstraction. It's an immutable, distributed collection of objects partitioned across the cluster. Every DataFrame and DataSet operation ultimately compiles down to RDD operations — they're the foundation everything else is built on.

RDDs provide:

- **Fault tolerance** — if a partition is lost, Spark recomputes it from the lineage (the recorded sequence of transformations).
- **Partitioning control** — we decide how data is distributed across the cluster.
- **Fine-grained transformations** — arbitrary Scala/Java/Python functions on each element.

## Creating RDDs

RDDs are created through SparkContext, not SparkSession:

```scala
val sc = spark.sparkContext

// From a local collection
val numbersRDD = sc.parallelize(Seq(1, 2, 3, 4, 5), numSlices = 4)

// From a text file (one element per line)
val linesRDD = sc.textFile("hdfs:///data/access.log")

// From a whole directory of files (filename, content) pairs
val filesRDD = sc.wholeTextFiles("hdfs:///data/configs/")
```

The `numSlices` parameter controls how many partitions the RDD is split into. More partitions means more parallelism but also more scheduling overhead.

## Transformations vs Actions

RDD operations fall into two categories:

**Transformations** are lazy — they define a computation but don't execute it. They return a new RDD.

```scala
val filtered = linesRDD.filter(line => line.contains("ERROR"))
val words = linesRDD.flatMap(line => line.split("\\s+"))
val lengths = words.map(word => (word, word.length))
```

**Actions** trigger actual computation and return results to the driver or write to storage.

```scala
val count = filtered.count()              // returns a Long
val first10 = filtered.take(10)           // returns Array[String]
val all = filtered.collect()              // returns entire RDD as Array (careful!)
filtered.saveAsTextFile("hdfs:///output") // writes to storage
```

Nothing happens until an action is called. This lazy evaluation lets Spark optimize the execution plan before running anything.

## Common Transformations

### map and flatMap

```scala
val rdd = sc.parallelize(Seq("hello world", "foo bar baz"))

// map: one-to-one
val uppered = rdd.map(_.toUpperCase)
// ["HELLO WORLD", "FOO BAR BAZ"]

// flatMap: one-to-many
val words = rdd.flatMap(_.split(" "))
// ["hello", "world", "foo", "bar", "baz"]
```

### filter

```scala
val errors = linesRDD.filter(_.contains("ERROR"))
```

### Pair RDD Operations

When elements are key-value tuples, we unlock a set of pair-specific operations:

```scala
val wordCounts = words
  .map(word => (word, 1))
  .reduceByKey(_ + _)

// groupByKey collects all values per key (expensive — prefer reduceByKey)
val grouped = pairs.groupByKey()

// sortByKey
val sorted = wordCounts.sortByKey()

// join two pair RDDs
val joined = customersRDD.join(ordersRDD)  // inner join on key
```

`reduceByKey` is almost always preferable to `groupByKey` because it combines values locally on each partition before shuffling, dramatically reducing network traffic.

### mapPartitions

When per-element overhead matters (e.g., database connections, expensive object creation), process entire partitions at once:

```scala
val enriched = rdd.mapPartitions(partition => {
  // Expensive setup — done once per partition, not per element
  val connection = Database.connect()
  val results = partition.map(record => {
    connection.lookup(record)
  })
  connection.close()
  results
})
```

## Common Actions

| Action | Returns | Notes |
|---|---|---|
| `count()` | `Long` | Number of elements |
| `collect()` | `Array[T]` | All elements to driver — only for small results |
| `take(n)` | `Array[T]` | First n elements |
| `first()` | `T` | First element |
| `reduce(f)` | `T` | Aggregate all elements |
| `foreach(f)` | `Unit` | Apply function to each element (runs on executors) |
| `saveAsTextFile(path)` | `Unit` | Write to text files |

**Never call `collect()` on large RDDs.** It pulls the entire dataset into driver memory and will crash the application if the data doesn't fit.

## Caching and Persistence

If we reuse an RDD across multiple actions, cache it to avoid recomputation:

```scala
val processedRDD = rawRDD
  .filter(...)
  .map(...)
  .persist(StorageLevel.MEMORY_AND_DISK)

// Both of these use the cached data
processedRDD.count()
processedRDD.saveAsTextFile("output")

// Release when done
processedRDD.unpersist()
```

Storage levels:

- `MEMORY_ONLY` — default for `.cache()`. Recomputes lost partitions.
- `MEMORY_AND_DISK` — spills to disk if memory is full. Usually the safe choice.
- `DISK_ONLY` — for very large datasets where memory is scarce.
- `MEMORY_ONLY_SER` — stores serialized bytes in memory. Less memory, more CPU.

## Repartitioning

Control the number of partitions for parallelism and output file management:

```scala
// Increase partitions (triggers a shuffle)
val morePartitions = rdd.repartition(200)

// Decrease partitions (avoids a full shuffle when reducing)
val fewerPartitions = rdd.coalesce(10)

// Custom partitioning by key
import org.apache.spark.HashPartitioner
val partitioned = pairRDD.partitionBy(new HashPartitioner(50))
```

Use `coalesce` when reducing partition count — it's cheaper than `repartition` because it avoids a full shuffle by merging partitions on the same executor.

## Converting Between RDDs and DataSets/DataFrames

```scala
import spark.implicits._

case class Person(name: String, age: Int)

// RDD to DataFrame
val rdd = sc.parallelize(Seq(Person("Alice", 30), Person("Bob", 25)))
val df = rdd.toDF()

// RDD to DataSet
val ds = rdd.toDS()

// DataFrame/DataSet back to RDD
val backToRDD = df.rdd          // RDD[Row]
val typedRDD = ds.rdd           // RDD[Person]
```

## When RDDs Still Make Sense

DataFrames and DataSets should be the default choice for most work. They're faster (Catalyst optimizer, Tungsten memory), more concise, and better supported by Spark's evolving API. However, RDDs are still the right tool when:

- **We need fine-grained control over physical data placement** — custom partitioners, exact partition manipulation.
- **The data is unstructured** — raw text processing, binary data, or objects that don't fit a tabular schema.
- **We're maintaining legacy Spark code** — older codebases written before the DataFrame API matured.
- **We need low-level operations** — `mapPartitions` with external resource management, `zipWithIndex`, `aggregate` with custom combiners.

For structured and semi-structured data, DataFrames and DataSets outperform hand-written RDD code in almost every scenario because the Catalyst optimizer makes better execution decisions than most of us would manually.
