# Collections in Depth

Scala's collections library is large, consistent, and one of the most polished parts of the standard library. So far we've used `List`, `Seq`, `Map`, and `Set` casually. Here we'll look at the structure behind those names — the hierarchy, the immutable/mutable split, the trade-offs between similar-looking types, and the lazy variants that defer work.

---

## The Collection Hierarchy

All Scala collections share a common shape, organized into a hierarchy of traits:

```
              Iterable
                 |
        ---------+---------
        |        |        |
       Seq      Set      Map
        |
   ---+----
   |      |
LinearSeq IndexedSeq
   |          |
  List      Vector, ArrayBuffer, ...
```

A few of the key traits:

- **`Iterable`** — the most general; anything that produces an iterator. Provides `foreach`, `map`, `filter`, `foldLeft`, etc.
- **`Seq`** — an ordered collection, accessed by index (or at least by position). `apply(i)` returns the element at position `i`.
- **`LinearSeq`** vs **`IndexedSeq`** — the split between sequences optimized for head/tail access (`List`) and those optimized for random access (`Vector`, `Array`).
- **`Set`** — unordered, no duplicates. Membership testing in roughly constant time.
- **`Map`** — key/value pairs, no duplicate keys. Lookup in roughly constant time.

In application code, we usually write the most general type that fits — `Seq[T]` for "an ordered collection of `T`", `Map[K, V]` for "a key-value mapping" — and let the concrete type be chosen at construction. That keeps method signatures flexible.

The whole hierarchy supports the same core methods: `map`, `flatMap`, `filter`, `foldLeft`, `foldRight`, `groupBy`, `partition`, `take`, `drop`, `zip`, and many others. Once we know the methods, switching between collection types is mostly just choosing the right constructor.

---

## Mutable vs Immutable

Scala has two parallel collection packages. **Immutable** collections (`scala.collection.immutable`) are the default — they're imported automatically, and `List`, `Set`, `Map`, `Vector` all refer to the immutable versions:

```scala
val xs = List(1, 2, 3)
val ys = xs :+ 4              // xs is unchanged; ys is a new list
```

**Mutable** collections (`scala.collection.mutable`) require an explicit import:

```scala
import scala.collection.mutable

val buf = mutable.ArrayBuffer(1, 2, 3)
buf += 4                      // buf is modified in place
```

The convention is **immutable by default**. Mutable collections are useful in tight loops or when building up a result, but at the API boundary we usually return immutable types so callers can pass them around freely. In Spark especially, mutable shared state is a liability — workers serialize and copy data across the cluster, and mutation that "worked" locally can quietly produce wrong results once distributed.

A useful intermediate pattern: build with a mutable buffer, return as immutable.

```scala
def collectMatching(xs: List[Int]): Seq[Int] = {
  val buf = mutable.ArrayBuffer.empty[Int]
  xs.foreach { x => if (x % 2 == 0) buf += x }
  buf.toSeq            // returned as an immutable view
}
```

That said, idiomatic Scala usually expresses this with `xs.filter(_ % 2 == 0)` and skips the buffer entirely. Reach for mutability only when the alternative is genuinely worse.

---

## `Vector` vs `List`

Both `Vector` and `List` are immutable sequences, but they have very different performance profiles. The right choice depends on how we use them:

- **`List`** is a singly linked list. Prepending an element (`x :: xs`) is constant time. Indexing (`xs(100)`) is linear — it walks from the head. Best for recursion, pattern matching, and head/tail processing.
- **`Vector`** is a tree-based structure with effectively constant-time indexing, append, and update. Worse than `List` only for prepending, which is comparable but not optimized to the same degree.

```scala
val list:   List[Int]   = List(1, 2, 3)
val vector: Vector[Int] = Vector(1, 2, 3)

0 :: list                     // constant — fast
list :+ 4                     // linear — slow, copies the whole list

vector :+ 4                   // effectively constant
vector(1000)                  // effectively constant — would be slow on a List
```

Default to **`Vector`** for general-purpose sequences when we're not sure. Reach for **`List`** when we're explicitly doing head/tail recursion or pattern-matching on sequence structure — those are the cases where `List` shines and `Vector` is awkward.

The general `Seq[T]` trait lets us be agnostic in API signatures, and then choose the concrete type at the construction site based on access patterns.

---

## `LazyList`

A **`LazyList`** is a sequence whose elements are computed only as they're needed. The shape is the same as `List`, but the tail isn't evaluated until something asks for it. This lets us define potentially infinite sequences:

```scala
val naturals: LazyList[Int] = LazyList.from(1)        // 1, 2, 3, ... (infinite)

naturals.take(5).toList                               // List(1, 2, 3, 4, 5)
```

`take(5)` only forces five elements; the rest of `naturals` is never computed. We can chain transformations and they remain lazy until we collect the result:

```scala
val firstTenSquares = LazyList.from(1).map(n => n * n).take(10).toList
// List(1, 4, 9, ..., 100)
```

`LazyList` replaces the older `Stream` (which was deprecated in Scala 2.13). It's useful when we want to express a computation declaratively over a sequence and only "pay" for the elements we actually use. It's *not* a good fit for finite collections we'll process to the end — the lazy structure adds overhead, and a `Vector` or `List` is faster.

A subtle gotcha: `LazyList` **memoizes** computed elements. If we hold onto the head of a long lazy list, the computed prefix stays in memory. For genuinely infinite or very long sequences, work with the iterator from `LazyList` and don't keep a reference to the original.

---

## Views

A **view** is a non-strict version of a collection. Operations on a view aren't applied immediately — they're recorded and only run when we materialize back to a strict collection:

```scala
val xs = List(1, 2, 3, 4, 5)

val result = xs.view
  .map(_ * 2)
  .filter(_ > 5)
  .toList

// result: List(6, 8, 10)
```

Without `.view`, each step would build an intermediate list:

```scala
xs.map(_ * 2).filter(_ > 5).toList
// builds an intermediate list of [2, 4, 6, 8, 10] before filtering
```

With the view, the operations fuse — each element is doubled and filtered in a single pass, and only the final results are stored.

Views are most worth using when we're chaining several transformations over a large collection and only need the final result. For short pipelines or small collections, the overhead isn't worth it. Spark's whole DataFrame model is essentially this idea pushed across a cluster — operations are recorded as a plan and only execute when an action (like `.collect()` or `.write`) materializes the result.

---

## Specialized Collections

A few collection types are worth knowing by name even if we don't reach for them every day:

- **`Range`** — `1 to 10`, `0 until n`. A lightweight integer sequence with no actual storage; computed on the fly. Returned by `to` and `until`.
- **`ArrayBuffer`** — mutable, indexed, growable. The Scala equivalent of Java's `ArrayList`. Use when building up a sequence where size isn't known upfront.
- **`Array`** — Scala's wrapper around the JVM's primitive array. Mutable, fixed length, dense storage. Worth using when we need raw speed or interop with Java APIs that expect arrays. Otherwise prefer `Vector` or `List` for safety.
- **`Set` and `Map` variants** — `HashSet`/`HashMap` (default for unordered fast lookup), `TreeSet`/`TreeMap` (sorted), `LinkedHashSet`/`LinkedHashMap` (preserve insertion order), `ListMap` (small maps).
- **`Stream`** — the older lazy sequence type, deprecated in favor of `LazyList`. We may see it in older code; treat it as a synonym.

The choice between specialized types usually matters for performance, not correctness — most code can be written against `Seq`, `Set`, or `Map` and only specialize the concrete type when profiling tells us it matters.
