# Flow Control

Scala's flow control constructs look familiar on the surface — `if`, `match`, `for`, `while` — but most of them are **expressions** that return a value, not statements that just do something. That changes how we use them.

---

## Program Entry and Exit

A Scala program starts in a `main` method defined inside an `object`:

```scala
object MyApp {
  def main(args: Array[String]): Unit = {
    println("Starting up")
    // ... program logic ...
    println("Done")
  }
}
```

- `args: Array[String]` holds command-line arguments.
- The return type `Unit` signals "no meaningful return value."
- The program exits normally when `main` returns.

To exit early with a specific exit code, we call `sys.exit`:

```scala
if (args.isEmpty) {
  System.err.println("Error: no input file provided")
  sys.exit(1)    // Non-zero exit code signals failure
}
```

`sys.exit(0)` indicates success; non-zero values indicate failure. This mirrors Unix conventions.

---

## `if` / `else` / `else if`

Syntactically, `if` looks like Java or C:

```scala
if (x > 0) {
  println("positive")
} else if (x < 0) {
  println("negative")
} else {
  println("zero")
}
```

The important difference: **`if` is an expression**. It returns a value, so we can assign it directly:

```scala
val sign = if (x > 0) 1 else if (x < 0) -1 else 0
```

There's no ternary operator (`x > 0 ? 1 : 0`) in Scala because we don't need one — `if/else` already fills that role.

For single-line bodies, the braces are optional:

```scala
val absX = if (x >= 0) x else -x
```

If we omit the `else` branch, the result type becomes `Unit`:

```scala
val r = if (x > 0) "positive"
// r: Any — "positive" if x > 0, else () (Unit)
```

That's almost never what we want, so always include `else` when using `if` as an expression.

---

## `match` — Scala's Switch

`match` is Scala's **pattern matching** construct. It's like Java's `switch`, but more powerful and, like `if`, it's an expression.

```scala
val day = 3
val name = day match {
  case 1 => "Monday"
  case 2 => "Tuesday"
  case 3 => "Wednesday"
  case _ => "Unknown"
}
```

- Each `case` matches a pattern. The `=>` separates the pattern from the result.
- `_` is the wildcard — it matches anything, used as the catch-all.
- The compiler can warn us about non-exhaustive matches (when we forget to cover all cases for sealed types).

Patterns can do more than match literal values. They can match types, destructure tuples and case classes, and apply guards:

```scala
val response = code match {
  case 200 => "OK"
  case n if n >= 500 => "Server error"
  case n if n >= 400 => "Client error"
  case _ => "Other"
}
```

We'll explore richer patterns in the Functional Programming notes. For now, the takeaway is: any time we'd reach for a chain of `if/else if`, consider whether `match` reads more clearly.

---

## `for` Loops

The basic `for` loop iterates over a collection or range:

```scala
for (x <- List(1, 2, 3)) {
  println(x)
}
```

The `<-` reads as "from" or "drawn from." Ranges are written with `until` (exclusive) or `to` (inclusive):

```scala
for (i <- 0 until 5) println(i)   // 0, 1, 2, 3, 4
for (i <- 0 to 5) println(i)      // 0, 1, 2, 3, 4, 5
```

Multiple generators are written with semicolons or, more commonly, on separate lines inside braces:

```scala
for {
  i <- 1 to 3
  j <- 1 to 3
} println(s"($i, $j)")
```

This nests the loops — we get all 9 combinations.

---

## `while` Loops

`while` exists and works as expected:

```scala
var i = 0
while (i < 5) {
  println(i)
  i += 1
}
```

It's rarely idiomatic in Scala. `while` requires `var` (we have to mutate the counter), which goes against the immutability-first style. When we reach for `while`, it's usually a signal that we should be using `for`, recursion, or a higher-order function like `map` or `foldLeft` instead.

---

## `for` Comprehensions

A `for` comprehension is a `for` loop that **returns a value** — specifically, a new collection. The keyword that triggers this is `yield`:

```scala
val squares = for (n <- 1 to 5) yield n * n
// squares: IndexedSeq(1, 4, 9, 16, 25)
```

We can add **guards** (filters) with `if`:

```scala
val evenSquares = for {
  n <- 1 to 10
  if n % 2 == 0
} yield n * n
// IndexedSeq(4, 16, 36, 64, 100)
```

And we can have multiple generators, which produces the cross-product:

```scala
val pairs = for {
  x <- List("a", "b")
  y <- List(1, 2)
} yield (x, y)
// List((a,1), (a,2), (b,1), (b,2))
```

Under the hood, `for` comprehensions desugar to chains of `map`, `flatMap`, and `filter`. Once we're comfortable with those, we often write them directly. But comprehensions read very cleanly when there are multiple generators or guards.

---

## Method Calls and Returns

Methods are defined with `def`. The **last expression** in a method body is its return value:

```scala
def add(x: Int, y: Int): Int = {
  val sum = x + y
  sum                // This is what the method returns
}
```

We don't write `return sum`. Scala has an explicit `return` keyword, but using it is **discouraged** — it interacts poorly with several language features and signals a non-functional style. Idiomatic Scala lets the last expression of the method be the return value.

For single-expression methods, we can drop the braces entirely:

```scala
def add(x: Int, y: Int): Int = x + y
```

### Recursion vs Loops

Where Python or Java reaches for `while` to walk a structure, Scala often uses **recursion** or higher-order collection methods. For example, summing a list:

```scala
// Idiomatic
def sum(xs: List[Int]): Int = xs.sum

// Or with recursion
def sum(xs: List[Int]): Int = xs match {
  case Nil => 0
  case head :: tail => head + sum(tail)
}
```

Either is preferable to a `var total = 0; while (...) total += ...` loop. The functional style aligns with how Spark transformations are written, so it's worth getting comfortable with.
