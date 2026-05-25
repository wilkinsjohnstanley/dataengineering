# Traits and Mixins

A **trait** is Scala's main abstraction for sharing behavior across types. Traits are similar to Java interfaces — they declare methods and fields — but unlike classic Java interfaces, they can also provide implementations and hold state. A class can mix in any number of traits, which makes them the workhorse of code reuse in Scala.

---

## Defining a Trait

We define a trait with the `trait` keyword. It can contain abstract members, concrete members, or both:

```scala
trait Greeter {
  def name: String                              // abstract — subclasses must define
  def greet(): String = s"Hello, $name"         // concrete — provided here
}
```

Any class that extends `Greeter` must supply `name`, and gets `greet` for free:

```scala
class Person(val name: String) extends Greeter

new Person("Alice").greet()    // "Hello, Alice"
```

Traits cannot have constructor parameters in Scala 2. (Scala 3 allows this.) If a trait needs initial values, it declares abstract `val`s and lets the implementing class fill them in.

---

## Mixin Composition

The signature feature of traits is that a class can extend **multiple** of them. We use `extends` for the first and `with` for the rest:

```scala
trait Logger {
  def log(msg: String): Unit = println(s"[LOG] $msg")
}

trait Timestamped {
  def timestamp(): Long = System.currentTimeMillis()
}

class Service extends Logger with Timestamped {
  def doWork(): Unit = log(s"working at ${timestamp()}")
}
```

This is **mixin composition**: stacking traits onto a class to compose its behavior. It plays the role that multiple inheritance plays in C++ and that interfaces with default methods play in modern Java — but with cleaner semantics for resolving conflicts (see linearization below).

We can also mix traits in at the point of instantiation, which is sometimes useful for testing or one-off composition:

```scala
class Service
val s = new Service with Logger with Timestamped
s.log("hi")
```

---

## Linearization

When a class mixes in multiple traits, and more than one of them defines the same method, Scala needs a deterministic rule for which implementation wins. That rule is **linearization** — Scala computes a linear ordering of the class and all its parents, from most specific to least, and method calls walk that order.

The rule is right-to-left, depth-first, with duplicates removed (keeping the rightmost occurrence). For:

```scala
class C extends A with B with D
```

The linearization is roughly: `C`, then `D`, then `B`, then `A`, then their ancestors.

The practical consequence is `super`. Inside a trait's method, `super.foo()` doesn't refer to the trait's parent in isolation — it refers to the **next trait in the linearization** for the actual class being constructed. This lets us layer behavior:

```scala
trait Base {
  def msg: String = "base"
}

trait Loud extends Base {
  override def msg: String = super.msg.toUpperCase
}

trait Excited extends Base {
  override def msg: String = super.msg + "!"
}

class Greeting extends Base with Loud with Excited
new Greeting().msg     // "BASE!"
```

`Excited.msg` calls `super.msg`, which (in the linearization for `Greeting`) lands in `Loud`, which calls *its* `super.msg`, which lands in `Base`. Each layer transforms the result of the next. This is sometimes called the **stackable trait** pattern.

The takeaway: linearization is deterministic and predictable, but reading code that depends on it can be tricky. Keep mixin chains shallow when you can.

---

## Self Types

A **self type** declares that a trait can only be mixed into a class that also has some other type. The syntax is `this: T =>` at the top of the trait body:

```scala
trait Database {
  def query(sql: String): Seq[String]
}

trait UserService {
  this: Database =>           // self type — requires Database to be mixed in too

  def findUser(id: Int): Option[String] =
    query(s"SELECT name FROM users WHERE id = $id").headOption
}
```

`UserService` doesn't extend `Database`, but it can use `Database`'s methods as if it did. Any concrete class that mixes in `UserService` is forced by the compiler to also mix in (or extend) something that provides `Database`:

```scala
class PostgresDb extends Database { /* ... */ }

class App extends PostgresDb with UserService    // OK
// class Bad extends UserService                  // Compile error
```

This is the **cake pattern** in miniature — a way to express dependencies between traits without inheritance, so that we can compose components and still have the compiler enforce that everything they need is present.

---

## Sealed Traits

A trait marked **`sealed`** can only be extended in the **same file** in which it's defined. That seemingly small restriction has a big payoff: the compiler knows the complete set of subtypes, so it can verify that pattern matches are **exhaustive**.

```scala
sealed trait Direction
case object North extends Direction
case object South extends Direction
case object East  extends Direction
case object West  extends Direction

def describe(d: Direction): String = d match {
  case North => "up"
  case South => "down"
  case East  => "right"
  case West  => "left"
}
```

If we forget a case, the compiler warns us. If someone adds a new subtype later, every match expression in the codebase that doesn't handle it lights up as a warning. That feedback loop is one of the most useful things Scala's type system gives us, and we'll lean on it heavily for **algebraic data types** (covered in their own notes).

Without `sealed`, the compiler has to assume any trait might have unknown subclasses out there and can't make this guarantee.
