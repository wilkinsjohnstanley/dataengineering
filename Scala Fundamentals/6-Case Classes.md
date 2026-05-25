# Case Classes

**Case classes** are Scala's lightweight mechanism for defining data-holding classes. They give us a clean way to model structured data without the boilerplate that Java would require — no manual constructor, `equals`, `hashCode`, or `toString`. They're the workhorse of Scala-based Spark code, where they define schemas for typed Datasets.

---

## Defining a Case Class

```scala
case class Person(name: String, age: Int)
```

That single line gives us a complete data type. The equivalent Java class — with a constructor, getters, `equals`, `hashCode`, and `toString` — would easily run 30 lines.

---

## What We Get for Free

The `case` keyword triggers the compiler to generate several things automatically.

### Construction Without `new`

We create instances directly:

```scala
val alice = Person("Alice", 30)   // No 'new' keyword needed
```

The compiler generates an **apply method** on the companion object that handles construction, so `Person("Alice", 30)` is really `Person.apply("Alice", 30)`.

### Immutable Public Fields

Parameters become public, immutable fields:

```scala
alice.name        // "Alice"
alice.age         // 30
// alice.age = 31  // Won't compile — fields are immutable
```

Case class parameters are `val` by default. To get mutable fields (rarely a good idea), we'd write `case class Person(var name: String, var age: Int)`.

### Sensible `toString`

```scala
println(alice)    // Person(Alice,30)
```

Compare this to a regular class, which would print something like `Person@4a574`.

### Structural Equality

Two case class instances with the same field values are considered equal:

```scala
val alice2 = Person("Alice", 30)
alice == alice2   // true — compares by field values, not by reference
```

This is called **structural equality**, and it's a significant difference from regular classes, where `==` checks reference identity by default.

### `copy` Method

Since case classes are immutable, we can't change a field on an existing instance. Instead, `copy` creates a new instance with selected fields changed:

```scala
val bob = alice.copy(name = "Bob")
// Person(Bob, 30) — age carries over, name is updated

val older = alice.copy(age = alice.age + 1)
// Person(Alice, 31)
```

Named arguments are conventional with `copy` — they make it clear which field we're updating.

---

## Pattern Matching

Case classes work seamlessly with `match`. The compiler generates an extractor that lets us **destructure** instances:

```scala
val person = Person("Alice", 30)

person match {
  case Person(name, age) if age >= 18 => s"$name is an adult"
  case Person(name, _)                => s"$name is a minor"
}
```

The `Person(name, age)` pattern binds the field values to local names. We can use `_` to ignore fields we don't care about. This is the main reason to model data with case classes when we plan to pattern match on it.

We can also destructure directly in a `val`:

```scala
val Person(name, age) = alice
// name = "Alice", age = 30
```

---

## Case Classes vs Regular Classes

| Feature | Case Class | Regular Class |
|---|---|---|
| Fields | `val` by default (immutable, public) | Private by default |
| `equals` / `hashCode` | Structural (by field values) | Reference identity |
| `toString` | Includes class name and fields | Default JVM (e.g. `Person@4a574`) |
| `copy` method | Auto-generated | Must be written manually |
| Pattern matching | Fully supported | Requires manual `unapply` |
| Construction | No `new` required | `new` required |

Use a case class when the primary purpose of the type is to **hold data**. Use a regular class when the type has complex behavior, mutable state, or when reference identity matters more than content.

---

## Nested Case Classes

Case classes can hold any types, including other case classes:

```scala
case class Address(street: String, city: String, zip: String)
case class Employee(name: String, age: Int, address: Address)

val emp = Employee("Carol", 28, Address("123 Main St", "Austin", "78701"))
emp.address.city   // "Austin"
```

The `copy` method works one level at a time. To update a nested field, we copy at each level:

```scala
val moved = emp.copy(address = emp.address.copy(city = "Dallas"))
```

---

## Default Values and Optional Fields

Like regular methods, case class parameters can have defaults:

```scala
case class Config(host: String, port: Int = 8080, ssl: Boolean = false)

val dev  = Config("localhost")                       // Config(localhost, 8080, false)
val prod = Config("api.example.com", ssl = true, port = 443)
```

Named arguments shine here — they let us skip over defaulted parameters and make non-trivial constructions self-documenting at the call site.

---

## Why Spark Loves Case Classes

Case classes are central to Scala-based Spark development because they define the **schema** for typed Datasets. A case class maps directly to a row structure:

```scala
case class Sale(product: String, amount: Double, region: String)

import spark.implicits._
val sales = Seq(
  Sale("Widget", 29.99, "North"),
  Sale("Gadget", 49.99, "South")
).toDS()
```

Spark uses the case class fields to infer column names and types, generates an **encoder** for serialization, and lets us write strongly-typed transformations:

```scala
val highValue = sales.filter(_.amount > 30.0)
// Compile-time check: `amount` exists and is a Double
```

If we typo `amount` as `amout`, we get a compile error rather than a runtime failure halfway through the job. That's the central appeal of working in typed Datasets, and case classes are how we get there.
