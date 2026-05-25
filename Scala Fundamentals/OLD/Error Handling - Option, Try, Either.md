# Error Handling: Option, Try, Either

Scala takes a different approach to handling missing values and errors than most languages. Instead of relying on `null` checks and `try/catch` blocks, Scala wraps outcomes in typed containers — **`Option`**, **`Try`**, and **`Either`**. This makes failure explicit in the type system, so the compiler forces us to deal with it rather than hoping nothing goes wrong at runtime.

---

## Option — Handling Missing Values

**`Option[T]`** represents a value that may or may not exist. It has exactly two subtypes:

- **`Some(value)`** — the value is present
- **`None`** — the value is absent

```scala
val names = Map("a" -> "Alice", "b" -> "Bob")

names.get("a")   // Some("Alice")
names.get("z")   // None
```

`Option` replaces `null`. Instead of returning `null` when something isn't found (and hoping the caller checks for it), we return `Option` so the type system tracks the possibility of absence.

**Working with Option:**

```scala
val maybeAge: Option[Int] = Some(30)

// Pattern matching
maybeAge match {
  case Some(age) => s"Age is $age"
  case None      => "Age unknown"
}

// getOrElse — provide a default
maybeAge.getOrElse(0)   // 30

// map — transform the value inside (if present)
maybeAge.map(_ + 1)     // Some(31)

// flatMap — chain operations that also return Option
maybeAge.flatMap(age => if (age >= 18) Some("adult") else None)  // Some("adult")
```

**Avoid `.get`** — calling `.get` on `None` throws `NoSuchElementException`, which defeats the purpose of using `Option` in the first place. Prefer `getOrElse`, `map`, `match`, or `fold`.

---

## Try — Handling Exceptions

**`Try[T]`** wraps a computation that might throw an exception. It has two subtypes:

- **`Success(value)`** — the computation succeeded
- **`Failure(exception)`** — the computation threw an exception

```scala
import scala.util.{Try, Success, Failure}

val result = Try("42".toInt)     // Success(42)
val failed = Try("abc".toInt)    // Failure(java.lang.NumberFormatException: ...)
```

`Try` turns exceptions into values we can work with functionally, instead of using `try/catch` blocks:

```scala
// Pattern matching
result match {
  case Success(n) => s"Parsed: $n"
  case Failure(e) => s"Error: ${e.getMessage}"
}

// getOrElse
failed.getOrElse(0)   // 0

// map — transform on success, propagate failure
result.map(_ * 2)     // Success(84)
failed.map(_ * 2)     // Failure(java.lang.NumberFormatException: ...)

// recover — handle specific exceptions
failed.recover {
  case _: NumberFormatException => 0
}
// Success(0)
```

**Chaining with `flatMap`:**

```scala
def parseInt(s: String): Try[Int] = Try(s.toInt)
def divide(a: Int, b: Int): Try[Int] = Try(a / b)

val result = parseInt("10").flatMap(n => divide(100, n))  // Success(10)
val bad = parseInt("0").flatMap(n => divide(100, n))      // Failure(ArithmeticException: / by zero)
```

Each step either succeeds and passes the value forward, or fails and short-circuits the chain. This is much cleaner than nested `try/catch` blocks.

---

## Either — Handling Two Possible Outcomes

**`Either[L, R]`** represents a value that is one of two types. By convention:

- **`Left(value)`** — represents the error/failure case
- **`Right(value)`** — represents the success case

```scala
def parseAge(input: String): Either[String, Int] = {
  val age = input.toIntOption
  age match {
    case Some(n) if n >= 0 && n <= 150 => Right(n)
    case Some(n) => Left(s"Age $n is out of range")
    case None    => Left(s"'$input' is not a number")
  }
}

parseAge("30")    // Right(30)
parseAge("-5")    // Left("Age -5 is out of range")
parseAge("abc")   // Left("'abc' is not a number")
```

The advantage over `Try` is that `Either` gives us a **custom error type**. With `Try`, the error is always an exception. With `Either`, the `Left` can be a string, an error case class, an error code — whatever makes sense.

**Working with Either:**

```scala
val result: Either[String, Int] = Right(42)

// map works on the Right side
result.map(_ * 2)            // Right(84)

// flatMap chains operations
result.flatMap(n =>
  if (n > 0) Right(n) else Left("Must be positive")
)
// Right(42)

// Pattern matching
result match {
  case Right(value) => s"Got $value"
  case Left(error)  => s"Error: $error"
}

// fold — handle both sides in one call
result.fold(
  error => s"Failed: $error",
  value => s"Success: $value"
)
```

---

## When to Use Each

| Type | Use When | Error Type |
|---|---|---|
| `Option` | A value might be absent — no error info needed | N/A (just absent) |
| `Try` | Wrapping code that throws exceptions | `Throwable` |
| `Either` | You need a custom, descriptive error type | Whatever you choose (`String`, custom type, etc.) |

**Rules of thumb:**

- Use `Option` for lookups, optional configuration, or anything where "not found" is a normal outcome, not an error.
- Use `Try` when calling Java libraries or code that throws exceptions, and you want to handle failures functionally.
- Use `Either` when you need to communicate *what* went wrong, with a meaningful error type — especially useful in validation logic.

---

## Integration with Collections

All three types work cleanly with collections through `flatMap`:

```scala
val inputs = List("1", "two", "3", "four", "5")

// Using Option
inputs.flatMap(_.toIntOption)                 // List(1, 3, 5)

// Using Try
inputs.flatMap(s => Try(s.toInt).toOption)     // List(1, 3, 5)

// Collecting successes and failures separately with Either
val results = inputs.map(s => Try(s.toInt).toEither)
val successes = results.collect { case Right(n) => n }  // List(1, 3, 5)
val failures = results.collect { case Left(e) => e }    // List of exceptions
```

This pattern of "try to process each element, keep the successes, handle the failures" is very common in data pipelines.
