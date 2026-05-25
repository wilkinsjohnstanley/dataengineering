# Pattern Matching

**Pattern matching** is one of Scala's most powerful features. It's similar to a `switch` statement in Java or `match` in Python, but far more expressive — it can match on values, types, structures, and even deconstruct objects in the process.

---

## Basic Syntax

The `match` keyword followed by one or more `case` clauses:

```scala
val status = 404

val message = status match {
  case 200 => "OK"
  case 404 => "Not Found"
  case 500 => "Internal Server Error"
  case _   => "Unknown status"
}
// message = "Not Found"
```

Key points:
- `match` is an **expression** — it returns a value, so we can assign the result directly.
- `case _` is the **wildcard** — it matches anything and serves as the default/fallback.
- There's no fall-through between cases (no `break` needed).
- If no case matches and there's no wildcard, Scala throws a `MatchError` at runtime.

---

## Matching on Types

We can match on the type of a value, which is cleaner than chaining `isInstanceOf` checks:

```scala
def describe(x: Any): String = x match {
  case i: Int    => s"An integer: $i"
  case s: String => s"A string of length ${s.length}"
  case d: Double => s"A double: $d"
  case _         => "Something else"
}

describe(42)        // "An integer: 42"
describe("hello")   // "A string of length 5"
```

The variable (`i`, `s`, `d`) is bound to the matched value and is already typed — no casting needed.

---

## Guards

Add conditions to cases with `if`:

```scala
val num = 15

num match {
  case n if n < 0  => "negative"
  case n if n == 0 => "zero"
  case n if n > 0  => "positive"
}
// "positive"
```

Guards let us express logic that goes beyond structural matching.

---

## Matching on Case Classes

This is where pattern matching really shines. Case classes have a built-in **extractor** that lets us deconstruct them in a match:

```scala
case class Person(name: String, age: Int)

val someone = Person("Alice", 30)

someone match {
  case Person("Alice", age) => s"Found Alice, age $age"
  case Person(name, age) if age >= 18 => s"$name is an adult"
  case Person(name, _) => s"$name is a minor"
}
// "Found Alice, age 30"
```

We can match on specific field values (`"Alice"`), bind fields to variables (`age`), or ignore fields with `_`.

Nested case classes work too:

```scala
case class Address(city: String, state: String)
case class Employee(name: String, address: Address)

val emp = Employee("Bob", Address("Austin", "TX"))

emp match {
  case Employee(name, Address("Austin", _)) => s"$name is in Austin"
  case Employee(name, Address(city, _))     => s"$name is in $city"
}
// "Bob is in Austin"
```

---

## Matching on Collections

Pattern matching works with sequences and other collections:

```scala
val items = List(1, 2, 3)

items match {
  case Nil          => "empty"
  case head :: Nil  => s"single element: $head"
  case head :: tail => s"starts with $head, rest is $tail"
}
// "starts with 1, rest is List(2, 3)"
```

`::` is the **cons operator** — it destructures a list into its head and tail. `Nil` matches an empty list.

---

## Matching Tuples

```scala
val pair = ("success", 200)

pair match {
  case ("success", code) => s"Succeeded with code $code"
  case ("error", code)   => s"Failed with code $code"
  case _                 => "Unknown"
}
// "Succeeded with code 200"
```

---

## The `@` Operator

Use `@` to bind a matched pattern to a variable while still deconstructing it:

```scala
someone match {
  case p @ Person("Alice", _) => s"Matched the whole object: $p"
  case _ => "Not Alice"
}
// "Matched the whole object: Person(Alice,30)"
```

---

## Sealed Traits and Exhaustiveness

When matching on a **sealed trait** (a trait where all subtypes are defined in the same file), the compiler can verify that all cases are covered:

```scala
sealed trait Shape
case class Circle(radius: Double) extends Shape
case class Rectangle(width: Double, height: Double) extends Shape

def area(shape: Shape): Double = shape match {
  case Circle(r)       => math.Pi * r * r
  case Rectangle(w, h) => w * h
}
```

If we added a `Triangle` subtype but forgot to add a case for it, the compiler would emit a warning. This **exhaustiveness checking** prevents bugs from unhandled cases.

---

## Common Pitfall: Variable vs. Constant Matching

Lowercase names in patterns are treated as new variable bindings, not as references to existing values:

```scala
val expected = 42

val x = 42
x match {
  case expected => s"Got $expected"  // This always matches — 'expected' is a new variable!
}
```

To match against an existing value, use backticks:

```scala
x match {
  case `expected` => "Matched 42"
  case _          => "Something else"
}
```

Alternatively, use uppercase names for constants (Scala convention: constants start with uppercase).
