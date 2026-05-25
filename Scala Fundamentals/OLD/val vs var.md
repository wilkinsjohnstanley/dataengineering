# val vs var

Scala has two keywords for declaring variables: **`val`** and **`var`**. The distinction is simple but foundational — it shapes how we write Scala code and is especially important in distributed computing with Spark.

---

## val — Immutable

A `val` is a value that cannot be reassigned after initialization. Think of it as a `final` variable in Java.

```scala
val name = "Alice"
val count = 42

// This won't compile:
// name = "Bob"  // Error: reassignment to val
```

Once a `val` is set, it's set. The compiler enforces this — attempting to reassign a `val` is a compile-time error, not a runtime exception.

---

## var — Mutable

A `var` is a variable that can be reassigned.

```scala
var total = 0
total = total + 10  // This is fine
total += 5          // Also fine
```

`var` behaves like a typical variable in most languages. It can be pointed at a new value at any time.

---

## Why Immutability Is the Default

Scala strongly favors `val` over `var`, and idiomatic Scala code uses `val` almost everywhere. There are practical reasons for this:

**Easier to reason about.** When a value can't change, you don't need to track where it might have been modified. In a 500-line file, knowing that `val config = loadConfig()` will always hold the same reference eliminates an entire class of bugs.

**Thread safety.** Immutable values are inherently safe to share across threads — no locks, no race conditions, no synchronization needed. This is critical in Spark, where data is processed across multiple threads and machines simultaneously.

**Functional programming alignment.** Functional programming is built on the idea of transforming data rather than mutating it. Using `val` pushes us toward writing transformations (create new values from old ones) rather than mutations (change existing values in place).

---

## Immutable Reference vs. Immutable Content

An important nuance: `val` makes the **reference** immutable, not necessarily the **contents**. If the object itself is mutable, its internals can still change.

```scala
import scala.collection.mutable.ArrayBuffer

val items = ArrayBuffer(1, 2, 3)
items += 4          // This works — we're modifying the buffer's contents
// items = ArrayBuffer(5, 6)  // This fails — we can't reassign the reference
```

The `val` prevents us from pointing `items` at a different `ArrayBuffer`, but it doesn't prevent us from adding elements to the existing one. To get truly immutable data, we need to pair `val` with an immutable data structure (like `List` or `Vector`).

---

## Type Annotations

Both `val` and `var` support optional type annotations. Scala can usually infer the type, but explicit annotations are sometimes clearer:

```scala
val age = 30              // Compiler infers Int
val age: Int = 30         // Explicit — same result

var balance = 100.50      // Compiler infers Double
var balance: Double = 100.50
```

Explicit types are required when the compiler can't infer (such as with method return types in recursive methods) or when you want to be specific about a type (e.g., declaring `Double` when the compiler might infer `Int`).

---

## When to Use var

`var` isn't forbidden — it's just not the first choice. Situations where `var` is reasonable:

- **Local accumulation in a tight loop** where the performance cost of creating new immutable structures matters.
- **Interacting with Java APIs** that expect mutable state.
- **Simple counters or flags** in imperative-style code where the scope is small and clear.

The general rule: start with `val`. If you genuinely need mutability, use `var` — but keep its scope as small as possible.
