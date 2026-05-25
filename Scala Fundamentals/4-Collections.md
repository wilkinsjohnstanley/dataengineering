# Collections

Scala has a deep collections library, but for Spark work we mostly need a small subset: `List`, `Seq`, `Map`, and **tuples**. We'll cover those plus a few common conversions for moving between Spark results and local Scala code.

The two big adjustments coming from Python: Scala collections are **typed** (a `List[Int]` only holds `Int`s), and they're **immutable by default** — operations return new collections rather than modifying the original.

---

## `List`

**`List`** is an immutable, linked list. It's the most commonly used collection in functional Scala.

```scala
val colors = List("red", "green", "blue")
colors.head           // "red"
colors.tail           // List("green", "blue")
colors(1)             // "green" — indexed access (O(n), not O(1))
colors.length         // 3
```

Because `List` is immutable, operations return new lists:

```scala
val more = "yellow" :: colors    // Prepend — List("yellow", "red", "green", "blue")
val ended = colors :+ "purple"   // Append — List("red", "green", "blue", "purple")
```

The original `colors` is unchanged. Prepending (`::`) is O(1); appending (`:+`) is O(n) because it walks the whole list.

Building a list one element at a time:

```scala
val empty = List.empty[Int]
val built = 1 :: 2 :: 3 :: Nil   // List(1, 2, 3)
```

`Nil` is the empty list. `::` prepends elements, so we read the construction right-to-left.

---

## `Seq`

**`Seq`** (sequence) is a more general type that represents any ordered collection. `List` is one kind of `Seq`; `Vector` and `Array` are others.

```scala
val s: Seq[Int] = Seq(1, 2, 3)
```

Why use `Seq` instead of `List` directly? When we're writing a method that should accept *any* sequence, declaring the parameter as `Seq[T]` is more flexible than locking it to `List[T]`:

```scala
def average(xs: Seq[Double]): Double = xs.sum / xs.size

average(List(1.0, 2.0, 3.0))     // 2.0
average(Vector(1.0, 2.0, 3.0))   // 2.0 — also works
```

In Spark code, we'll see `Seq` used heavily as a parameter and return type. As callers, we usually create a `Seq` with `Seq(1, 2, 3)`, which gives us a `List` under the hood in most Scala versions — close enough that we don't normally need to think about it.

---

## `Map`

**`Map`** is an immutable collection of key-value pairs:

```scala
val ages = Map("Alice" -> 30, "Bob" -> 25, "Carol" -> 35)
ages("Alice")                    // 30
ages.get("Dave")                 // None — safe lookup, returns Option
ages.getOrElse("Dave", 0)        // 0 — default if not found
```

Direct lookup with `ages("Dave")` throws an exception if the key isn't present. `get` returns an `Option`, which is the safe way to handle possibly-missing keys.

The `->` syntax is shorthand for creating a 2-element tuple — `"Alice" -> 30` is the same as `("Alice", 30)`. Maps are essentially collections of tuples.

Adding and removing entries returns new maps:

```scala
val updated = ages + ("Dave" -> 28)
val removed = ages - "Bob"
```

---

## Tuples

A **tuple** holds a fixed number of elements of potentially different types. Tuples aren't really "collections" — they're typed containers for grouping a few related values.

```scala
val pair = ("Alice", 30)         // Tuple2[String, Int]
pair._1                          // "Alice"
pair._2                          // 30

val triple = ("Bob", 25, true)   // Tuple3[String, Int, Boolean]
triple._3                        // true
```

Tuples are accessed by position with `_1`, `_2`, `_3`, etc. Scala supports tuples up to 22 elements, though anything past three or four is usually better expressed as a case class (more on that in the Case Classes notes).

We can also destructure a tuple by pattern matching it on the left side of `=`:

```scala
val (name, age) = ("Alice", 30)
// name = "Alice", age = 30
```

### Tuples in Spark

Tuples appear constantly in Spark, especially in **pair RDDs** (RDDs of key-value tuples) and in transformations that return paired data:

```scala
val words = List("apple", "banana", "cherry")
val byLength = words.map(w => (w, w.length))
// List(("apple", 5), ("banana", 6), ("cherry", 6))
```

The same shape — `(key, value)` tuples — is what powers Spark operations like `reduceByKey` and `groupByKey`.

---

## Collection Conversions

Moving between collection types is common, especially when interfacing with Spark. The pattern is `.toX`:

```scala
val list = List(1, 2, 3)

list.toSeq        // Seq(1, 2, 3)
list.toArray      // Array(1, 2, 3)
list.toSet        // Set(1, 2, 3)
list.toVector     // Vector(1, 2, 3)
```

For maps, the source needs to be a collection of pairs (tuples of size 2):

```scala
val pairs = List(("a", 1), ("b", 2), ("c", 3))
pairs.toMap       // Map("a" -> 1, "b" -> 2, "c" -> 3)
```

These conversions matter when working with Spark. For example, `collect()` on a `Dataset` returns an `Array`, and we often want to convert it to a `List` or `Map` for local processing:

```scala
val results: Array[Row] = spark.sql("SELECT id, name FROM users").collect()
val asList = results.toList
```

Conversely, when constructing Spark datasets from in-memory data, we typically start with a `Seq` or `List` and call `.toDS` or `.toDF`:

```scala
import spark.implicits._
val data = Seq(("Alice", 30), ("Bob", 25)).toDF("name", "age")
```

---

## Common Operations

Most Scala collections share a consistent set of operations. These are the same names we know from Spark, because Spark borrowed from Scala:

```scala
val nums = List(3, 1, 4, 1, 5, 9, 2, 6)

nums.size                         // 8
nums.isEmpty                      // false
nums.contains(4)                  // true
nums.distinct                     // List(3, 1, 4, 5, 9, 2, 6)
nums.sorted                       // List(1, 1, 2, 3, 4, 5, 6, 9)
nums.reverse                      // List(6, 2, 9, 5, 1, 4, 1, 3)
nums.take(3)                      // List(3, 1, 4)
nums.drop(3)                      // List(1, 5, 9, 2, 6)
nums.sum                          // 31
nums.max                          // 9
nums.min                          // 1
nums.zip(List("a","b","c"))       // List((3,"a"), (1,"b"), (4,"c"))
```

All of these are non-destructive — they return new collections, leaving the original alone. This is the pattern we'll see throughout Spark transformations as well.
