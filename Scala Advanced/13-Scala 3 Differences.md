# Scala 3 Differences (Brief)

Scala 3 (also called Dotty during its long development) shipped in 2021 and is the modern version of the language. The Scala 2 code we've been writing — especially around Spark — is still the dominant flavor in production today, but Scala 3 is where the language is heading. This is a tour of the major surface differences we're likely to see.

---

## New Syntax: Indentation and Optional Braces

Scala 3 accepts **indentation-based syntax** as an alternative to braces. Bodies are introduced with a colon and indented:

```scala
// Scala 3
class Greeter(name: String):
  def greet(): String =
    s"Hello, $name"

object Main:
  def main(args: Array[String]): Unit =
    val g = Greeter("Alice")
    println(g.greet())
```

The brace style still works — projects can choose either, and many keep braces for consistency with existing Scala 2 code or external style guides. The indentation style reads cleaner for newcomers from Python and reduces visual clutter, especially for short methods and nested blocks.

A related change: top-level definitions are allowed without wrapping them in an `object`. We can write `def`, `val`, `class`, etc. directly at the top of a file.

---

## `@main` for Entry Points

Scala 2's entry point pattern requires an `object` with a `main(args: Array[String]): Unit` method. Scala 3 introduces a `@main` annotation that turns any method into an entry point:

```scala
@main def hello(name: String, count: Int): Unit =
  for (_ <- 1 to count) println(s"Hello, $name")
```

Run it with `scala hello -- Alice 3` — Scala 3 parses arguments into the declared types automatically. We can have multiple `@main` methods in a project, each one a runnable program. This makes small scripts much less ceremonial than the `object Foo { def main(...) }` form.

---

## `enum` for ADTs

Scala 2 expresses sum types with `sealed trait` plus `case class`/`case object`. Scala 3 adds a dedicated `enum`:

```scala
// Scala 3
enum Direction:
  case North, South, East, West

enum Shape:
  case Circle(radius: Double)
  case Rectangle(width: Double, height: Double)
  case Triangle(base: Double, height: Double)
```

Compare with the Scala 2 version:

```scala
// Scala 2
sealed trait Shape
case class Circle(radius: Double) extends Shape
case class Rectangle(width: Double, height: Double) extends Shape
case class Triangle(base: Double, height: Double) extends Shape
```

The Scala 3 form is shorter and visually highlights "these are the cases of this type." Pattern matching, exhaustiveness checking, and case class semantics all work the same way. `enum` cases can be **parameterless** (like `North`) or **carry data** (like `Circle(radius)`), within the same enum.

This is one of the cleanest improvements in Scala 3 — less boilerplate for a pattern we use constantly.

---

## `given` and `using`: Implicits Reborn

Scala 3 redesigns implicits, splitting the single `implicit` keyword into purpose-specific keywords. The two main ones:

- **`given`** declares a value that can be supplied implicitly.
- **`using`** marks a parameter that should be supplied implicitly at the call site.

```scala
// Scala 3
trait Show[A]:
  def show(a: A): String

given Show[Int] with
  def show(a: Int) = a.toString

def display[A](a: A)(using s: Show[A]): String = s.show(a)

display(42)        // "42" — Show[Int] supplied automatically
```

Compare the Scala 2 equivalent:

```scala
// Scala 2
trait Show[A] {
  def show(a: A): String
}

implicit val showInt: Show[Int] = new Show[Int] {
  def show(a: Int) = a.toString
}

def display[A](a: A)(implicit s: Show[A]): String = s.show(a)
```

The new keywords make intent clearer — `given` says "here's a definition the compiler can use" and `using` says "this method needs one supplied for it." Implicit conversions are now declared with `given Conversion[A, B]`, separating that more dangerous mechanism from regular implicit parameters.

Other things split out under their own syntax: **extension methods** get a dedicated `extension` keyword (replacing implicit classes), and **type class derivation** gets explicit support. These are quality-of-life improvements aimed at the same patterns Scala 2 expresses with implicits, but with less risk of accidental misuse.

---

## Why Spark Hasn't Moved Yet

Scala 3 has been out for years, and most of the Scala ecosystem has been migrating. Spark hasn't, and probably won't for a while. The reasons are more practical than technical:

- **Binary compatibility.** Scala major versions (2.11, 2.12, 2.13, 3.x) aren't binary-compatible with each other. Spark publishes pre-built artifacts for specific Scala versions; supporting a new major version means another build axis, more CI, more artifacts, more user confusion.
- **Library ecosystem.** Spark depends on a long tail of libraries (Hadoop integrations, format codecs, ML libraries) that themselves need to be cross-published. Until that whole chain is on Scala 3, moving Spark over creates breakage everywhere.
- **API surface.** Spark's API was designed around Scala 2 — implicits in particular. Migrating to `given`/`using` is mechanical but touches a lot of code, and the public-facing changes have to be done carefully.
- **Limited upside.** Spark users mostly write straightforward transformation code. The Scala 3 features that make the biggest difference (better implicits, `enum`, indentation syntax) are quality-of-life improvements rather than capability gains for the kinds of code Spark jobs contain.

The practical implication for us: **Spark code is Scala 2 code**. We'll see Scala 2 syntax, implicits, the `sealed trait`/`case class` ADT pattern, and `import spark.implicits._` for the foreseeable future. If we work on a non-Spark Scala project, we may well land on Scala 3, where the same concepts apply with the cleaner syntax.

The good news is that the **mental models** transfer. Sum types, pattern matching, type classes, futures, traits, the collection library — all of these are essentially the same in both versions. The dialect differences are real but local; the core of the language is the same.
