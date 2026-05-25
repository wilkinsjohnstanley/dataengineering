# Type Inference

Scala has a strong, static type system — every value has a known type at compile time. But unlike Java, we don't have to spell out every type explicitly. The compiler can **infer** types from context, which gives us type safety without the verbosity.

---

## How It Works

When we assign a value, the compiler looks at the right-hand side and determines the type:

```scala
val name = "Alice"       // Compiler infers String
val age = 30             // Compiler infers Int
val rate = 19.99         // Compiler infers Double
val active = true        // Compiler infers Boolean
val items = List(1,2,3)  // Compiler infers List[Int]
```

These are exactly equivalent to writing the types explicitly:

```scala
val name: String = "Alice"
val age: Int = 30
val rate: Double = 19.99
```

The inferred version is preferred in idiomatic Scala — less noise, same safety.

---

## Method Return Types

The compiler can infer return types from the method body:

```scala
def double(x: Int) = x * 2          // Return type inferred as Int
def greet(name: String) = s"Hi, $name"  // Return type inferred as String
```

However, **parameter types are never inferred** — they must always be specified:

```scala
// Won't compile:
// def double(x) = x * 2

// Must specify parameter types:
def double(x: Int) = x * 2
```

---

## When Explicit Types Are Required

There are situations where the compiler can't infer the type and we need to be explicit:

**Recursive methods.** The compiler can't determine the return type without knowing what the recursion returns:

```scala
// Won't compile:
// def factorial(n: Int) = if (n <= 1) 1 else n * factorial(n - 1)

// Must specify return type:
def factorial(n: Int): Int = if (n <= 1) 1 else n * factorial(n - 1)
```

**Overloaded methods.** When multiple methods have the same name with different parameter lists, explicit return types help the compiler (and the reader).

**Public API methods.** Even when inference works, explicit return types on public methods are considered good practice — they serve as documentation and prevent accidental type changes from breaking callers.

**When the inferred type is too broad or too narrow:**

```scala
val x = 42            // Inferred as Int
val x: Long = 42      // We actually want Long

val items = List()     // Inferred as List[Nothing]
val items: List[String] = List()  // We need to specify the element type
```

---

## Type Inference with Collections and Generics

The compiler infers generic type parameters from the elements provided:

```scala
val names = List("Alice", "Bob")       // List[String]
val scores = Map("math" -> 95)         // Map[String, Int]
val mixed = List(1, "two", 3.0)        // List[Any] — widest common type
```

When mixing types, the compiler finds the **least common supertype**. `List(1, "two", 3.0)` becomes `List[Any]` because `Any` is the only type that covers `Int`, `String`, and `Double`. This is usually a sign that we should rethink the design.

---

## Type Ascription

We can force a specific type with a **type ascription** (a colon followed by the desired type):

```scala
val x = 42: Long      // Forces Long instead of Int
val items = Nil: List[String]  // Forces typed empty list
```

This is occasionally useful but less common than explicit type annotations on the `val` itself.

---

## Practical Guidance

- **Let the compiler infer** local variable types and simple method return types — it reduces clutter.
- **Be explicit** on public method signatures, recursive methods, and anywhere the inferred type might surprise a reader.
- **Be explicit when the inferred type is `Any` or `Nothing`** — these are almost always unintended.
- If the IDE or compiler gives a type error you don't expect, adding explicit types is a good debugging strategy — it narrows down where the mismatch occurs.
