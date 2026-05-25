# Concurrency

Scala's standard concurrency primitive is the **`Future`** — an asynchronous computation that may or may not have completed yet. Unlike threads, which we manage explicitly, futures are values we compose. They map and flatMap and chain together using the same combinators we use for collections, which keeps async code looking a lot like the synchronous code around it.

---

## `Future`

A `Future[T]` represents a computation that will eventually produce a `T` (or fail with an exception). We start one with `Future { ... }`:

```scala
import scala.concurrent.Future
import scala.concurrent.ExecutionContext.Implicits.global

val f: Future[Int] = Future {
  Thread.sleep(1000)
  42
}
```

The block runs on some thread *other than* the one that called `Future { ... }`. The call returns immediately — `f` is the handle. We don't know whether the work has finished yet, and the rest of our program continues.

Futures can fail. If the body throws, the future completes as a `Failure`. The result type is effectively `Try[T]` — exceptions are captured as values, not propagated to whoever started the future.

---

## `ExecutionContext`

Every `Future` operation needs an **`ExecutionContext`** — a thread pool that decides where the work runs. The compiler enforces this: the operations take an implicit `ExecutionContext`, and our code won't compile without one in scope.

The simplest way to get one is the global default:

```scala
import scala.concurrent.ExecutionContext.Implicits.global
```

This pool is fine for general-purpose computation but **not appropriate for blocking work** — blocking IO, JDBC calls, network calls without an async client. The global pool is sized for CPU-bound work; if we tie up its threads with blocking calls, the whole pool stalls.

For blocking work, define a dedicated execution context:

```scala
import java.util.concurrent.Executors
import scala.concurrent.ExecutionContext

val blockingEC: ExecutionContext =
  ExecutionContext.fromExecutor(Executors.newFixedThreadPool(16))
```

Now `Future { jdbcCall() }(blockingEC)` runs on a separate pool that won't starve the rest of the application.

The mental model: `ExecutionContext` is *where* the work runs. We choose pools based on what kind of work it is — CPU-bound, blocking, scheduled, etc.

---

## Composing Futures

The reason `Future` is pleasant to work with is that it composes the same way collections and `Option` do. We don't poll, callback, or wait — we transform.

**`map`** turns the eventual result into something else:

```scala
val total: Future[Int]   = Future { 1 + 2 }
val double: Future[Int]  = total.map(_ * 2)
```

`double` is a future that completes when `total` completes, with the value doubled. We've described the dependency without writing any callback code.

**`flatMap`** chains a second async step that depends on the first:

```scala
def fetchUserId(name: String): Future[Int]    = ???
def fetchOrders(userId: Int): Future[List[Order]] = ???

val orders: Future[List[Order]] =
  fetchUserId("alice").flatMap(id => fetchOrders(id))
```

This runs `fetchUserId`, waits for the result, then runs `fetchOrders` with that result — all without blocking the calling thread. The chain is async end-to-end.

**`for` comprehensions** make multi-step pipelines readable. Because `Future` has `map` and `flatMap`, comprehensions just work:

```scala
val summary: Future[String] = for {
  user   <- fetchUser(123)
  orders <- fetchOrders(user.id)
  total  <- computeTotal(orders)
} yield s"${user.name}: $$total"
```

Each step waits for the previous one. The whole chain is async, and any failure short-circuits to a `Failure`.

A subtle but important point: futures **start when they're constructed**, not when they're combined. To run two futures in **parallel**, we have to construct both before we start composing:

```scala
val f1 = fetchA()                  // starts immediately
val f2 = fetchB()                  // starts immediately, in parallel

val combined = for {
  a <- f1
  b <- f2
} yield (a, b)
```

If we put the constructions inside the `for` (as `for { a <- fetchA(); b <- fetchB() } ...`), they would run sequentially — `fetchB` wouldn't start until `fetchA` completed. That's the most common parallelism mistake people make with futures.

---

## Awaiting Results

In application code, we usually want to keep the async chain going all the way to the boundary (HTTP handler, main method, etc.). When we genuinely have to **block** for a result — typically in tests or short scripts — we use `Await.result`:

```scala
import scala.concurrent.Await
import scala.concurrent.duration._

val result: Int = Await.result(future, 5.seconds)
```

`Await` blocks the calling thread until the future completes or the timeout fires (in which case it throws `TimeoutException`). It's a code smell in production application code — most often a sign that we should keep the future alive instead. In the entry point of a program, where we have to wait for the whole chain to finish, it's appropriate.

---

## `Promise`

A `Future` represents a result that's being computed somewhere. A **`Promise`** is the writer end of that pipe — something we explicitly complete (with success or failure) ourselves. Every `Promise[T]` has an associated `Future[T]` we hand out to consumers:

```scala
import scala.concurrent.Promise

val p: Promise[Int] = Promise()
val f: Future[Int] = p.future

// somewhere else, when work completes:
p.success(42)         // or p.failure(new RuntimeException("boom"))
```

We rarely create promises directly in everyday code. They're mostly used to **bridge** non-future-based async APIs (callbacks, listeners) into the future world: register a callback that calls `promise.success(value)` when the result arrives, and hand out `promise.future` to callers.

---

## Ecosystem Alternatives

`Future` is the standard library's answer for async work, and it's everywhere. But it has known limitations — it's eager (runs as soon as constructed), the failure type is fixed to `Throwable`, and cancellation isn't really supported. Several libraries offer richer effect models:

- **Akka** — actor-based concurrency. Models systems as networks of actors that exchange messages, with supervision for fault tolerance. Used at scale for distributed systems and streaming. (Akka Streams in particular is widely used for high-throughput data flows.)
- **Cats Effect** — pure-functional concurrency via the `IO` data type. `IO[A]` describes a computation that, when run, produces an `A`; nothing happens until we explicitly run it. Strong support for cancellation, resource management, and concurrent composition.
- **ZIO** — alternative effect system in a similar spirit to Cats Effect, with `ZIO[R, E, A]` (environment, error, and result types all in the type signature). Strong on dependency injection, error handling, and observability.

These are deep ecosystems; covering them properly is its own course. The takeaway is just to know they exist — production Scala teams routinely pick one of these over plain `Future` for non-trivial async work, and the differences are real (especially around resource safety and cancellation). For Spark jobs, we generally don't need any of them — Spark manages its own concurrency, and our code looks synchronous on top of it.
