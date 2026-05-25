# Functions

Scala has two related but distinct concepts: **methods** (defined with `def`, belonging to a class or object) and **function values** (first-class objects that can be passed around). Both look and act like callable code, and the language smooths over the differences in most cases. We'll cover both here, since Spark's API depends heavily on passing functions to operations like `map` and `filter`.

---

## Methods (`def`)

A method belongs to a class or object and is defined with `def`:

```scala
def add(x: Int, y: Int): Int = x + y
```

Breaking this down:

- `def` — keyword for defining a method.
- `add` — the method name.
- `(x: Int, y: Int)` — parameter list. **Parameter types are required** — the compiler will not infer them.
- `: Int` — the return type. This is optional (the compiler can infer it), but it's good practice to annotate public methods.
- `= x + y` — the body. The value of the last expression is the return value.

For multi-line bodies, we use braces:

```scala
def describe(n: Int): String = {
  val sign = if (n > 0) "positive" else if (n < 0) "negative" else "zero"
  s"$n is $sign"
}
```

The last expression in the block is what the method returns. We don't write an explicit `return` keyword.

---

## Function Values (Lambdas)

A **function value** is a first-class object that represents a function. We can store it in a `val`, pass it to other methods, and return it from methods.

```scala
val add = (x: Int, y: Int) => x + y
```

The type of `add` is `(Int, Int) => Int` — a function that takes two `Int`s and returns an `Int`. We call it with normal call syntax:

```scala
add(3, 4)   // 7
```

We use function values constantly in Spark. Every transformation — `map`, `filter`, `reduce` — takes a function value as an argument:

```scala
val nums = List(1, 2, 3, 4, 5)
nums.map(x => x * x)        // List(1, 4, 9, 16, 25)
nums.filter(x => x % 2 == 0) // List(2, 4)
```

The `x => x * x` syntax is a function literal: `(parameters) => expression`. When there's only one parameter, we can drop the parentheses (`x => x * x` instead of `(x) => x * x`).

---

## Underscore Shorthand

When each parameter is used **exactly once, in order**, we can use `_` as a placeholder:

```scala
nums.map(_ * 2)              // Same as nums.map(x => x * 2)
nums.filter(_ % 2 == 0)      // Same as nums.filter(x => x % 2 == 0)
nums.reduce(_ + _)           // Same as nums.reduce((a, b) => a + b)
```

Each `_` represents a successive argument. In `_ + _`, the first `_` is the first argument and the second `_` is the second argument — they're not the same value.

This shorthand is convenient but limited. The moment we need to use a parameter twice, or out of order, or with anything more complex, we switch back to the explicit `x =>` syntax.

```scala
// Won't work — x is used twice
nums.map(_ * _)   // Compile error

// Use the explicit form
nums.map(x => x * x)
```

---

## Methods vs Functions: Eta Expansion

Methods and function values are different things, but Scala converts between them automatically when needed. This conversion is called **eta expansion**.

```scala
def double(x: Int): Int = x * 2

val nums = List(1, 2, 3)
nums.map(double)   // Works — `double` is converted to a function value automatically
```

We can pass a `def` anywhere a function value is expected. Practically, this means we don't need to worry about the distinction in most code — it just works. But it's worth knowing the difference if we ever see error messages about function vs method types.

---

## Default and Named Arguments

Method parameters can have **default values**:

```scala
def greet(name: String = "world", greeting: String = "Hello"): String = {
  s"$greeting, $name"
}

greet()                          // "Hello, world"
greet("Alice")                   // "Hello, Alice"
greet("Alice", "Hi")             // "Hi, Alice"
```

We can also pass arguments by **name**, which is especially helpful when skipping over defaults or when call sites would otherwise be ambiguous:

```scala
greet(greeting = "Hey")          // "Hey, world" — name kept as default
greet(name = "Bob", greeting = "Howdy")
```

Named arguments make call sites self-documenting. They're worth using when a method has more than two or three parameters, especially when several are booleans or numbers that could be confused.

---

## Varargs

A method can accept a variable number of arguments by suffixing the parameter type with `*`:

```scala
def sum(xs: Int*): Int = xs.sum

sum()              // 0
sum(1, 2, 3)       // 6
sum(1, 2, 3, 4, 5) // 15
```

Inside the method, `xs` is treated as a `Seq[Int]` (`Seq` of whatever the type was).

To pass an existing collection to a varargs method, we use the `: _*` syntax:

```scala
val numbers = List(1, 2, 3, 4)
sum(numbers: _*)   // 10 — splat the list into the varargs slot
```

Without the `: _*`, the compiler would treat `numbers` as a single argument of type `List[Int]`, which doesn't match `Int*`.

---

## `Unit` Return Type

A method that exists for its **side effect** — printing, writing to a file, mutating state — typically returns `Unit`:

```scala
def logMessage(msg: String): Unit = {
  println(s"[LOG] $msg")
}
```

`Unit` is Scala's equivalent of Java's `void`. The single value of type `Unit` is written `()`. We rarely write `()` ourselves, but we'll see it in error messages and signatures.

When the body is a single expression, we can write it more compactly:

```scala
def logMessage(msg: String): Unit = println(s"[LOG] $msg")
```

If we ever omit the return type and the inferred type would be `Unit`, the compiler accepts it — but annotating `: Unit` makes our intent explicit, which is the convention for side-effecting methods.
