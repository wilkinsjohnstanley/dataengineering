# Error Handling Beyond Option

`Option` covers the case "this value might be missing." But often we need to express **why** something failed, or to capture an exception thrown by code we don't control. Scala's standard library gives us two more types for that: **`Try`** for things that can throw, and **`Either`** for general two-outcome results. All three are algebraic data types, all three pattern-match cleanly, and all three plug into `for` comprehensions — which lets us chain failure-prone steps without nesting.

---

## `Try` — Code That Can Throw

`Try[A]` represents a computation that either produced an `A` or threw an exception. It has two cases:

```scala
sealed trait Try[+A]
case class Success[A](value: A) extends Try[A]
case class Failure(exception: Throwable) extends Try[Nothing]
```

We rarely build them directly. The common way is to wrap a possibly-throwing expression with `Try { ... }`:

```scala
import scala.util.{Try, Success, Failure}

def parseNumber(s: String): Try[Int] = Try(s.toInt)

parseNumber("42")     // Success(42)
parseNumber("abc")    // Failure(java.lang.NumberFormatException: ...)
```

Anything inside `Try { ... }` that throws a non-fatal exception is caught and turned into a `Failure`. Fatal errors (`OutOfMemoryError`, `StackOverflowError`, etc.) still propagate — `Try` is for *recoverable* errors, not for catching everything.

Like `Option`, `Try` supports `map`, `flatMap`, `getOrElse`, and pattern matching:

```scala
parseNumber("42").map(_ * 10)            // Success(420)
parseNumber("abc").map(_ * 10)           // Failure(...)  — short-circuits
parseNumber("abc").getOrElse(0)          // 0

parseNumber("42") match {
  case Success(n)  => println(s"got $n")
  case Failure(ex) => println(s"failed: ${ex.getMessage}")
}
```

Reach for `Try` when wrapping Java APIs or any code we suspect might throw — JDBC calls, file IO, parsing untrusted input. It turns exceptions into values we can pass around and combine.

---

## `Either[L, R]` — Two Outcomes, Either Side Custom

`Either` is more general than `Try`. It represents a value that's either an `L` (the **left**) or an `R` (the **right**). There's no built-in meaning to either side, but **convention is left = error, right = success**, both because of the visual association with "right answer" and because `Either`'s methods are right-biased — `map`, `flatMap`, and `for` operate on the right side and pass the left through unchanged:

```scala
def divide(a: Int, b: Int): Either[String, Int] =
  if (b == 0) Left("division by zero") else Right(a / b)

divide(10, 2)       // Right(5)
divide(10, 0)       // Left("division by zero")

divide(10, 2).map(_ + 1)    // Right(6)
divide(10, 0).map(_ + 1)    // Left("division by zero")  — unchanged
```

Compared to `Try`, `Either` lets us choose what failures look like. Instead of a `Throwable`, the left side can be a string, a sealed trait of error cases, or whatever fits the domain:

```scala
sealed trait OrderError
case object ItemOutOfStock      extends OrderError
case object PaymentDeclined     extends OrderError
case class  ValidationFailed(reason: String) extends OrderError

def placeOrder(...): Either[OrderError, OrderId] = ???
```

Now callers know exactly which failures are possible without inspecting exception types, and the compiler enforces exhaustive handling when they match.

`Either` is the right choice when failures are part of normal program flow — invalid input, business rule violations, expected error states. `Try` is the right choice when we're guarding against arbitrary exceptions.

---

## Pattern Matching

All three types — `Option`, `Try`, `Either` — pattern-match the same way. Each case binds the inner value:

```scala
val maybe: Option[Int]       = Some(5)
val tried: Try[Int]          = Success(5)
val either: Either[String, Int] = Right(5)

maybe match {
  case Some(n) => s"value $n"
  case None    => "nothing"
}

tried match {
  case Success(n)  => s"value $n"
  case Failure(ex) => s"error: ${ex.getMessage}"
}

either match {
  case Right(n)  => s"value $n"
  case Left(err) => s"error: $err"
}
```

Pattern matching is the most explicit way to handle these types, and it's what we reach for when we genuinely need different code paths for success and failure. For simpler transformations, the combinator methods (`map`, `getOrElse`, `fold`) are usually shorter.

---

## Combining With `for` Comprehensions

The real payoff of these types is composition. A `for` comprehension over `Try`, `Either`, or `Option` chains operations and short-circuits on the first failure — no nested matches, no try/catch pyramids:

```scala
import scala.util.Try

def step1(x: Int): Try[Int] = Try(x * 2)
def step2(x: Int): Try[Int] = Try(x + 10)
def step3(x: Int): Try[Int] = Try(100 / x)

val result: Try[Int] = for {
  a <- step1(5)        // Success(10)
  b <- step2(a)        // Success(20)
  c <- step3(b)        // Success(5)
} yield c
// result: Success(5)
```

If any step returns `Failure`, the rest are skipped and the whole comprehension evaluates to that `Failure`. The same shape works for `Either`:

```scala
def parseAge(s: String): Either[String, Int] =
  s.toIntOption.toRight(s"invalid number: $s")

def validateAge(n: Int): Either[String, Int] =
  if (n >= 0 && n < 150) Right(n) else Left(s"out of range: $n")

val parsed: Either[String, Int] = for {
  raw <- parseAge("42")
  ok  <- validateAge(raw)
} yield ok
// parsed: Right(42)
```

A few practical notes:

- All generators in a `for` comprehension must produce the **same** outer type. We can't mix `Option` and `Either` in one comprehension without converting between them first (`opt.toRight(error)`, `either.toOption`, etc.).
- For `Either`, the left type has to be consistent across all the steps — failures all need to fit in the same `L`.
- `Try` is the most forgiving here, since `Failure(throwable)` works for any error. `Either` rewards us with a precise error type at the cost of slightly more conversion code.

This pattern — sequence a series of operations that each might fail, get back a single success-or-first-failure result — is one of the most useful idioms in Scala. Once it clicks, code that used to be a thicket of nested `try/catch` blocks turns into a flat sequence of steps.
