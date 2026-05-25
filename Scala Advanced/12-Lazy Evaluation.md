# Lazy Evaluation

By default, Scala is **strict** — expressions evaluate immediately, when we hit them. Sometimes we'd rather defer that evaluation: skip it if we don't need the result, or compute it once and cache it on first use. Scala has a few tools for that — `lazy val`, by-name parameters, and `LazyList` — that overlap in purpose but apply at different scopes.

---

## `lazy val`

A **`lazy val`** is a `val` whose right-hand side isn't evaluated until the first time the name is read. After that first read, the result is cached and subsequent reads return the same value:

```scala
lazy val expensive: Int = {
  println("computing...")
  Thread.sleep(1000)
  42
}

println("not yet")
println(expensive)        // "computing..." then 42
println(expensive)        // 42 (no recomputation)
```

`lazy val` is useful for:

- **Expensive initialization that may not be needed.** A configuration object that takes a while to load — only compute it if something actually uses it.
- **Breaking circular dependencies during construction.** Two `val`s that reference each other can be impossible to initialize in order; making one of them `lazy` lets the other complete first.
- **Hiding compute cost behind an API.** Callers see a regular field; the work happens on first access.

A few details worth knowing:

- The compiler synthesizes a thread-safe initialization check. The first reader runs the block; concurrent readers wait. There's a small per-access cost compared to a regular `val`.
- A `lazy val` whose initializer throws an exception is **not cached** — the next access tries again. This is sometimes what we want, sometimes not.
- We can't make a constructor parameter `lazy` directly, but we can declare a `lazy val` inside the class body that references the parameter.

---

## By-Name Parameters Revisited

We covered by-name parameters under **Advanced Functions**; they're worth a second mention here in the lazy-evaluation context.

A by-name parameter (`x: => Int`) defers evaluation: the argument expression is captured at the call site and re-evaluated *every time* the parameter is read inside the method.

```scala
def whenTrue(cond: Boolean)(body: => Unit): Unit =
  if (cond) body                // body is only evaluated if cond is true

whenTrue(false) { println("never runs") }
```

The contrast with `lazy val` matters:

- **`lazy val`** — evaluated **at most once** (on first access), result cached.
- **By-name parameter** — evaluated **every time it's referenced**, no caching.

A common pattern combines them: take a by-name parameter, immediately bind it to a `lazy val`, and use the `lazy val` from then on. That gives us deferred-and-cached evaluation:

```scala
def withCached[T](body: => T): T = {
  lazy val cached = body
  cached + cached     // body runs once; both reads return the same value
  ???
}
```

Without that, if we wrote `body + body`, the by-name `body` would run twice.

---

## `LazyList` for Lazy Sequences

A `LazyList` is the sequence-level analog of `lazy val`: each element is computed only when needed, and once computed, it's memoized. We covered the basics under **Collections in Depth**, but in a discussion of lazy evaluation it's worth pulling out the deferral story:

```scala
val ints: LazyList[Int] = LazyList.from(1)
val first10 = ints.take(10).toList     // computes 10 elements; the rest are never evaluated
```

The whole `LazyList` is conceptually infinite. We pay only for what we observe.

We can build a `LazyList` directly with the `#::` constructor, which mirrors `::` on `List` but doesn't evaluate the tail until needed:

```scala
def naturalsFrom(n: Int): LazyList[Int] = n #:: naturalsFrom(n + 1)

naturalsFrom(1).take(5).toList         // List(1, 2, 3, 4, 5)
```

The recursion looks infinite, but only the first five elements are ever computed. Each call to `#::` defers the next call until something asks for it.

---

## When to Use Lazy Evaluation

Lazy evaluation is a sharp tool. The good cases:

- **Optional expensive work.** A diagnostic computation that we only need if something fails. Wrap it in a `lazy val` or pass it by name.
- **Custom control structures.** Methods that look like `if`, `while`, or `try` are usually built with by-name parameters so the call site reads naturally.
- **Infinite or large generated sequences.** `LazyList.from(1)` is fine to define and trivially cheap until something forces elements.
- **Breaking initialization order constraints.** When a regular `val` would be evaluated too early in the class lifecycle, `lazy val` defers it past the danger zone.

The cases to avoid:

- **Routine values that we'll always use.** A regular `val` is simpler and faster; the laziness adds overhead with no payoff.
- **Anywhere precise evaluation order matters for correctness.** Lazy fields run when first accessed, and that timing can be hard to reason about in concurrent code.
- **Side-effecting work as `lazy val`s.** The body runs once, but *when* it runs depends on the first access — easy to confuse readers about when the side effect happens.

The mental model: by default, write strict code; reach for laziness when there's a concrete reason. Most lazy-related bugs come from people choosing lazy as a default and then being surprised by when (or whether, or how often) the work actually runs.
