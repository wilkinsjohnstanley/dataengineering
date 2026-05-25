# Lab 3: Case Classes

In this lab you'll learn case classes — Scala's way of defining plain data containers. They're roughly equivalent to Python's `@dataclass(frozen=True)`, but more deeply integrated into the language.

Case classes are the foundation of typed Spark Datasets, so this short lab pays off heavily later.

## Setup

Create `Lab3.scala`:

```scala
object Lab3 {
  def main(args: Array[String]): Unit = {
    // We'll add code here as we go
  }
}
```

Compile and run:

```bash
scalac Lab3.scala
scala Lab3
```

---

## Exercise 1: Defining and Instantiating a Case Class

Define a case class **outside** of `main` (and outside of `object Lab3`, at the top of the file):

```scala
case class Person(name: String, age: Int)

object Lab3 {
  def main(args: Array[String]): Unit = {
    val alice = Person("Alice", 30)
    val bob   = Person("Bob", 25)

    println(alice)
    println(bob)
  }
}
```

**What to notice:**
- `case class Person(name: String, age: Int)` defines a class with two fields, in one line.
- No `new` keyword needed — `Person("Alice", 30)` works directly. (Behind the scenes, the compiler generated a companion object with an `apply` method.)
- `println(alice)` produces `Person(Alice,30)` — case classes get a sensible `toString` for free.
- The fields (`name`, `age`) are immutable `val`s by default.

Run it. Output:
```
Person(Alice,30)
Person(Bob,25)
```

---

## Exercise 2: Field Access and `.copy`

Case classes give you read access to fields and a `.copy` method for "modified copies" — since the original is immutable, you create a new instance with some fields changed.

```scala
val alice = Person("Alice", 30)

println(alice.name)   // field access
println(alice.age)

val olderAlice = alice.copy(age = 31)
println(olderAlice)
println(alice)        // unchanged
```

**What to notice:**
- `.name` and `.age` are field accessors. No parentheses — these are `val`s, not methods.
- `.copy(age = 31)` returns a **new** `Person` with the same name but age 31. The original `alice` is untouched.
- You can change any subset of fields with `.copy`. Unspecified fields keep their original values.
- This is the immutable-update pattern you'll use everywhere in Scala.

Run it. Output:
```
Alice
30
Person(Alice,31)
Person(Alice,30)
```

---

## Exercise 3: Pattern Matching / Destructuring

Case classes work seamlessly with `match` — you can destructure them directly.

```scala
val alice = Person("Alice", 30)

val description = alice match {
  case Person(name, age) if age >= 18 => s"$name is an adult"
  case Person(name, _)                => s"$name is a minor"
}

println(description)
```

**What to notice:**
- `case Person(name, age)` extracts the fields into local bindings `name` and `age`.
- The compiler verifies that `Person` has exactly two fields — if you change the case class definition later, the compiler will catch outdated patterns.
- `_` is a wildcard for fields you don't care about.
- Guards (`if age >= 18`) work the same way they did in Lab 1.

Try it with a few different ages to see both branches fire.

Run it. With `Person("Alice", 30)`:
```
Alice is an adult
```

---

## Exercise 4: Equality

Case classes use **value equality** by default — two instances are equal if all their fields are equal. This contrasts with regular classes (and Java), where `==` checks reference identity.

```scala
val alice1 = Person("Alice", 30)
val alice2 = Person("Alice", 30)
val bob    = Person("Bob", 25)

println(alice1 == alice2)   // true — same field values
println(alice1 == bob)      // false
println(alice1 eq alice2)   // false — different objects in memory
```

**What to notice:**
- `==` does what you'd expect from Python: compares values, not references.
- `eq` is reference equality (rarely used).
- Case classes also automatically get a sensible `hashCode`, so they work correctly as keys in `Map` and elements in `Set`.
- Regular (non-case) classes don't get this for free — you'd have to write `equals` and `hashCode` yourself.

Run it. Output:
```
true
false
false
```

---

## Recap

In a single line of code, `case class Person(name: String, age: Int)` gave you:

- A constructor (no `new` needed)
- Public, immutable fields with accessors
- A sensible `toString`
- Value-based `equals` and `hashCode`
- A `.copy` method for immutable updates
- Destructuring support in pattern matches

This is why case classes are the standard way to model data in Scala — and why Spark uses them as the foundation for typed Datasets.

---

## Challenge: Mini Library Catalog

Define a case class `Book` with these fields:
- `title: String`
- `author: String`
- `year: Int`
- `pages: Int`

Then use the `List[Book]` below to answer the following questions about your catalog.

**Sample data:**

```scala
val library = List(
  Book("The Great Gatsby",     "F. Scott Fitzgerald", 1925, 180),
  Book("To Kill a Mockingbird","Harper Lee",          1960, 281),
  Book("1984",                 "George Orwell",       1949, 328),
  Book("The Road",             "Cormac McCarthy",     2006, 287),
  Book("Educated",             "Tara Westover",       2018, 334),
  Book("Project Hail Mary",    "Andy Weir",           2021, 476),
  Book("Pachinko",             "Min Jin Lee",         2017, 490)
)
```

**Tasks:**

1. **Books published after 2000** — return a `List[Book]`.
2. **Unique authors** — return a `Set[String]` of all distinct authors in the catalog.
3. **Longest book** — return the single `Book` with the most pages.
4. **Total page count** — sum the `pages` field across the entire library.

Print the result of each.

**Hints:**
- For (1), use `.filter` on the `year` field.
- For (2), use `.map` to extract authors, then `.toSet` to deduplicate.
- For (3), `.maxBy(_.pages)` returns the element with the highest value of that field.
- For (4), `.map(_.pages).sum` extracts the page counts and sums them.

**Expected output (with the sample data):**
```
Books after 2000: List(Book(The Road,Cormac McCarthy,2006,287), Book(Educated,Tara Westover,2018,334), Book(Project Hail Mary,Andy Weir,2021,476), Book(Pachinko,Min Jin Lee,2017,490))
Unique authors: Set(F. Scott Fitzgerald, Harper Lee, George Orwell, Cormac McCarthy, Tara Westover, Andy Weir, Min Jin Lee)
Longest book: Book(Pachinko,Min Jin Lee,2017,490)
Total pages: 2376
```