# Lab 2: Collections

In this lab you'll work with Scala's core collection types — `List`, `Map`, and tuples — and use the higher-order methods (`map`, `filter`, `groupBy`) that the Spark API is built on top of.

The first five exercises are fully guided. At the end you'll have two challenges: a word frequency counter and a department salary aggregator.

## Setup

Create a file `Lab2.scala` with the usual skeleton:

```scala
object Lab2 {
  def main(args: Array[String]): Unit = {
    // We'll add code here as we go
  }
}
```

Compile and run as before:

```bash
scalac Lab2.scala
scala Lab2
```

---

## Exercise 1: Building a `List` and a `Map`

Inside `main`, create a list of integers and a map of string-to-int. Print them.

```scala
val numbers = List(10, 20, 30, 40, 50)
println(numbers)

val ages = Map("Alice" -> 30, "Bob" -> 25, "Carol" -> 35)
println(ages)

println(s"Alice is ${ages("Alice")} years old")
```

**What to notice:**
- `List(...)` and `Map(...)` are factory constructors — no `new` keyword.
- These are **immutable** by default. There's no `add` or `put` that mutates them in place.
- `"Alice" -> 30` is shorthand for the tuple `("Alice", 30)`. Maps are built from key-value tuples.
- `ages("Alice")` looks up the value by key. Throws if the key is missing — we'll see safer ways later.

Run it. You should see the list, the map, and the lookup result.

---

## Exercise 2: `.map` and `.filter` with a Lambda

Transform and filter the list of numbers.

```scala
val doubled = numbers.map(n => n * 2)
println(doubled)

val bigOnes = numbers.filter(n => n > 25)
println(bigOnes)
```

**What to notice:**
- `n => n * 2` is a **lambda** (anonymous function). Reads as "given `n`, produce `n * 2`."
- `.map` applies the lambda to each element, producing a new collection of the same size.
- `.filter` keeps only elements for which the lambda returns `true`.
- The original `numbers` is unchanged — these methods return new collections.

Run it. Output:
```
List(20, 40, 60, 80, 100)
List(30, 40, 50)
```

---

## Exercise 3: Underscore Shorthand

When a lambda just uses its argument once in order, you can replace it with `_`.

```scala
val doubledShort = numbers.map(_ * 2)
val bigOnesShort = numbers.filter(_ > 25)
val sum = numbers.reduce(_ + _)

println(doubledShort)
println(bigOnesShort)
println(s"Sum: $sum")
```

**What to notice:**
- `_ * 2` means the same as `n => n * 2`.
- `_ + _` means `(a, b) => a + b`. Each `_` is a separate placeholder, used in order.
- This shorthand only works when each argument is used exactly once, in order. Anything more complex needs the explicit lambda form.
- `.reduce` combines all elements pairwise into a single result — `_ + _` here means "sum them all."

Run it. Output:
```
List(20, 40, 60, 80, 100)
List(30, 40, 50)
Sum: 150
```

---

## Exercise 4: Working with Tuples

Tuples group a fixed number of values of (possibly) different types. They show up everywhere in Scala — and especially in Spark pair RDDs.

```scala
val person = ("Alice", 30)
println(person._1)  // "Alice"
println(person._2)  // 30

val people = List(
  ("Alice", 30),
  ("Bob", 25),
  ("Carol", 35)
)

val names = people.map(_._1)
println(names)

val adults = people.filter(_._2 >= 30)
println(adults)
```

**What to notice:**
- `("Alice", 30)` creates a `Tuple2[String, Int]`. Access fields by position with `._1`, `._2`, etc. (1-indexed, not 0-indexed.)
- `_._1` is the underscore shorthand for "take the input and return its first element." Reads weirdly the first time.
- Tuples preview how pair RDDs work in Spark: lots of `(key, value)` shapes flowing through transformations.

Run it. Output:
```
Alice
30
List(Alice, Bob, Carol)
List((Alice,30), (Carol,35))
```

---

