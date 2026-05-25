# Traits and Mixins

**Traits** are Scala's mechanism for defining reusable behavior that can be mixed into classes. They're similar to interfaces in Java (and can serve the same role), but with a key difference: traits can contain concrete method implementations, not just abstract signatures.

---

## Defining a Trait

```scala
trait Greetable {
  def greet(): String
}
```

This defines a trait with a single abstract method. Any class that extends `Greetable` must provide an implementation of `greet()`.

```scala
class Person(val name: String) extends Greetable {
  def greet(): String = s"Hi, I'm $name"
}

val p = new Person("Alice")
p.greet()   // "Hi, I'm Alice"
```

---

## Traits with Concrete Methods

Unlike Java interfaces (prior to Java 8), traits can include fully implemented methods:

```scala
trait Logging {
  def log(message: String): Unit = {
    println(s"[LOG] $message")
  }
}

class DataProcessor extends Logging {
  def process(): Unit = {
    log("Starting processing")
    // ... do work ...
    log("Done")
  }
}
```

The class gets `log()` for free without implementing it. This is the foundation of **mixin** composition.

---

## Mixing In Multiple Traits

A class can extend one class and mix in any number of traits using `with`:

```scala
trait Serializable {
  def serialize(): String
}

trait Auditable {
  def auditLog(): String = s"Audited at ${System.currentTimeMillis()}"
}

trait Encryptable {
  def encrypt(data: String): String = data.map(c => (c + 1).toChar)
}

class Record(val id: Int, val data: String)
  extends Serializable
  with Auditable
  with Encryptable {

  def serialize(): String = s"""{"id": $id, "data": "$data"}"""
}

val r = new Record(1, "hello")
r.serialize()    // {"id": 1, "data": "hello"}
r.auditLog()     // Audited at 1711234567890
r.encrypt("abc") // bcd
```

Each trait contributes its behavior. The class doesn't need to implement anything that's already concrete in the traits.

---

## Traits vs. Abstract Classes

| Feature | Trait | Abstract Class |
|---|---|---|
| Multiple inheritance | Yes (mix in many traits) | No (extend only one class) |
| Constructor parameters | No (prior to Scala 3) | Yes |
| State (fields) | Can have `val` and `var` fields | Can have fields |
| Java interop | Compiles to interface + companion | Compiles to abstract class |

**Use traits** when defining reusable behavior that might be mixed into unrelated classes. **Use abstract classes** when you need constructor parameters or when designing a base class for a strict inheritance hierarchy.

In practice, traits are used far more often than abstract classes in Scala.

---

## Sealed Traits

A **sealed trait** restricts all implementations to the same source file. This enables exhaustive pattern matching:

```scala
sealed trait PaymentMethod
case class CreditCard(number: String, expiry: String) extends PaymentMethod
case class BankTransfer(accountId: String) extends PaymentMethod
case object Cash extends PaymentMethod
```

When matching on a sealed trait, the compiler knows all possible subtypes and warns if we miss one:

```scala
def describe(payment: PaymentMethod): String = payment match {
  case CreditCard(num, _)   => s"Card ending in ${num.takeRight(4)}"
  case BankTransfer(id)      => s"Bank transfer from $id"
  case Cash                  => "Cash payment"
}
```

This pattern — sealed trait + case classes — is Scala's standard approach to **algebraic data types (ADTs)** and is extremely common for modeling domain concepts.

---

## Linearization: How Scala Resolves Conflicts

When multiple traits define the same method, Scala uses **linearization** to determine which implementation wins. The resolution order goes right to left through the `with` chain:

```scala
trait A { def hello(): String = "A" }
trait B extends A { override def hello(): String = "B" }
trait C extends A { override def hello(): String = "C" }

class D extends B with C

val d = new D
d.hello()   // "C" — rightmost trait wins
```

The full linearization for `D` is: `D → C → B → A → AnyRef → Any`. When the JVM looks up `hello()`, it walks this chain and finds `C`'s implementation first.

The `super` keyword in traits refers to the next trait in the linearization order, not a fixed parent. This enables the **stackable modifications** pattern where traits build on each other:

```scala
trait Base {
  def process(s: String): String = s
}

trait Trimmer extends Base {
  override def process(s: String): String = super.process(s.trim)
}

trait UpperCaser extends Base {
  override def process(s: String): String = super.process(s.toUpperCase)
}

class Pipeline extends Trimmer with UpperCaser

val p = new Pipeline
p.process("  hello  ")   // "HELLO" — UpperCaser runs first, then Trimmer
```

---

## Traits as Type Constraints

Traits are also used to define type boundaries — ensuring that a parameter has certain capabilities:

```scala
trait Printable {
  def prettyPrint(): String
}

def display(item: Printable): Unit = {
  println(item.prettyPrint())
}
```

Any class that mixes in `Printable` can be passed to `display`. This is the trait-as-interface pattern, and it's how Scala achieves polymorphism without deep class hierarchies.
