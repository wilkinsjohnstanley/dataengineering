# Algebraic Data Types

An **algebraic data type** (ADT) is a way of modeling data as a fixed set of cases, each of which carries its own data. Despite the intimidating name, the idea is simple: we describe what something *is* by listing the shapes it can take. Scala expresses ADTs through `sealed trait` plus a small set of `case class` and `case object` subtypes — and the type system uses that closed structure to keep our code honest.

---

## Sum Types and Product Types

Two building blocks make up an ADT:

- A **product type** combines several values into one. A `case class Point(x: Int, y: Int)` is a product: a `Point` is an `x` *and* a `y` together.
- A **sum type** is a choice between several alternatives. A value of the type is *one of* a fixed set of cases.

In Scala, we build sum types with a `sealed trait` plus its subtypes, and we typically use case classes (or case objects, for cases with no data) as those subtypes:

```scala
sealed trait Shape
case class Circle(radius: Double) extends Shape
case class Rectangle(width: Double, height: Double) extends Shape
case class Triangle(base: Double, height: Double) extends Shape
```

A `Shape` is exactly one of these three things. There is no fourth possibility — `sealed` guarantees it. That guarantee is the whole point.

---

## Why Case Classes Fit Naturally

ADT cases use **case classes** rather than plain classes for a few reasons that compound in practice:

- They auto-generate an `apply` method, so we write `Circle(2.0)` without `new`.
- They auto-generate `equals` and `hashCode` based on their fields — two `Circle(2.0)` values are equal.
- They auto-generate `unapply`, so they pattern-match cleanly out of the box.
- Their fields are immutable `val`s by default.

For a case with no data — a singleton like "no value" or a state with no parameters — we use a **case object** instead:

```scala
sealed trait Direction
case object North extends Direction
case object South extends Direction
```

There's no need for multiple `North`s; one is enough.

---

## Exhaustive Pattern Matching

The payoff of sealing the hierarchy is that the compiler can check our `match` expressions for **exhaustiveness**. If we forget a case, we get a warning at compile time:

```scala
def area(s: Shape): Double = s match {
  case Circle(r)         => math.Pi * r * r
  case Rectangle(w, h)   => w * h
  case Triangle(b, h)    => 0.5 * b * h
}
```

If we later add a new shape:

```scala
case class Square(side: Double) extends Shape
```

…every `match` on `Shape` that doesn't handle `Square` lights up as a warning. We find every place that needs updating without searching the codebase by hand. This is one of the highest-value features of the type system for day-to-day code.

For this to actually catch mistakes, treat those match-exhaustiveness warnings as errors. Most projects enable `-Xfatal-warnings` in their compiler options for exactly this reason.

---

## Modeling State with ADTs

ADTs are particularly good at expressing **states that the data can be in**. The classic example is a result type that's either a success or a failure:

```scala
sealed trait Result[+A]
case class Success[A](value: A) extends Result[A]
case class Failure(message: String) extends Result[Nothing]
```

Now any function that returns `Result[String]` is honest about the fact that it might fail, and callers are forced (via pattern matching) to handle both cases:

```scala
def fetchName(id: Int): Result[String] =
  if (id > 0) Success(s"user-$id") else Failure("invalid id")

fetchName(5) match {
  case Success(name)    => println(s"got $name")
  case Failure(reason)  => println(s"error: $reason")
}
```

The standard library ships with general-purpose versions of this idea — `Option`, `Either`, and `Try` — which we cover in the **Error Handling** notes. They are all ADTs.

The same pattern works for any closed set of states. A request lifecycle:

```scala
sealed trait RequestState
case object Pending                              extends RequestState
case class  InProgress(startedAt: Long)          extends RequestState
case class  Completed(result: String)            extends RequestState
case class  Failed(error: String)                extends RequestState
```

We can't accidentally end up in a fifth, undocumented state. Every transition has to be expressed as a transformation from one of these cases to another, and every consumer has to acknowledge each case.

---

## When ADTs Earn Their Keep

ADTs shine when the answer to "what is this?" is genuinely a small, fixed set of alternatives. They're less appropriate for open-ended hierarchies — if new subtypes will come from outside the file (plugins, user-supplied implementations), don't seal the trait, and accept that pattern matching won't be exhaustive.

The mental shift is worth practicing: instead of nullable fields, sentinel values, or "this field is only set when status is X" comments, model the alternatives directly in the type. The compiler will then keep us from forgetting any of them.
