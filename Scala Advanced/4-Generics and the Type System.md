# Generics and the Type System

Scala's type system is one of its defining features. We've already used generics implicitly every time we wrote `List[Int]` or `Option[String]`. Here we'll look at how to write our own generic methods and classes, what variance does, how to constrain type parameters, and a brief tour of the more advanced ideas — type classes and higher-kinded types — that show up in libraries we'll encounter.

---

## Type Parameters

A **type parameter** lets a method or class work with values of any type, while still keeping that type known to the compiler. We declare type parameters in square brackets, before the regular parameter list:

```scala
def first[T](xs: List[T]): T = xs.head

first(List(1, 2, 3))           // 1, with T inferred as Int
first(List("a", "b"))          // "a", with T inferred as String
```

The compiler infers `T` from the call site. We rarely have to write `first[Int](...)` explicitly — though we can, if inference fails or we want to be explicit.

Classes can take type parameters too:

```scala
class Box[T](val contents: T)

val b1 = new Box(42)           // Box[Int]
val b2 = new Box("hello")      // Box[String]
```

Type parameters give us **parametric polymorphism**: one definition that works for many types, with no loss of type safety. The compiler checks that `b1.contents + 1` is fine and `b2.contents + 1` is a type error.

---

## Variance

When a type takes a parameter — like `List[T]` — we have to decide how that container relates to its parameter's subtype hierarchy. If `Dog` is a subtype of `Animal`, is `List[Dog]` a subtype of `List[Animal]`? That question is **variance**.

Scala has three variance positions, written into the type parameter declaration:

- **Invariant** — the default, written `[T]`. `Box[Dog]` and `Box[Animal]` are unrelated, even though `Dog <: Animal`.
- **Covariant** — written `[+T]`. `Box[Dog] <: Box[Animal]` whenever `Dog <: Animal`. The container varies in the same direction as its parameter.
- **Contravariant** — written `[-T]`. `Box[Animal] <: Box[Dog]`. The container varies opposite to its parameter.

```scala
class Producer[+T]               // covariant — produces Ts
class Consumer[-T]               // contravariant — consumes Ts
class Container[T]               // invariant — both
```

The rule of thumb: containers that **only produce** values of `T` (read-only) can be covariant. Things that **only consume** `T` (write-only) can be contravariant. Anything that does both must be invariant. That's why `List[+T]` is covariant (you only read from it) but mutable containers like `Array[T]` are invariant.

Function types capture this neatly: `Function1[-A, +B]` is contravariant in its argument and covariant in its result, because functions consume their argument and produce their result.

We only have to think hard about variance when we're designing our own generic library code. Application code mostly consumes existing types whose variance is already chosen.

---

## Bounded Type Parameters

A plain `[T]` means "any type." Often we want to narrow that — to require that `T` be a subtype of something (so we can call its methods) or a supertype of something (so we can put a known value into it).

**Upper bound** — `T <: Upper` means `T` must be `Upper` or a subtype:

```scala
def biggestArea[T <: Shape](shapes: List[T]): T =
  shapes.maxBy(_.area)
```

Inside `biggestArea`, the compiler knows every `T` has an `.area` method because `T <: Shape`.

**Lower bound** — `T >: Lower` means `T` must be `Lower` or a supertype. Less common, but useful in covariant contexts where we need to *add* a more general value into a structure:

```scala
class Stack[+A] {
  def push[B >: A](x: B): Stack[B] = ???
}
```

This says "if you push something onto a `Stack[A]`, the result is a stack of the most-specific common supertype." Pushing a `Cat` onto a `Stack[Dog]` produces a `Stack[Animal]`.

We can combine bounds: `T >: Lower <: Upper`.

---

## Type Classes (the Pattern)

A **type class** is a way to add behavior to types we don't own — without modifying them and without forcing them into a class hierarchy. It's a pattern, not a built-in language feature in Scala 2; we encode it with a trait, instances, and implicits.

The structure has three parts. **First**, a trait that describes the capability:

```scala
trait Show[A] {
  def show(a: A): String
}
```

**Second**, instances for each type we want to support:

```scala
implicit val showInt: Show[Int] =
  (a: Int) => a.toString

implicit val showString: Show[String] =
  (a: String) => s""""$a""""
```

**Third**, a method that requires a `Show[A]` to do its work:

```scala
def print[A](a: A)(implicit s: Show[A]): Unit =
  println(s.show(a))

print(42)         // 42
print("hello")    // "hello"
```

The compiler finds the right `Show` instance based on the call site's type. We can add a `Show[MyType]` instance later, in a new file, without touching `MyType` itself. This is what libraries like Cats and Spark's encoders use to add capabilities to user-defined types.

The deeper theory of type classes (laws, derivation, hierarchies) is a substantial topic on its own. For now, the takeaway is the shape: trait + implicit instances + methods that take an implicit instance.

---

## Higher-Kinded Types (Brief)

A regular type parameter like `T` stands for a complete type — `Int`, `String`, `List[Int]`. A **higher-kinded type parameter** stands for a *type constructor* — something that takes a type to produce a type, like `List` (which needs a `T` to become `List[T]`) or `Option`.

The syntax is `F[_]`:

```scala
trait Container[F[_]] {
  def empty[A]: F[A]
  def add[A](fa: F[A], a: A): F[A]
}
```

`F[_]` is a placeholder for any single-argument type constructor. We can have one `Container` instance for `List`, another for `Option`, and so on.

This is how libraries like Cats abstract over `List`, `Option`, `Future`, and other "things that hold a value of type A." We can write code that works for *any* such container, parameterized over `F[_]`.

Higher-kinded types are powerful and abstract enough that we don't reach for them in everyday application code. We mention them here because they show up the moment we start reading the signatures of functional libraries, and the syntax can be opaque without context.
