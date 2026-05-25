# Immutable vs Mutable Data Structures

We've already seen that `val` makes a reference immutable. But the reference and the data structure it points to are separate concerns. For truly immutable data, we need immutable collections — and Scala makes these the default.

---

## The Two Collection Packages

Scala's standard library organizes collections into two parallel hierarchies:

- **`scala.collection.immutable`** — Imported by default. `List`, `Vector`, `Map`, `Set` all refer to immutable versions unless we say otherwise.
- **`scala.collection.mutable`** — Requires an explicit import. Contains `ArrayBuffer`, `mutable.Map`, `mutable.Set`, etc.

```scala
// These are immutable (default):
val names = List("Alice", "Bob")
val scores = Map("math" -> 95)

// These are mutable (explicit import):
import scala.collection.mutable
val buffer = mutable.ArrayBuffer(1, 2, 3)
val lookup = mutable.Map("a" -> 1)
```

---

## How Immutable Collections Work

Immutable collections don't change in place. Every "modification" returns a new collection, leaving the original untouched:

```scala
val original = List(1, 2, 3)
val updated = original :+ 4       // List(1, 2, 3, 4) — new list
val filtered = original.filter(_ > 1)  // List(2, 3) — new list

// original is still List(1, 2, 3)
```

Under the hood, immutable collections use **structural sharing** — the new collection reuses as much of the old structure as possible rather than copying everything. Prepending to a `List` with `::` is O(1) because the new list just points to the old list as its tail.

---

## Common Immutable Collections

| Collection | Characteristics | Best For |
|---|---|---|
| `List` | Singly linked list. Fast prepend O(1), slow random access O(n) | Sequential processing, head/tail operations |
| `Vector` | Balanced tree. Effectively O(1) for access, append, prepend | General purpose, when you need indexed access |
| `Map` | Hash trie. O(~1) lookup, insertion, deletion | Key-value associations |
| `Set` | Hash trie. O(~1) membership check | Uniqueness, membership tests |
| `Range` | Lazy sequence of integers. No storage overhead | Loops, generating sequences |

---

## Common Mutable Collections

| Collection | Characteristics | Best For |
|---|---|---|
| `ArrayBuffer` | Resizable array. Amortized O(1) append, O(1) random access | Building up a collection incrementally |
| `mutable.Map` | Hash map with in-place updates | Counters, caches, lookup tables that change |
| `mutable.Set` | Hash set with in-place updates | Tracking seen elements, deduplication |
| `Array` | Fixed-size, JVM-native array. Fastest indexed access | Performance-critical code, interop with Java |

---

## Performance Trade-offs

Immutable collections pay a cost for creating new instances on every operation. But the cost is often smaller than expected:

- **Structural sharing** means most of the data isn't actually copied.
- **The JVM's garbage collector** is optimized for short-lived objects, which is exactly what immutable operations produce.
- **In distributed systems (Spark)**, immutable data is the norm anyway — data is serialized and sent across the network, so in-place mutation doesn't help.

Where mutability has a clear advantage:

- **Tight inner loops** building up a result incrementally — an `ArrayBuffer` with `+=` is faster than repeatedly creating new immutable `List`s.
- **Large collections with many small updates** — the overhead of structural sharing can add up.

---

## A Common Pattern: Mutable Locally, Immutable Externally

Idiomatic Scala often uses mutable structures as a local implementation detail, then converts to immutable for the result:

```scala
def buildLookup(pairs: List[(String, Int)]): Map[String, Int] = {
  val builder = mutable.Map.empty[String, Int]
  for ((key, value) <- pairs) {
    builder(key) = value
  }
  builder.toMap  // Convert to immutable Map before returning
}
```

The mutable `Map` never escapes the method — callers only see the immutable result. This gives us the performance of mutation during construction and the safety of immutability everywhere else.

---

## Converting Between Mutable and Immutable

```scala
import scala.collection.mutable

// Immutable to mutable
val immutableList = List(1, 2, 3)
val mutableBuffer = immutableList.to(mutable.ArrayBuffer)

// Mutable to immutable
val buffer = mutable.ArrayBuffer(4, 5, 6)
val frozenList = buffer.toList
val frozenVec = buffer.toVector
```

These conversions create copies — changes to one don't affect the other.

---

## Why This Matters for Spark

Spark is fundamentally built around immutable data. RDDs, DataFrames, and DataSets are all immutable — every transformation produces a new one. Understanding and being comfortable with immutable collections in regular Scala makes Spark's programming model feel natural rather than restrictive.
