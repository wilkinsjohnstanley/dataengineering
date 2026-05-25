# Case Classes

**Case classes** are Scala's lightweight mechanism for creating data-holding classes. They give us a clean way to define structured data without the boilerplate that Java would require — no need to manually write constructors, `equals`, `hashCode`, or `toString`.

---

## Defining a Case Class

```scala
case class Person(name: String, age: Int)
```

That single line gives us a complete data type. Compare that to the equivalent Java, which would need a class definition, a constructor, getter methods, `equals()`, `hashCode()`, and `toString()` — easily 30+ lines.

---

## What We Get for Free

The `case` keyword triggers the compiler to generate several things automatically:

**Constructor without `new`.** We can create instances directly:

```scala
val alice = Person("Alice", 30)   // No 'new' keyword needed
```

**Immutable fields.** Parameters are `val` by default — publicly accessible but not reassignable:

```scala
alice.name   // "Alice"
alice.age    // 30
// alice.age = 31  // Won't compile — fields are immutable
```

**Sensible `toString`.** Prints the class name and field values:

```scala
println(alice)   // Person(Alice,30)
```

**Structural `equals` and `hashCode`.** Two case class instances with the same field values are considered equal:

```scala
val alice2 = Person("Alice", 30)
alice == alice2   // true — compares by field values, not reference
```

This is a significant difference from regular classes, where `==` checks reference equality by default.

**`copy` method.** Creates a new instance with some fields changed:

```scala
val bob = alice.copy(name = "Bob")
// Person(Bob, 30) — age carries over, name is updated
```

Since case classes are immutable, `copy` is the standard way to derive a modified version of an existing instance.

---

## Case Classes vs. Regular Classes

| Feature | Case Class | Regular Class |
|---|---|---|
| Fields | `val` by default (immutable, public) | Private by default |
| `equals` / `hashCode` | Based on field values (structural) | Based on reference identity |
| `toString` | Includes class name and field values | Default JVM output (e.g., `Person@4a574`) |
| `copy` method | Auto-generated | Must be written manually |
| Pattern matching | Fully supported (compiler generates extractor) | Requires manual `unapply` |
| Constructor | No `new` needed | `new` required |

Use case classes when the primary purpose of the class is to hold data. Use regular classes when the class has complex behavior, mutable state, or when identity matters more than content.

---

## Nested and Complex Case Classes

Case classes can hold any types, including other case classes:

```scala
case class Address(street: String, city: String, zip: String)
case class Employee(name: String, age: Int, address: Address)

val emp = Employee("Carol", 28, Address("123 Main St", "Austin", "78701"))
emp.address.city   // "Austin"
```

The `copy` method works at one level — to update a nested field, we need to copy at each level:

```scala
val moved = emp.copy(address = emp.address.copy(city = "Dallas"))
```

---

## Case Classes in Spark

Case classes are heavily used in Spark because they define the **schema** for typed DataSets. A case class maps directly to a row structure:

```scala
case class Sale(product: String, amount: Double, region: String)

import spark.implicits._
val sales = Seq(
  Sale("Widget", 29.99, "North"),
  Sale("Gadget", 49.99, "South")
).toDS()
```

Spark uses the case class fields to infer column names and types. This is one of the main reasons case classes are so central to Scala-based Spark development.

---

## Default Values and Optional Fields

Case class parameters can have default values:

```scala
case class Config(host: String, port: Int = 8080, ssl: Boolean = false)

val dev = Config("localhost")                  // Config(localhost, 8080, false)
val prod = Config("api.example.com", ssl = true, port = 443)
```

Named arguments make it clear which fields we're setting, especially when skipping over defaults.
