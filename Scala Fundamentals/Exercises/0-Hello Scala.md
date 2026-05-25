# Lab 0: Hello, Scala

Your first Scala program. This lab walks you through writing and running a minimal Scala program, then progressively adds complexity until you discover *why* compiling matters.

## Setup

Create a folder for your Scala work, and inside it create a file called `Hello.scala`. Open it in VSCode (or the editor of your choice).

---

## Exercise 1: The Simplest Hello, Scala

Type the following into `Hello.scala`:

```scala
object Hello {
  def main(args: Array[String]): Unit = {
    println("Hello, Scala!")
  }
}
```

Open a terminal in the same folder, and run it directly — no compile step needed:

```bash
scala Hello.scala
```

You should see:
```
Hello, Scala!
```

**What to notice:**
- `object Hello` defines a **singleton** — Scala has no `static` keyword, so anything that would be a static method in Java goes inside an `object`.
- `def main(args: Array[String]): Unit` — the JVM entry point. The name and signature are required.
  - `args: Array[String]` — command-line arguments, like `sys.argv` in Python.
  - `: Unit` — Scala's equivalent of `void`. The method returns no useful value.
- `scala Hello.scala` runs the file directly. For simple programs, this is enough — no compilation needed.

---

## Exercise 2: Add a Helper Method

Now refactor: move the `println` into its own method, and have `main` call that method.

Update `Hello.scala`:

```scala
object Hello {
  def main(args: Array[String]): Unit = {
    sayHello()
  }

  def sayHello(): Unit = {
    println("Hello, Scala!")
  }
}
```

Run it the same way:

```bash
scala Hello.scala
```

You should see the same output as before.

**What to notice:**
- Methods can call each other freely within the same `object`.
- Method definition order doesn't matter — `main` can call `sayHello` even though `sayHello` is defined below it.
- The parentheses on `sayHello()` are conventional for methods that have side effects (printing, mutating, etc.). For pure value-returning methods, parens are often omitted.

---

## Exercise 3: A Second Object

Add a second `object` to the same file that calls the method on `Hello`. Update `Hello.scala`:

```scala
object Hello {
  def main(args: Array[String]): Unit = {
    sayHello()
    Greeter.greetFromOther()
  }

  def sayHello(): Unit = {
    println("Hello, Scala!")
  }
}

object Greeter {
  def greetFromOther(): Unit = {
    Hello.sayHello()
    println("(this came from Greeter)")
  }
}
```

Try running it the same way as before:

```bash
scala Hello.scala
```

You'll get an error that looks something like:

```
Hello.scala:N: error: not found: value Hello
    Hello.sayHello()
    ^
```

**What's going on:**

When you run `scala Hello.scala` directly, Scala uses a script-style execution mode. That mode is fine for single-object programs, but it doesn't reliably resolve references between multiple objects in the same file.

To handle anything more than a single-object program, you need to use the actual compiler.

---

## Exercise 4: Introducing the Compiler

The Scala toolchain has two commands:

- `scalac` — the **compiler**. Turns `.scala` source files into `.class` bytecode files (which run on the JVM).
- `scala` — the **runner**. Executes a compiled class.

Compile your file:

```bash
scalac Hello.scala
```

If it succeeds, you'll see no output. Look in the folder — you'll now have `Hello.class`, `Greeter.class`, and a few others with a `$` in the name (`Hello$.class`, `Greeter$.class`). That's the compiled JVM bytecode, with two files per object.

The `$` files are Scala's internal singleton instances. Scala has no `static` keyword, but the JVM requires `main` to be static — so the compiler splits each `object` into a static "forwarder" class (`Hello.class`) and the actual singleton implementation (`Hello$.class`). You never reference `$` files directly; they just need to be there alongside their counterparts.

Now run it. **Important:** you pass the **object name** (the entry point), not the filename:

```bash
scala Hello
```

You should see:
```
Hello, Scala!
Hello, Scala!
(this came from Greeter)
```

**What to notice:**
- `scalac Hello.scala` compiles every object defined in the file.
- `scala Hello` runs the `main` method of the `Hello` object.
- Multiple objects in one file work fine when properly compiled — the script-mode limitation is the issue, not the language.

---

## When to Use Which

| Situation | Command |
|---|---|
| Single-object scratch file | `scala Hello.scala` |
| Multiple objects, multiple files, anything real | `scalac` then `scala ObjectName` |

For the rest of these labs, **always compile first**. The two-step `scalac` + `scala` workflow is the safer default.

**One catch:** every time you change the source, you have to recompile before running. If you forget and just run `scala Hello`, you'll keep executing the old `.class` file and wonder why your changes aren't showing up. This trips up everyone at least once.

---

## Multiple Files

You can also split objects across separate files. Put `Hello` in `Hello.scala` and `Greeter` in `Greeter.scala`, then compile both at once:

```bash
scalac Hello.scala Greeter.scala
scala Hello
```

Or compile everything in the current folder:

```bash
scalac *.scala
scala Hello
```

This works fine for small projects but gets tedious as files multiply. Lab 4 introduces SBT, which manages compilation across many files automatically.

---

## What You've Learned

- Single-object programs can run directly with `scala file.scala`.
- Anything more complex needs the two-step compile-then-run cycle.
- `scalac` produces `.class` bytecode, one per object.
- `scala ObjectName` runs the `main` method of a compiled object — no `.scala` or `.class` extension.
- Multiple objects in one file work fine, you just have to compile the file first.

You now have the workflow you'll use for Labs 1-3. Lab 4 graduates you to SBT, which handles all of this automatically.