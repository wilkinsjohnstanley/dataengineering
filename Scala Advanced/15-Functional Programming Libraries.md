# Functional Programming Libraries

The Scala standard library gives us most of what we need for everyday code: collections, `Option`, `Try`, `Either`, `Future`. Beyond that sits a smaller, deeper functional programming ecosystem — **Cats**, **Cats Effect**, and **ZIO** — that pushes the same ideas much further. We won't cover them in depth here. The goal is to know what they are, what problems they solve, and when we might reach for them.

---

## Cats

**Cats** is a library of functional abstractions for Scala. It provides type classes — `Functor`, `Applicative`, `Monad`, `Semigroup`, `Monoid`, `Traverse`, and many more — along with instances for the standard library types and a large set of derived combinators built on top of them.

The core idea is to **abstract over the shape of computation**. We've already used `map` on `List`, `Option`, `Future`, and `Either`. Each one has a `map`, but those are independent definitions that happen to share a name. Cats' `Functor` type class captures "things that have a `map`" as a single concept, which lets us write code generic across all of them:

```scala
import cats.Functor
import cats.implicits._

def increment[F[_]: Functor](fa: F[Int]): F[Int] = fa.map(_ + 1)

increment(List(1, 2, 3))    // List(2, 3, 4)
increment(Option(5))        // Some(6)
```

That same pattern compounds. `Monad` adds `flatMap` and lets us write code generic over chains-of-async-or-optional-or-list-or-anything. `Traverse` lets us swap "list of futures" for "future of list" in a single call. `Applicative` lets us combine independent computations in parallel. The deeper we go, the more the abstractions pay off — and the steeper the learning curve.

For day-to-day Spark or data engineering code, Cats is rarely necessary. For teams building libraries, internal frameworks, or pure-functional services, it's a foundation.

---

## Cats Effect

**Cats Effect** builds on Cats and adds an effect type — `IO[A]` — that represents a computation producing an `A`. The crucial property: `IO` values are **descriptions** of work, not the work itself. They don't run when constructed; they run only when we explicitly evaluate them.

```scala
import cats.effect.IO

val program: IO[Unit] = for {
  _ <- IO(println("step 1"))
  _ <- IO(println("step 2"))
  _ <- IO(println("step 3"))
} yield ()

// Nothing has printed yet — program is just a description
program.unsafeRunSync()   // Now the prints happen
```

Compared to `Future`, which is **eager** (starts running as soon as constructed), `IO` is **lazy** and **referentially transparent** — substituting an `IO` value for its definition produces equivalent behavior, the same way it would for a pure value. That property is what lets Cats Effect support powerful features that `Future` can't:

- **Cancellation.** An `IO` can be canceled mid-flight, and its cleanup actions (resource releases, finalizers) still run.
- **Resource safety.** The `Resource` type expresses "acquire and release" as a value; nested resources release in reverse order even on errors or cancellation. Replaces try/finally with a composable abstraction.
- **Concurrency primitives.** `Ref`, `Deferred`, `Semaphore`, `Queue` — concurrent data structures designed to compose with `IO`.
- **Stronger fiber model.** Lightweight green threads (fibers) that the runtime schedules across OS threads, with structured concurrency.

Cats Effect is a serious commitment — adopting it shapes how an entire codebase is written. The benefits are most visible in long-running concurrent services where resource leaks, cancellation, and shutdown semantics matter. For batch Spark jobs, the value is much smaller.

---

## ZIO

**ZIO** is an alternative effect system addressing similar problems with a different design. The headline difference is the type signature:

```scala
ZIO[R, E, A]
```

A `ZIO[R, E, A]` is a computation that:

- Requires an environment of type **`R`** to run (dependencies — database, config, logger).
- May fail with an error of type **`E`** (typed errors, not just `Throwable`).
- Produces a value of type **`A`** on success.

Compared to Cats Effect's `IO[A]`, ZIO bakes in **dependency injection** (via the `R` parameter) and **typed errors** (via the `E` parameter). Both libraries cover the same conceptual territory — pure functional concurrency, resource safety, cancellation, structured concurrency — but they make different choices about ergonomics and explicitness.

```scala
import zio._

val program: ZIO[Any, Throwable, Unit] = for {
  _ <- Console.printLine("step 1")
  _ <- Console.printLine("step 2")
} yield ()
```

ZIO's ecosystem includes its own streaming library (ZIO Streams), HTTP framework (ZIO HTTP), and testing framework (ZIO Test), all designed to compose cleanly with `ZIO` itself. Picking ZIO often means buying into that ecosystem.

The choice between Cats Effect and ZIO is largely a matter of team preference and existing investment. Both are mature, both are actively developed, both are production-ready. They tend to attract slightly different communities and styles, but the underlying ideas are very similar.

---

## When These Libraries Earn Their Keep

For most Spark and data engineering work, the standard library is enough. Spark's transformations are functional in spirit, the cluster handles concurrency, and the sequence of "read, transform, write" doesn't need a sophisticated effect system on top of it. Reaching for Cats or Cats Effect on a Spark job tends to add complexity without commensurate benefit.

Where these libraries shine:

- **Long-running services** with rich concurrency — HTTP servers, message processors, background workers. Resource safety, cancellation, and structured concurrency genuinely matter.
- **Pipelines that combine streaming, async IO, and complex error handling** — beyond what `Future` and try/catch handle gracefully.
- **Library code** that needs to be polymorphic over effect types or composable with multiple ecosystems.
- **Teams that want stronger correctness guarantees** — referential transparency, exhaustive error types, principled concurrency.

The takeaway is to know these exist and roughly what they offer. If we end up on a team that's already using them, the patterns will start to make sense as we work through real code. If we don't, the standard library is plenty for the work in front of us — and the fundamentals we've learned here transfer directly.
