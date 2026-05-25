# Arrays and Collections

Scala has a rich collections library with distinct types for different use cases. Coming from Python, the main adjustment is that Scala collections are typed (a `List[Int]` can only hold integers) and that immutable collections are the default.

---

## Array

**`Array`** is a fixed-size, mutable, indexed sequence. It maps directly to a Java array under the hood, so it's the most performant option for indexed access.

```scala
val numbers = Array(1, 2, 3, 4, 5)
numbers(0)          // 1 — access by index (parentheses, not brackets)
numbers(2) = 99     // Arrays are mutable — element assignment works
numbers.length      // 5 — size is fixed at creation
```

Arrays are mutable and fixed-length. We can change elements but can't add or remove them. Use `Array` when performance matters and the size is known upfront.

---

## List

**`List`** is an immutable, linked list. It's the default go-to collection in functional Scala.

```scala
val colors = List("red", "green", "blue")
colors.head         // "red" — first element
colors.tail         // List("green", "blue") — everything except the first
colors(1)           // "green" — indexed access (but O(n), not O(1))
```

Since `List` is immutable, operations return new lists rather than modifying the original:

```scala
val moreColors = "yellow" :: colors   // Prepend — List("yellow", "red", "green", "blue")
val combined = colors :+ "purple"     // Append — List("red", "green", "blue", "purple")
```

**Prepending (`::`) is O(1)**, while appending (`:+`) is O(n). This is a linked-list characteristic — if you need frequent appends, consider `Vector` instead.

---

## Vector

**`Vector`** is an immutable, indexed sequence with effectively constant-time access and updates. It's the general-purpose immutable collection when you need balanced read and write performance.

```scala
val nums = Vector(10, 20, 30)
nums(2)             // 30 — O(~1) indexed access
nums :+ 40          // Vector(10, 20, 30, 40) — efficient append
nums.updated(1, 25) // Vector(10, 25, 30) — returns a new Vector with index 1 changed
```

When in doubt between `List` and `Vector`, `Vector` is usually the safer choice for general use.

---

## Map

**`Map`** is an immutable collection of key-value pairs. Keys must be unique.

```scala
val ages = Map("Alice" -> 30, "Bob" -> 25, "Carol" -> 35)
ages("Alice")         // 30
ages.get("Dave")      // None — safe lookup returns Option[Int]
ages.getOrElse("Dave", 0)  // 0 — default if key not found
```

Adding and removing entries returns new Maps:

```scala
val updated = ages + ("Dave" -> 28)           // Adds a new entry
val removed = ages - "Bob"                     // Removes "Bob"
```

The `->` syntax is shorthand for creating a `Tuple2` — `"Alice" -> 30` is the same as `("Alice", 30)`.

---

## Set

**`Set`** is an immutable collection of unique elements with no guaranteed ordering.

```scala
val tags = Set("scala", "spark", "jvm")
tags.contains("spark")   // true
tags + "kafka"           // Set("scala", "spark", "jvm", "kafka")
tags - "jvm"             // Set("scala", "spark")
```

Sets are useful for membership checks and deduplication. Adding a duplicate element is a no-op.

---

## Tuple

**`Tuple`** holds a fixed number of elements of potentially different types. Tuples aren't really collections — they're typed containers for grouping values.

```scala
val pair = ("Alice", 30)       // Tuple2[String, Int]
pair._1                        // "Alice"
pair._2                        // 30

val triple = ("Bob", 25, true) // Tuple3[String, Int, Boolean]
```

Tuples are convenient for returning multiple values from a method or for intermediate groupings. Scala supports tuples up to 22 elements, though anything beyond 3–4 is usually better served by a case class.

---

## Mutable Variants

All of the collections above have mutable counterparts in `scala.collection.mutable`:

```scala
import scala.collection.mutable

val buf = mutable.ArrayBuffer(1, 2, 3)
buf += 4                    // ArrayBuffer(1, 2, 3, 4)
buf -= 2                    // ArrayBuffer(1, 3, 4)

val dict = mutable.Map("a" -> 1)
dict("b") = 2               // Adds in place
dict("a") = 10              // Updates in place
```

Immutable collections are imported by default. Mutable ones require an explicit import. This is intentional — Scala nudges us toward immutability.

---

## Common Operations

Most collections share a consistent set of operations:

```scala
val nums = List(3, 1, 4, 1, 5, 9)

nums.size              // 6
nums.isEmpty           // false
nums.contains(4)       // true
nums.distinct          // List(3, 1, 4, 5, 9)
nums.sorted            // List(1, 1, 3, 4, 5, 9)
nums.reverse           // List(9, 5, 1, 4, 1, 3)
nums.take(3)           // List(3, 1, 4)
nums.drop(3)           // List(1, 5, 9)
nums.zip(List("a","b","c"))  // List((3,"a"), (1,"b"), (4,"c"))
```

These operations are non-destructive — they always return new collections, leaving the original unchanged.
