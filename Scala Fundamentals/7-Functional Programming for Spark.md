# Functional Programming for Spark

Spark's API is built on the same handful of higher-order functions that Scala's collections use: `map`, `flatMap`, `filter`, `reduce`. If we're comfortable with these on local collections, the leap to Spark transformations is short — the API surface looks nearly identical. This section covers those operations, plus `Option` for safely handling missing data and the pattern matching basics we need to destructure tuples and case classes.

---

## `map`

**`map`** transforms each element in a collection by applying a function. The result is a new collection of the same shape, with each element replaced by the function's output.

```scala
val nums = List(1, 2, 3, 4, 5)
nums.map(x => x * 2)       // List(2, 4, 6, 8, 10)
nums.map(_ * 2)            // Same — underscore shorthand
```

The result type can differ from the input type — `map` over `List[Int]` with a `String`-returning function gives a `List[String]`:

```scala
val numbers = List(1, 2, 3)
numbers.map(n => s"item-$n")   // List("item-1", "item-2", "item-3")
```

In Spark, `map` works the same way on Datasets and RDDs — applying a function to every row.

---

## `flatMap`

**`flatMap`** is `map` followed by flattening. The function we pass returns a collection for each element, and `flatMap` concatenates all those collections into a single flat result.

```scala
val words = List("hello world", "scala spark")
words.flatMap(_.split(" "))
// List("hello", "world", "scala", "spark")
```

Compare that to plain `map`, which would give us a list of lists:

```scala
words.map(_.split(" "))
// List(Array("hello", "world"), Array("scala", "spark"))
```

`flatMap` is what we want when each input produces zero, one, or many outputs. The classic example is splitting lines into words for a word-count job.

---

## `filter`

**`filter`** keeps the elements for which a predicate returns `true`:

```scala
val nums = List(1, 2, 3, 4, 5, 6)
nums.filter(_ % 2 == 0)    // List(2, 4, 6)
```

The function we pass must return `Boolean`. As with `map`, the result is a new collection — `filter` doesn't modify the original.

---

## `reduce`

**`reduce`** combines all elements into a single value by repeatedly applying a binary function:

```scala
val nums = List(1, 2, 3, 4, 5)
nums.reduce((a, b) => a + b)   // 15
nums.reduce(_ + _)             // Same — underscore shorthand
nums.reduce(_ max _)           // 5 — finds the maximum
```

`reduce` works through the collection element by element, accumulating a running result. The function it takes is `(accumulator, nextElement) => newAccumulator`.

A few related operations come up often:

- **`sum`**, **`max`**, **`min`** — convenience methods that wrap common reductions.
- **`fold`** and **`foldLeft`** — like `reduce`, but with an explicit starting value (so they work on empty collections).

```scala
val nums = List.empty[Int]
nums.reduce(_ + _)          // Throws: empty collection
nums.fold(0)(_ + _)         // 0 — safe, uses the seed
```

---

## `Option`: Handling Missing Data Safely

Scala doesn't avoid `null` entirely — it can come back from Java APIs — but in idiomatic Scala code we use **`Option`** to represent values that may or may not be present. An `Option[T]` is one of two things:

- **`Some(value)`** — a present value
- **`None`** — no value

```scala
val maybeName: Option[String] = Some("Alice")
val nothing: Option[String] = None
```

We see `Option` returned from any operation that might not produce a result:

```scala
val ages = Map("Alice" -> 30, "Bob" -> 25)
ages.get("Alice")    // Some(30)
ages.get("Carol")    // None
```

The whole point of `Option` is that the type signature **forces us to acknowledge** the missing case. We can't accidentally use a `None` as if it were a value — the compiler won't let us.

### Working with Options

The most common ways to handle an `Option`:

**Provide a default with `getOrElse`:**

```scala
ages.get("Carol").getOrElse(0)   // 0 — falls back if None
```

**Transform with `map`:**

```scala
ages.get("Alice").map(_ + 1)     // Some(31)
ages.get("Carol").map(_ + 1)     // None — map on None stays None
```

**Pattern match:**

```scala
ages.get("Alice") match {
  case Some(age) => s"Age is $age"
  case None      => "Unknown"
}
```

**Chain with `flatMap`** when each step might also return an `Option`:

```scala
def lookup(name: String): Option[Int] = ages.get(name)
def double(n: Int): Option[Int] = if (n > 0) Some(n * 2) else None

lookup("Alice").flatMap(double)  // Some(60)
```

`Option` is one of the most useful tools Scala gives us for writing safe, expressive code — and it's directly relevant to Spark, where missing values in source data are the rule rather than the exception.

---

## Pattern Matching Basics

We covered `match` for simple value matching in the Flow Control notes. The pattern that matters most for Spark work is **destructuring** — pulling tuples and case classes apart inside a `match`.

### Matching on Tuples

```scala
val pair = ("Alice", 30)

pair match {
  case (name, age) => s"$name is $age"
}
```

The `(name, age)` pattern binds the tuple's elements to local names. This shows up constantly when working with pair RDDs, where every element is a `(key, value)` tuple:

```scala
val results = List(("apple", 3), ("banana", 1), ("cherry", 2))
results.map { case (fruit, count) => s"$fruit x$count" }
// List("apple x3", "banana x1", "cherry x2")
```

Note the braces and `case` — when a function literal matches on a tuple, we use the `{ case ... => ... }` form.

### Matching on Case Classes

A case class pattern destructures the instance just like a tuple:

```scala
case class Sale(product: String, amount: Double, region: String)

def describe(s: Sale): String = s match {
  case Sale(p, a, "North") if a > 100 => s"Big northern sale of $p"
  case Sale(p, _, region)             => s"$p sold in $region"
}
```

Each field becomes a name we can reference in the result. Use `_` to ignore fields we don't need. Add `if` for guards.

### Matching on `Option`

A common shape:

```scala
def greet(maybeName: Option[String]): String = maybeName match {
  case Some(name) => s"Hello, $name"
  case None       => "Hello, friend"
}
```

`Some` and `None` are themselves implemented as case classes (well, `Some` is — `None` is an object), so the same pattern syntax works.

---

## Tying It Back to Spark

Everything we've covered here applies to Spark data with the same syntax. A Spark `Dataset[Sale]` supports `.map`, `.filter`, `.flatMap`, `.reduce`, and pattern matching inside transformations:

```scala
val sales: Dataset[Sale] = ...

val totalsByRegion = sales
  .map(s => (s.region, s.amount))
  .rdd
  .reduceByKey(_ + _)
  .collect()
  .toMap
```

The same combinators we use on a `List` of a few elements scale up to a Dataset of billions of rows running across a cluster. That consistency — local Scala collections and distributed Spark datasets sharing an API — is the central reason Scala fits Spark so well.
