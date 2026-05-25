# Object-Oriented Scala

Scala is a fully object-oriented language that happens to also support functional programming. Every value is an object, including primitives like `Int` and `Boolean`. We've already used `object` for singletons; here we'll look at the rest of the OO machinery — classes, constructors, inheritance, and the patterns that make `MyClass(x)` work without `new`.

---

## Defining a Class

A **class** is declared with the `class` keyword. The parameters in parentheses after the class name form its **primary constructor**:

```scala
class Point(val x: Int, val y: Int) {
  def distance(other: Point): Double =
    math.sqrt(math.pow(x - other.x, 2) + math.pow(y - other.y, 2))
}

val p = new Point(3, 4)
p.x              // 3
p.distance(new Point(0, 0))   // 5.0
```

A few things are happening at once here:

- `(val x: Int, val y: Int)` declares constructor parameters **and** public fields in a single stroke. Use `val` for immutable fields, `var` for mutable, or no modifier at all to keep the parameter private to the constructor.
- The class body runs as part of the constructor — any statements outside method definitions execute when `new Point(...)` is called.
- We instantiate with `new`, unlike `object` (singletons) and case classes (covered later).

```scala
class Counter {
  private var count = 0           // private field, initialized at construction
  println("Counter created")      // runs every time a Counter is constructed
  def increment(): Unit = count += 1
  def value: Int = count
}
```

---

## Auxiliary Constructors and Default Arguments

A class can define **auxiliary constructors** with `def this(...)`. Each one must, on its first line, call another constructor (`this(...)`) — eventually chaining back to the primary:

```scala
class Person(val name: String, val age: Int) {
  def this(name: String) = this(name, 0)   // auxiliary, defaults age to 0
}

new Person("Alice", 30)
new Person("Bob")          // age = 0
```

In practice, **default arguments** on the primary constructor cover most cases more cleanly:

```scala
class Person(val name: String, val age: Int = 0)

new Person("Alice", 30)
new Person("Bob")                  // age = 0
new Person(name = "Carol", age = 5)
```

We rarely write auxiliary constructors in idiomatic Scala — defaults plus the primary constructor handle the same need with less ceremony.

---

## Access Modifiers

By default, class members are **public**. Scala adds two modifiers:

- **`private`** — accessible only within the class (or its companion object).
- **`protected`** — accessible within the class and its subclasses.

```scala
class Account(val owner: String, private var balance: Double) {
  def deposit(amount: Double): Unit = balance += amount
  def show(): Unit = println(s"$owner: $balance")
}

val a = new Account("Alice", 100.0)
a.deposit(50)
// a.balance      // Compile error — balance is private
```

Scala also supports **package-private** visibility with `private[packageName]`. This is narrower than `public` but wider than `private`:

```scala
package com.example.banking

class Ledger {
  private[banking] def internalAudit(): Unit = { /* ... */ }
}
```

`internalAudit` is visible to anything in the `com.example.banking` package but not outside it. Useful for code that's logically internal to a module but needs to be shared across files.

---

## Inheritance

A class extends another with `extends`. A subclass can override methods from the parent with the `override` keyword — which is **required**, not optional, when overriding:

```scala
class Animal(val name: String) {
  def sound: String = "generic noise"
}

class Dog(name: String) extends Animal(name) {
  override def sound: String = "woof"
}

val d = new Dog("Rex")
d.sound       // "woof"
d.name        // "Rex" — inherited
```

Note that `Dog`'s constructor passes `name` up to `Animal(name)`. The subclass parameter doesn't get a `val` modifier here — we don't want a separate field; we want the parent's field.

### Abstract Classes

An **abstract class** can declare methods or fields without bodies. Subclasses must implement them:

```scala
abstract class Shape {
  def area: Double                    // abstract — no body
  def describe: String = s"Shape with area $area"
}

class Circle(radius: Double) extends Shape {
  def area: Double = math.Pi * radius * radius
}
```

We can't instantiate an abstract class directly — `new Shape` is a compile error. In Scala, traits often do the job that abstract classes do in Java; we'll cover those separately.

---

## Companion Objects

A **companion object** is an `object` that shares its name with a `class` defined in the same file. The two can access each other's `private` members, and together they give us a clean place to put class-level (static-like) helpers alongside instance code:

```scala
class Email private (val address: String)

object Email {
  def apply(s: String): Option[Email] =
    if (s.contains("@")) Some(new Email(s)) else None
}

Email("alice@example.com")   // Some(Email(...))
Email("not an email")        // None
```

Here `Email`'s constructor is private — code outside the file can't call `new Email(...)`. The companion's `apply` is the only way in, and it can validate before constructing.

This pattern — class plus companion — is everywhere in Scala. The companion holds factory methods, constants, and helpers; the class holds instance behavior.

---

## The `apply` Method

`apply` is special: when we write `Foo(x)`, the compiler rewrites it to `Foo.apply(x)`. This works for any object or class with an `apply` method.

```scala
object Greeter {
  def apply(name: String): String = s"Hello, $name"
}

Greeter("Alice")          // "Hello, Alice" — sugar for Greeter.apply("Alice")
```

This is why **case classes** can be constructed without `new`. The compiler auto-generates a companion object with an `apply`:

```scala
case class Point(x: Int, y: Int)

Point(3, 4)               // No `new` needed — Point.apply(3, 4)
```

It's also why collection literals look natural: `List(1, 2, 3)` is `List.apply(1, 2, 3)`, calling the `apply` on the `List` companion object.

We can define `apply` on instances too. `Map`'s `apply(key)` is what makes `myMap("key")` work — it's just method-call syntax with `apply` filled in.

---

## `unapply` and Extractors

`apply` builds a value from its parts. **`unapply`** is the inverse: it takes a value and pulls the parts back out, which is what makes pattern matching work on case classes.

When we write:

```scala
case class Point(x: Int, y: Int)

p match {
  case Point(a, b) => println(s"$a, $b")
}
```

The compiler calls `Point.unapply(p)`, which returns `Some((x, y))`. The match binds `a` and `b` to those extracted values.

We can write our own extractors. The convention: define an `object` with an `unapply` method that returns `Option` of whatever we want to extract:

```scala
object Even {
  def unapply(n: Int): Option[Int] = if (n % 2 == 0) Some(n) else None
}

42 match {
  case Even(n) => println(s"$n is even")
  case _       => println("odd")
}
```

`unapply` returning `Some` means the pattern matched; `None` means it didn't, and matching falls through to the next case.

For multiple values, return `Some` of a tuple:

```scala
object FullName {
  def unapply(s: String): Option[(String, String)] = s.split(" ", 2) match {
    case Array(first, last) => Some((first, last))
    case _                  => None
  }
}

"Alice Liddell" match {
  case FullName(first, last) => println(s"first=$first last=$last")
  case _                     => println("not a full name")
}
```

Custom extractors are how we make non-case-class types pattern-match-friendly. Case classes get this for free, which is one of the reasons they're so common in idiomatic Scala.
