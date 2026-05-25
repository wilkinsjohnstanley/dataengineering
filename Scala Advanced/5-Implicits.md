# Implicits (Scala 2 Style)

**Implicits** are Scala's way of letting the compiler fill in arguments, conversions, and methods that aren't written explicitly at the call site. They're the mechanism behind `import spark.implicits._`, `1 + BigDecimal(2)`, and the extension methods we use without thinking. They're powerful — and notorious for being confusing when overused. Scala 3 redesigned this whole area into `given`/`using`, but Scala 2 (which Spark still uses) is what we'll be working with day to day.

---

## Implicit Parameters

A method can mark its parameter list as **implicit**. When we call the method without supplying that parameter, the compiler searches the surrounding scope for a value of the right type and inserts it for us.

```scala
def greet(name: String)(implicit greeting: String): String =
  s"$greeting, $name"

implicit val defaultGreeting: String = "Hello"

greet("Alice")            // "Hello, Alice" — defaultGreeting filled in automatically
greet("Bob")("Hi")        // "Hi, Bob" — explicit override
```

The implicit parameter list comes after the regular ones and is marked `(implicit ...)`. Only the last parameter list can be implicit.

This is exactly how `import spark.implicits._` works. Encoder methods on a `SparkSession` look like:

```scala
def toDS[T](data: Seq[T])(implicit enc: Encoder[T]): Dataset[T]
```

Importing the implicits brings a bunch of `Encoder[Int]`, `Encoder[String]`, `Encoder[Row]`, etc. into scope, and the compiler picks the right one for the type we're using. Without that import, we'd see "could not find implicit value for parameter enc" errors.

`ExecutionContext` for `Future` works the same way — every `Future` operation requires an `ExecutionContext` in implicit scope, which is why we routinely write `import scala.concurrent.ExecutionContext.Implicits.global`.

---

## Implicit Conversions

An **implicit conversion** is a function from `A` to `B` marked as implicit. When the compiler sees an `A` in a place that expects a `B`, it looks for an implicit conversion that bridges the gap and inserts it silently:

```scala
implicit def intToString(n: Int): String = n.toString

val s: String = 42      // Compiler inserts intToString(42)
```

This is how `1 + BigDecimal(2)` works — the standard library has implicit conversions from numeric types to `BigDecimal` so the arithmetic compiles.

Implicit conversions are **easy to abuse** and have largely fallen out of favor. They make code do things that aren't visible at the call site, which is fine when the conversion is conventional (numeric widening) and confusing when it isn't. Modern Scala 2 code requires an explicit `import scala.language.implicitConversions` to use them, which is the language's way of asking "are you sure?"

In day-to-day code, prefer **implicit classes** (below) for the common case of "add a method to an existing type."

---

## Implicit Classes (Extension Methods)

An **implicit class** wraps an existing type and adds methods to it. This is how we add behavior to a type we don't own — `Int`, `String`, `Array`, anything from the Java standard library.

```scala
implicit class StringOps(val s: String) {
  def shout: String = s.toUpperCase + "!"
  def repeated(n: Int): String = s * n
}

"hello".shout              // "HELLO!"
"ab".repeated(3)           // "ababab"
```

Under the hood, the compiler rewrites `"hello".shout` to `new StringOps("hello").shout`. The wrapper exists only conceptually — it's optimized away in most cases.

A few rules:

- An implicit class must take **exactly one constructor parameter** (the value being wrapped).
- It must be defined inside an `object`, `class`, or `trait` — not at the top level of a file.
- Method-call syntax (`s.shout`) is the only way the conversion fires; the implicit class won't be applied to a bare value.

Spark's `Dataset` API uses this heavily. When we write `df.col("name")`, methods that aren't on `Dataset` itself often come from implicit classes brought in by `import spark.implicits._`.

---

## Implicit Resolution Rules

When the compiler needs an implicit value, it searches in a specific order. The two main scopes are:

1. **Lexical scope** — values marked `implicit` in the local scope, in enclosing scopes, in imports, and in the package object. This is where most application code defines them.
2. **Implicit scope** — the companion objects of the types involved in the implicit being looked up. If the compiler is looking for `Show[Foo]`, it checks `Foo`'s companion object and `Show`'s companion object automatically — no import needed.

Lexical scope is searched first; implicit scope is the fallback. If both find candidates and they're equally specific, the compiler reports an ambiguity and we have to disambiguate.

This rule has a useful consequence: if we're designing a type class, putting the default instances in the type class's companion object makes them available to users without any imports. Users only need to import explicit ones if they want to override the defaults.

---

## Common Pitfalls

Implicits are powerful, and a few patterns of misuse cause most of the pain people associate with them.

**Implicit conversions to types with overlapping methods.** If we add an implicit conversion `A => B` and `B` has methods that already exist on `A` (or on another conversion target), the resolution gets ambiguous and the compile error messages are unhelpful. Stick to implicit classes; they're scoped to the wrapped type and don't trigger broad conversions.

**Cluttered implicit scope.** Wildcard-importing `someObject._` brings in every implicit defined there. If two of those implicits provide overlapping behavior, we'll get ambiguity errors at unexpected places. Import what we need.

**Action at a distance.** A piece of code that compiles only because of an implicit defined in some other file is hard to navigate. When debugging, "where does this implicit come from?" can take real effort — IDE features like "Show implicit hints" exist precisely for this. Use implicits where the convention is well-established (encoders, execution contexts, type class instances) and prefer explicit arguments otherwise.

**Implicit conversions producing surprising types.** A conversion that fires at unexpected times can change the meaning of code. Modern style says: avoid implicit conversions in application code. Save the mechanism for type classes and extension methods, where the surprise is contained.

The mental model worth carrying: implicits should be a **convenience** layer over code whose meaning is obvious. The moment they become *required* to understand what a piece of code does, the abstraction has gone too far.
