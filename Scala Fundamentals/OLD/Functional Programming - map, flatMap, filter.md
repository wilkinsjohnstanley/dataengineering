# Functional Programming: map, flatMap, filter

**`map`**, **`flatMap`**, and **`filter`** are the core higher-order functions in Scala. They transform collections by applying functions to elements — no manual loops, no index tracking, no mutation. These same patterns carry directly into Spark, where we apply transformations to distributed datasets.

---

## Higher-Order Functions

A **higher-order function** is a function that takes another function as a parameter or returns one. `map`, `flatMap`, and `filter` all take a function that describes *what to do with each element*, while the collection handles *how to iterate*.

```scala
val numbers = List(1, 2, 3, 4, 5)

// 'map' takes a function Int => Int
numbers.map(n => n * 2)   // List(2, 4, 6, 8, 10)
```

---

## map

**`map`** applies a function to every element and returns a new collection with the results. The output collection has the same size as the input.

```scala
val names = List("alice", "bob", "carol")

names.map(name => name.toUpperCase)    // List("ALICE", "BOB", "CAROL")
names.map(name => name.length)         // List(5, 3, 5)
```

**Shorthand with `_`:** When the function uses its parameter exactly once, we can use `_` as a placeholder:

```scala
names.map(_.toUpperCase)   // Same as above
names.map(_.length)        // Same as above
```

`map` works on all collection types, not just `List`:

```scala
val scores = Map("math" -> 85, "science" -> 92)
scores.map { case (subject, score) => (subject, score + 5) }
// Map("math" -> 90, "science" -> 97)
```

---

## filter

**`filter`** keeps only the elements that satisfy a predicate (a function that returns `Boolean`). The output collection has the same or fewer elements than the input.

```scala
val numbers = List(1, 2, 3, 4, 5, 6)

numbers.filter(n => n % 2 == 0)   // List(2, 4, 6)
numbers.filter(_ > 3)             // List(4, 5, 6)
```

Related methods:

```scala
numbers.filterNot(_ > 3)     // List(1, 2, 3) — inverse of filter
numbers.partition(_ > 3)     // (List(4, 5, 6), List(1, 2, 3)) — splits into two lists
numbers.exists(_ > 4)        // true — at least one element passes
numbers.forall(_ > 0)        // true — all elements pass
numbers.find(_ > 3)          // Some(4) — first matching element, wrapped in Option
```

---

## flatMap

**`flatMap`** applies a function that returns a collection for each element, then flattens the results into a single collection. It's `map` followed by `flatten`.

```scala
val words = List("hello world", "foo bar")

words.map(_.split(" ").toList)      // List(List("hello", "world"), List("foo", "bar"))
words.flatMap(_.split(" ").toList)  // List("hello", "world", "foo", "bar")
```

The function passed to `flatMap` must return an iterable. `flatMap` then concatenates all the results:

```scala
val numbers = List(1, 2, 3)
numbers.flatMap(n => List(n, n * 10))   // List(1, 10, 2, 20, 3, 30)
```

`flatMap` is also how `Option` integrates with collections — it skips `None` values:

```scala
val inputs = List("1", "two", "3")
inputs.flatMap(s => scala.util.Try(s.toInt).toOption)
// List(1, 3) — "two" produced None, which was flattened out
```

---

## Chaining Operations

These functions can be chained together to build up a data transformation pipeline:

```scala
case class Sale(product: String, amount: Double, region: String)

val sales = List(
  Sale("Widget", 29.99, "North"),
  Sale("Gadget", 49.99, "South"),
  Sale("Widget", 15.00, "North"),
  Sale("Gadget", 99.99, "North")
)

val result = sales
  .filter(_.region == "North")
  .map(_.amount)
  .sum
// 144.98
```

Each step is a discrete transformation — filter to the region we want, extract the amounts, sum them up. The data flows through the chain, and each step is easy to read and test independently.

---

## Avoiding Side Effects

A **side effect** is anything a function does besides computing its return value — printing to the console, writing to a file, modifying an external variable. Functional programming prefers **pure functions** that only take inputs and return outputs.

```scala
// Side effect — modifying external state:
var total = 0
numbers.foreach(n => total += n)   // Works, but not functional

// Pure transformation — no external mutation:
val total = numbers.sum            // Better
```

`foreach` exists for when we intentionally want side effects (logging, writing output), but for data transformations, prefer `map`, `flatMap`, and `filter`.

---

## reduce and fold

Two more common functional operations for aggregation:

**`reduce`** combines elements pairwise using a binary function:

```scala
val numbers = List(1, 2, 3, 4)
numbers.reduce((a, b) => a + b)   // 10
numbers.reduce(_ + _)             // 10 — shorthand
```

**`foldLeft`** is like `reduce` but takes an initial accumulator value:

```scala
numbers.foldLeft(0)(_ + _)        // 10
numbers.foldLeft("")((acc, n) => acc + n.toString)  // "1234"
```

`foldLeft` is more flexible because it can return a different type than the elements.

---

## Why This Matters

These patterns are not just Scala idioms — they're the foundation of how Spark works. A Spark pipeline is a chain of `map`, `filter`, `flatMap`, `reduce`, and `groupBy` operations applied to distributed collections. Learning them on regular Scala collections means the transition to Spark transformations is straightforward.
