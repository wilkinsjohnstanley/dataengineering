# Advanced Pattern Matching

We've already used `match` to compare against literals and a wildcard. Pattern matching does much more than that — it's a small language of its own for inspecting and destructuring data. Once we're fluent in it, a lot of code that would otherwise be nested `if`/`else` collapses into a single readable expression.

---

## Guards

A **guard** is an `if` clause attached to a case. The case matches only when the pattern matches *and* the guard is true:

```scala
val n = 7

n match {
  case x if x < 0  => "negative"
  case 0           => "zero"
  case x if x < 10 => "small"
  case _           => "large"
}
```

Guards let us split a single pattern into multiple cases based on the value's properties — useful when literals or types alone aren't enough to decide. They keep the `match` flat instead of pushing the conditional logic into the right-hand side.

A common shape is matching a structure and then guarding on its contents:

```scala
case class Order(id: Int, total: Double)

order match {
  case Order(_, t) if t > 1000 => "high value"
  case Order(_, t) if t > 100  => "medium"
  case _                       => "low"
}
```

---

## Type Patterns

A **type pattern** matches based on the runtime type of the value:

```scala
def describe(x: Any): String = x match {
  case s: String  => s"string of length ${s.length}"
  case n: Int     => s"int: $n"
  case d: Double  => s"double: $d"
  case xs: List[_] => s"list of ${xs.length} items"
  case _          => "something else"
}
```

The bound name (`s`, `n`, `d`) is typed as that type inside the case body — we can call `s.length` because the compiler knows `s: String`.

There's a JVM-level caveat worth knowing: type erasure. At runtime, `List[Int]` and `List[String]` are both just `List`. We **can't** match on a parameterized type and have the parameter checked:

```scala
xs match {
  case _: List[Int]    => "ints"          // Compiler warning — Int is erased
  case _: List[String] => "strings"
}
```

Use `_` for the parameter (`List[_]`) and inspect contents separately if needed. This is one of the few places where the JVM's runtime model leaks into Scala's type system.

---

## Sequence Patterns

Lists, sequences, arrays, and similar collections support pattern matching on their structure. The two essential shapes:

**Match a fixed length:**

```scala
List(1, 2, 3) match {
  case List(a, b, c) => s"three items: $a $b $c"
  case _             => "something else"
}
```

**Match head and tail with `_*`:**

```scala
List(1, 2, 3, 4) match {
  case List(first, _*)         => s"first is $first"
  case Nil                     => "empty"
}

List(1, 2, 3, 4) match {
  case List(a, b, rest @ _*)   => s"a=$a b=$b rest=$rest"
}
```

`_*` matches "any number of remaining elements." Combine it with `@` (next section) to bind the remainder.

The classic alternative, used a lot in recursive functions, is the **cons** pattern with `::`:

```scala
def length[A](xs: List[A]): Int = xs match {
  case Nil          => 0
  case _ :: tail    => 1 + length(tail)
}
```

`head :: tail` matches a non-empty list and binds `head` to its first element, `tail` to the rest. `Nil` matches the empty list. This pair of patterns is the bread and butter of recursive list processing.

---

## Binding With `@`

The `@` sign **binds a name to a pattern** while still pattern-matching its inner structure. This is useful when we want both the parts and the whole:

```scala
val x: Option[Int] = Some(42)

x match {
  case s @ Some(n) => println(s"matched $s, n is $n")
  case None        => println("nothing")
}
```

Without `@`, we'd have to either skip the destructuring (and lose access to `n`) or rebuild the `Some(n)` afterwards.

It works inside any pattern:

```scala
case class Box(label: String, value: Int)

box match {
  case b @ Box(_, v) if v > 100 => log(b)        // we need the whole Box
  case _                        => ()
}

list match {
  case full @ List(first, _, _*) => println(s"first=$first all=$full")
}
```

The form is `name @ pattern`. Read it as "the value as a whole, when it matches this pattern."

---

## Custom Extractors With `unapply`

Pattern matching on case classes works because the compiler auto-generates an `unapply` method on the companion object. We can define our own extractors — for non-case-class types, or to apply custom logic — by writing an `object` with an `unapply`:

```scala
object Even {
  def unapply(n: Int): Option[Int] = if (n % 2 == 0) Some(n) else None
}

42 match {
  case Even(n) => s"$n is even"
  case _       => "odd"
}
```

The convention: `unapply` returns `Option`. `Some(...)` means "matched, here's the extracted value(s)"; `None` means "didn't match, try the next case." For multiple values, return `Some` of a tuple.

Extractors compose with other patterns — they're not limited to top-level matching:

```scala
object Email {
  def unapply(s: String): Option[(String, String)] =
    s.split("@", 2) match {
      case Array(user, domain) => Some((user, domain))
      case _                   => None
    }
}

val input = "alice@example.com"

input match {
  case Email(user, domain)         => s"user: $user, domain: $domain"
  case s if s.isEmpty              => "empty"
  case _                           => "not an email"
}

List("a@b.com", "noemail", "c@d.com").collect {
  case Email(user, _) => user
}
// List("a", "c")
```

Extractors are how libraries make their types feel "first-class" in pattern matches. Spark, for example, ships extractor objects that let us match against `Row` shapes or expression trees. Writing our own is a useful trick when we have a type that consistently needs to be inspected or destructured the same way.

---

## Pulling It Together

A single `match` can use all of these — type patterns, destructuring, guards, bindings, and custom extractors — together. The result reads like a precise specification:

```scala
def summary(x: Any): String = x match {
  case s: String if s.isEmpty                  => "empty string"
  case Email(user, _)                          => s"email from $user"
  case xs: List[_] if xs.isEmpty               => "empty list"
  case full @ List(first, _, _*)               => s"list of ${full.size} starting with $first"
  case Even(n)                                 => s"even number: $n"
  case n: Int                                  => s"odd number: $n"
  case _                                       => "other"
}
```

When pattern matching feels heavyweight, it's usually a sign that the data isn't shaped right — the cases are doing work to make up for a missing ADT or a too-loose type. When it feels light, it's because the data and the patterns are both speaking the same language.