## Exercise 5: Collection Conversions

You'll often need to switch between collection types — for example, taking the result of a Spark operation and turning it into a `List` or `Map` for local use.

```scala
val numList = List(1, 2, 3, 4, 5)

val numArray = numList.toArray
val numSet = numList.toSet
val numSeq = numList.toSeq

println(numArray.mkString(", "))  // Array doesn't print nicely on its own
println(numSet)
println(numSeq)

// Building a Map from a list of tuples
val pairs = List(("a", 1), ("b", 2), ("c", 3))
val asMap = pairs.toMap
println(asMap)
println(asMap("b"))
```

**What to notice:**
- `.toArray`, `.toSet`, `.toSeq`, `.toList`, `.toMap` are all available on most collections.
- `Array` is a special case — it's a JVM array, doesn't print like other collections. Use `.mkString(", ")` to format it.
- `.toMap` only works if the collection contains tuples (key-value pairs). Otherwise the compiler will reject it.
- Duplicate keys in `.toMap` silently overwrite — last one wins.

Run it. Output:
```
1, 2, 3, 4, 5
HashSet(5, 1, 2, 3, 4)
List(1, 2, 3, 4, 5)
Map(a -> 1, b -> 2, c -> 3)
2
```
(The `Set` order may vary — sets aren't ordered.)

---

## Challenge 1: Word Frequency Counter

Write a function that takes a sentence (a `String`) and returns a `List[(String, Int)]` of word counts, sorted from most frequent to least.

```scala
def wordFrequency(sentence: String): List[(String, Int)] = {
  // your code here
}
```

Test with:
```scala
val sentence = "the quick brown fox jumps over the lazy dog the fox is quick"
println(wordFrequency(sentence))
```

**Hints:**
- `sentence.split(" ")` returns an `Array[String]`. You may want to `.toList` it.
- `.groupBy(identity)` groups equal elements together, producing a `Map[String, List[String]]`.
- For each entry, the count is the size of the grouped list — try `.map { case (word, occurrences) => (word, occurrences.size) }`.
- `.toList` to convert the Map to a list of tuples.
- `.sortBy(-_._2)` sorts by the second element of each tuple in descending order. (The negative sign flips the sort.)

**Expected output (order of ties may vary):**
```
List((the,3), (quick,2), (fox,2), (brown,1), (jumps,1), (over,1), (lazy,1), (dog,1), (is,1))
```

This is essentially the canonical Spark "word count" example, but on a local collection. When you get to Spark, the same logic will run distributed across a cluster — same shape, same methods.

---

## Challenge 2: Average Salary by Department

Given a list of employees as `(name, department, salary)` tuples, compute the average salary per department. Return a `Map[String, Double]`.

```scala
def avgSalaryByDept(employees: List[(String, String, Double)]): Map[String, Double] = {
  // your code here
}
```

Test with:
```scala
val employees = List(
  ("Alice",   "Engineering", 95000.0),
  ("Bob",     "Engineering", 85000.0),
  ("Carol",   "Sales",       70000.0),
  ("Dan",     "Sales",       75000.0),
  ("Eve",     "Engineering", 105000.0),
  ("Frank",   "HR",          60000.0)
)

println(avgSalaryByDept(employees))
```

**Hints:**
- `.groupBy(_._2)` groups by the department (the second element of each tuple). You'll get a `Map[String, List[(String, String, Double)]]`.
- `.map { case (dept, rows) => ... }` lets you destructure each group.
- For each group, you need the average salary: sum the third element of each tuple, then divide by the count. `rows.map(_._3).sum / rows.size` gets you there.
- The final `.map` on a `Map` returns a `Map`, so you don't need to convert.

**Expected output:**
```
Map(Engineering -> 95000.0, Sales -> 72500.0, HR -> 60000.0)
```

This is the local-collection version of what you'll write in Spark as `df.groupBy("department").agg(avg("salary"))`. Same operation, same mental model — just running on one machine instead of a cluster.