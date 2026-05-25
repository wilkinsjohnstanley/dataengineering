# Foundations

Scala is a JVM language with a different philosophy than Python: static typing, immutability by default, and an expression-oriented design. Before we get to flow control or functions, it helps to settle a handful of fundamentals that color everything else we'll write.

---

## Why Scala

**Scala** runs on the **Java Virtual Machine (JVM)** and compiles to JVM bytecode. That gives it direct, friction-free interop with anything written in Java — we can import and call Java libraries as if they were Scala.

For data engineering, the relevant fact is that **Apache Spark is written in Scala**. Spark's API surfaces in Scala first; Python, Java, and R bindings are built on top of it. Working in Scala means working in Spark's native language with no translation layer between our code and the engine.

Compared to Python, Scala trades a gentler learning curve for compile-time type safety and JVM performance. Compared to Java, it trades verbosity for conciseness — what takes 20 lines of Java is often 5 lines of Scala.

---

## `val` vs `var`

Scala has two keywords for binding a value to a name:

```scala
val x = 10    // Immutable — cannot be reassigned
var y = 10    // Mutable — can be reassigned
```

```scala
val x = 10
x = 20        // Compile error: reassignment to val

var y = 10
y = 20        // Fine
```

The default is `val`. We reach for `var` only when we genuinely need to reassign — which, in idiomatic Scala, is rare. This is the opposite of Python, where every variable is mutable by default and immutability requires extra effort.

This matters for distributed computing. When code runs across a cluster, shared mutable state is a liability — it leads to race conditions, serialization headaches, and hard-to-reason-about behavior. Immutable data is naturally safe to pass between nodes.

---

## `object` as Scala's "static"

Scala has no `static` keyword. Instead, we use `object` to define a **singleton** — a class with exactly one instance, created automatically by the runtime.

```scala
object MathUtils {
  def square(x: Int): Int = x * x
}

MathUtils.square(5)   // 25 — called directly, no instantiation
```

This is how `main` becomes callable as a program entry point. We don't instantiate anything to invoke it:

```scala
object HelloWorld {
  def main(args: Array[String]): Unit = {
    println("Hello, Scala")
  }
}
```

Anywhere we'd reach for `static` in Java or a module-level function in Python, Scala uses `object`.

---

## Basic Types and Type Inference

Scala's basic types look familiar:

| Scala | Range / Description |
|---|---|
| `Int` | 32-bit signed integer |
| `Long` | 64-bit signed integer |
| `Double` | 64-bit floating point |
| `Float` | 32-bit floating point |
| `Boolean` | `true` or `false` |
| `String` | Sequence of characters (same as Java's `String`) |
| `Char` | Single character (single quotes: `'a'`) |

Type annotations come after the name with a colon:

```scala
val count: Int = 42
val name: String = "Alice"
val price: Double = 9.99
```

But the compiler can almost always **infer** the type from the right-hand side, so we usually leave the annotation off:

```scala
val count = 42         // Inferred as Int
val name = "Alice"     // Inferred as String
val price = 9.99       // Inferred as Double
```

When to annotate anyway:

- **Method parameters** — always required. The compiler can't infer them.
- **Method return types** — optional, but a good habit for public methods. It documents intent and catches mistakes.
- **When the inferred type would be wrong or surprising.** For example, `val x = 1` infers `Int`; if we wanted `Long`, we'd write `val x: Long = 1` or `val x = 1L`.

---

## Expressions vs Statements

In Python and Java, `if` is a **statement** — it does something but doesn't have a value. Scala flips this: nearly everything is an **expression** that returns a value, including `if`, `match`, and even blocks `{ ... }`.

```scala
val status = if (score >= 60) "pass" else "fail"
```

There's no ternary operator in Scala — we don't need one, because `if/else` already returns a value.

A block `{ ... }` evaluates to its last expression:

```scala
val result = {
  val a = 10
  val b = 20
  a + b      // This is the value of the block
}
// result == 30
```

This is a fundamental shift in how we structure code. Instead of "do this, then do that, then assign," we tend to write "let this value equal the result of these computations."

---

## `Unit`

Scala's equivalent of Java's `void` is **`Unit`**. The difference is that `Unit` is a real type, with exactly one value, written `()`.

```scala
def greet(name: String): Unit = {
  println(s"Hello, $name")
}
```

A method that returns `Unit` is doing it for the side effect — printing, writing to disk, mutating state. The return value carries no information.

We'll see `Unit` most often as the return type of `main`, and as the result of `println`, `Seq.foreach`, and similar side-effecting calls.

---

## String Interpolation

Scala provides three string interpolators:

**`s"..."`** — substitutes variables and expressions:

```scala
val name = "Alice"
val age = 30
s"Hello, $name. You are $age."
s"Next year you'll be ${age + 1}."   // Expressions need braces
```

**`f"..."`** — like `s"..."` but with `printf`-style formatting:

```scala
val price = 9.99
f"Total: $$$price%.2f"   // "Total: $9.99"
```

**Triple-quoted strings `"""..."""`** — multi-line, no escaping needed for quotes inside:

```scala
val sql =
  """SELECT id, name
    |FROM users
    |WHERE active = true
    |""".stripMargin
```

The `stripMargin` call removes leading whitespace up to and including the `|` character, which lets us indent the string nicely in source.

---

## Semicolons Are Optional

Newlines terminate statements. We only need semicolons when we want to put multiple statements on one line:

```scala
val x = 1
val y = 2
val z = 3

// Or, if we really want:
val x = 1; val y = 2; val z = 3
```

Idiomatic Scala almost never uses semicolons. If you see them, it's usually a sign of code translated from Java without cleanup.
