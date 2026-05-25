# Advanced Functions

Beyond the basic `def` and lambda forms, Scala has several function-related features that show up often in idiomatic code and library APIs: currying, partial application, by-name parameters, higher-order functions, and function composition. None of them are exotic — they're the building blocks of the collection and concurrency APIs we use every day.

---

## Currying

A **curried** function is one that takes its arguments in **multiple parameter lists** rather than all at once:

```scala
def add(x: Int)(y: Int): Int = x + y

add(2)(3)         // 5
```

Each parameter list is a separate method call, type-inferred independently. That sounds like a stylistic detail, but it has two practical consequences.

**It enables partial application.** We can supply some arguments and get back a function that's waiting for the rest:

```scala
val addTwo: Int => Int = add(2)
addTwo(5)         // 7
addTwo(10)        // 12
```

**It improves type inference for higher-order arguments.** When a method takes both a value and a function, putting them in separate parameter lists lets the compiler infer the function's parameter types from the first list:

```scala
def withList[A, B](xs: List[A])(f: A => B): List[B] = xs.map(f)

withList(List(1, 2, 3))(x => x * 2)    // No need to write x: Int — inferred
```

This is why `foldLeft` is curried: `xs.foldLeft(0)(_ + _)`. The first list pins down the type, the second list takes the function.

We can convert a regular method to a curried function value with `.curried`:

```scala
def add(x: Int, y: Int): Int = x + y
val curried = (add _).curried       // Int => Int => Int
curried(2)(3)                       // 5
```

---

## Partial Application

**Partial application** means supplying *some* of a function's arguments now and getting back a function that takes the rest. With curried functions, we just supply the first list. With regular functions, we use the underscore as a placeholder:

```scala
def multiply(x: Int, y: Int, z: Int): Int = x * y * z

val byTen = multiply(10, _: Int, _: Int)   // (Int, Int) => Int
byTen(2, 3)        // 60

val tripleByFive = multiply(5, 3, _: Int)  // Int => Int
tripleByFive(4)    // 60
```

The underscore says "leave this one open." The type annotation is required because the compiler isn't trying to infer; it's building a new function value out of the call.

For a single-argument-list function, we can also use `methodName _` to convert it to a function value without partially applying anything — that's just **eta expansion** under a different name, used to capture the function for storage or for passing where a function value is expected.

---

## By-Name Parameters

A normal parameter is **by-value**: the argument is evaluated once at the call site, and the resulting value is passed in. A **by-name** parameter (`=> T`) defers that evaluation. The argument expression is captured and re-evaluated every time the parameter is referenced inside the method.

```scala
def whenTrue(cond: Boolean)(body: => Unit): Unit =
  if (cond) body

whenTrue(false) {
  println("expensive!")     // Never printed — body is never evaluated
  Thread.sleep(1000)
}
```

If `body` were a regular `() => Unit`, we'd have to write `() => println(...)` at the call site. By-name parameters make custom control structures look like built-in syntax — the call site looks like a code block, but the method controls when (or whether) it runs.

The standard library uses this for things like `assert(cond, message)` — the message expression is by-name, so we don't pay to construct it unless the assertion fails.

A subtle point: by-name parameters re-evaluate **every time** they're referenced inside the method. If the body is expensive and we reference it twice, we'll do the work twice. To evaluate it once and reuse, capture the result in a `val`:

```scala
def measure[T](label: String)(body: => T): T = {
  val start = System.currentTimeMillis()
  val result = body                       // evaluated once
  println(s"$label took ${System.currentTimeMillis() - start}ms")
  result
}
```

By-name parameters and `lazy val` are closely related — both defer evaluation. We'll see more in the **Lazy Evaluation** notes.

---

## Higher-Order Functions in Depth

A **higher-order function** is one that takes a function as a parameter, returns a function, or both. Most of the collection API is higher-order:

```scala
List(1, 2, 3).map(_ * 2)              // takes a function, returns a list
List(1, 2, 3).filter(_ > 1)           // takes a predicate
List(1, 2, 3).foldLeft(0)(_ + _)      // takes an initial value and a combining function
```

Returning a function is just as natural. Functions that build other functions show up in DSLs and configuration code:

```scala
def adder(n: Int): Int => Int = x => x + n

val add5 = adder(5)
add5(10)         // 15
```

`adder` doesn't do any adding — it returns a *function* that does, with `n` baked in by closure. The returned function "remembers" `n`. We get the same shape from currying (`def adder(n: Int)(x: Int): Int = n + x` partially applied), but explicitly returning a function value makes the intent obvious.

---

## Function Composition: `andThen` and `compose`

Function values come with two methods for combining them: `andThen` and `compose`. They build a new function that runs two existing ones in sequence — they only differ in direction.

```scala
val double: Int => Int = _ * 2
val addOne: Int => Int = _ + 1

val f = double andThen addOne   // double first, then addOne
val g = double compose addOne   // addOne first, then double

f(3)    // 7   ((3 * 2) + 1)
g(3)    // 8   ((3 + 1) * 2)
```

`f andThen g` reads left-to-right: apply `f`, then `g`. `f compose g` reads right-to-left: apply `g`, then `f`. The right-to-left form mirrors mathematical function composition (`f ∘ g`); the left-to-right form is usually clearer for code.

These compose well in pipelines:

```scala
val cleanup: String => String =
  ((_: String).trim) andThen (_.toLowerCase) andThen (_.replaceAll("\\s+", "-"))

cleanup("  Hello World  ")     // "hello-world"
```

This style is occasionally useful in application code, but it really earns its keep when we're building or wiring together transformation pipelines — exactly the shape of code that data engineering work tends to produce.
