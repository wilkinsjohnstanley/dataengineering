# For Comprehensions Deep Dive

We've used `for` comprehensions for simple iteration and for chaining `Option`/`Try`/`Either`. The construct is more general than either of those uses suggests — it's syntactic sugar that desugars into calls to `map`, `flatMap`, `withFilter`, and `foreach`. Once we see the desugaring, the comprehension stops feeling like its own thing and starts looking like what it really is: a readable shorthand for nested combinator calls.

---

## Multiple Generators

A `for` comprehension can have any number of **generators** — clauses of the form `x <- expr`. Each subsequent generator iterates inside the previous one, like nested loops:

```scala
for {
  i <- 1 to 3
  j <- 1 to 3
} println(s"($i, $j)")
```

This produces the full cross-product: nine pairs. With `yield`, we get back a collection of those combinations:

```scala
val pairs = for {
  x <- List("a", "b")
  y <- List(1, 2)
} yield (x, y)
// List((a,1), (a,2), (b,1), (b,2))
```

Generators can also depend on previous ones — later generators see earlier bindings:

```scala
val triangle = for {
  i <- 1 to 3
  j <- 1 to i             // j depends on i
} yield (i, j)
// Vector((1,1), (2,1), (2,2), (3,1), (3,2), (3,3))
```

This shows up constantly when iterating over nested data — outer loop walks one structure, inner loop walks something derived from each outer element.

---

## Filters and Conditions

Inside a comprehension, an `if` clause filters out values:

```scala
val evenSquares = for {
  n <- 1 to 10
  if n % 2 == 0
} yield n * n
// Vector(4, 16, 36, 64, 100)
```

We can have multiple filters; they compose with logical AND:

```scala
val matched = for {
  n <- 1 to 100
  if n % 3 == 0
  if n % 5 == 0
} yield n
// Vector(15, 30, 45, 60, 75, 90)
```

We can also bind intermediate values with `=` (no `<-`). These aren't generators — they just let us name a sub-expression for clarity:

```scala
val results = for {
  n      <- 1 to 5
  square = n * n
  if square > 5
} yield (n, square)
// Vector((3,9), (4,16), (5,25))
```

Read it as: for each `n` in the range, compute `square`, keep only the ones where `square > 5`, and yield the pair.

---

## How `for` Desugars

The compiler rewrites every `for` comprehension into method calls. The translation rules are mechanical:

- A single generator with `yield` becomes **`map`**.
- Multiple generators with `yield` become **nested `flatMap`** calls, with the innermost as a `map`.
- An `if` filter becomes a **`withFilter`** call (or `filter` if `withFilter` isn't available).
- A `for` without `yield` becomes **`foreach`**.

Concretely:

```scala
for (x <- xs) yield f(x)
// becomes
xs.map(x => f(x))

for {
  x <- xs
  y <- ys
} yield (x, y)
// becomes
xs.flatMap(x => ys.map(y => (x, y)))

for {
  x <- xs
  if pred(x)
} yield f(x)
// becomes
xs.withFilter(x => pred(x)).map(x => f(x))

for (x <- xs) println(x)
// becomes
xs.foreach(x => println(x))
```

This desugaring is the thing to internalize. It explains why the comprehension works:

- Any type that has `map`, `flatMap`, and `withFilter` (or `filter`) can be used in a `for` comprehension. The compiler doesn't care if it's `List`, `Option`, `Future`, `Try`, `Either`, or anything else — as long as those methods exist.
- The order of generators matters for the same reason nested loops matter — the outer one drives the inner one.
- Mixing collection types in one comprehension fails because `flatMap` returns the same type as the receiver. `xs.flatMap(x => Some(x))` doesn't typecheck because `Some` isn't a `List`.

---

## Comprehensions Over Option, Either, Try

The same syntax that nests loops over collections also chains operations over **container types** like `Option`, `Either`, and `Try`. Each generator unwraps the container and passes the value to the next step. If any step returns the "empty" or "failed" case, the rest are skipped:

```scala
def parse(s: String): Option[Int]   = s.toIntOption
def positive(n: Int): Option[Int]   = if (n > 0) Some(n) else None
def reciprocal(n: Int): Option[Double] = if (n != 0) Some(1.0 / n) else None

val result: Option[Double] = for {
  n   <- parse("5")
  p   <- positive(n)
  r   <- reciprocal(p)
} yield r
// Some(0.2)
```

If `parse` returns `None`, neither `positive` nor `reciprocal` runs and the whole expression is `None`. The same logic applies to `Either` (skip on `Left`) and `Try` (skip on `Failure`). This is one of the highest-leverage uses of `for` in idiomatic Scala — it replaces what in other languages would be nested null checks, conditionals, or try/catch blocks with a flat pipeline.

A constraint worth repeating: every generator in a comprehension has to produce the same outer type. We can't mix `Option` and `Either` directly. When integrating across types, convert at the boundary:

```scala
def lookup(id: Int): Option[String]      = ???
def validate(s: String): Either[String, String] = ???

val out: Either[String, String] = for {
  raw <- lookup(42).toRight("not found")    // Option -> Either
  ok  <- validate(raw)
} yield ok
```

`Option.toRight(error)` turns `None` into `Left(error)` and `Some(x)` into `Right(x)`. Equivalents exist in the other direction (`Either.toOption`, `Try.toEither`, etc.).

---

## When to Reach for Comprehensions

Two situations make a comprehension clearly worth it:

- **Multiple generators** — three or more nested `flatMap`s plus a `map` get hard to read; the comprehension flattens them out.
- **Mixed generators and filters** — the alternative is `flatMap` + `filter` chains where it's easy to lose track of which closure is which.

For a single transformation, `xs.map(...)` is shorter and clearer than `for (x <- xs) yield f(x)`. We don't gain anything from the comprehension form when there's nothing to nest.

The general rule: comprehensions are a presentation choice. The same code can always be written with the underlying combinators. Pick whichever shows the structure of the computation more clearly — that's the only criterion.
