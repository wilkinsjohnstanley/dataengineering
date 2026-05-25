# Lab 1: Flow Control + Functions

In this lab you'll get hands-on practice with the basic building blocks of Scala: defining functions, using `if`/`else` and `match`, and writing loops.

The first five exercises are fully guided — the code is provided. Your job is to type it out, run it, and observe the output. The final challenge is yours to solve.

## Setup

Create a file called `Lab1.scala` in a folder of your choice. All exercises in this lab will go inside this single file.

Start with this skeleton:

```scala
object Lab1 {
  def main(args: Array[String]): Unit = {
    // We'll add code here as we go
  }
}
```

To run the file at any point:

```bash
scalac Lab1.scala
scala Lab1
```

---

## Exercise 1: Defining and Calling a Function

Add a function above `main` that greets someone by name. Then call it from `main`.

```scala
object Lab1 {
  def greet(name: String): String = {
    s"Hello, $name!"
  }

  def main(args: Array[String]): Unit = {
    val message = greet("Alice")
    println(message)
  }
}
```

**What to notice:**
- `def greet(name: String): String` — the parameter has a type, and so does the return.
- The body is a single expression (`s"Hello, $name!"`). The last expression is the return value — no `return` keyword needed.
- `s"..."` is string interpolation. The `s` prefix lets you use `$name` to drop in a variable.
- `val message = greet("Alice")` — `val` makes an immutable binding.

Run it. You should see:
```
Hello, Alice!
```

---

## Exercise 2: Using `if` / `else`

In Scala, `if`/`else` is an **expression** — it returns a value. Add a function that classifies a number, then use it in `main`.

```scala
def classify(n: Int): String = {
  if (n < 0) "negative"
  else if (n == 0) "zero"
  else "positive"
}
```

In `main`, add:

```scala
println(classify(-5))
println(classify(0))
println(classify(42))
```

**What to notice:**
- No `return` — the result of the `if`/`else` chain *is* the function's return value.
- Whichever branch matches becomes the value the function produces.
- This is roughly Scala's version of Python's ternary `x if cond else y`, but it scales to any number of branches.

Run it. You should see:
```
negative
zero
positive
```

---

## Exercise 3: Using `match`

`match` is Scala's pattern-matching expression — like a more powerful `switch`. Rewrite `classify` using `match`:

```scala
def classifyMatch(n: Int): String = {
  n match {
    case x if x < 0  => "negative"
    case 0           => "zero"
    case _           => "positive"
  }
}
```

In `main`, add:

```scala
println(classifyMatch(-5))
println(classifyMatch(0))
println(classifyMatch(42))
```

**What to notice:**
- `n match { ... }` — applies pattern matching to `n`.
- `case x if x < 0` — a guard, like `case x where x < 0`. Matches any value bound to `x` if the condition is true.
- `case 0` — matches the literal value `0`.
- `case _` — wildcard, matches anything else. Always put this last.
- Like `if`/`else`, `match` is an expression that returns a value.

Run it. Output should match Exercise 2.

---

## Exercise 4: `for` Loop

Loop over a range of numbers and print each one with its classification.

```scala
for (i <- 1 to 5) {
  println(s"$i is ${classify(i)}")
}
```

Add this inside `main`. Run and observe.

**What to notice:**
- `1 to 5` creates a range that includes both endpoints (1, 2, 3, 4, 5).
- `1 until 5` would exclude the upper end (1, 2, 3, 4).
- `i <- 1 to 5` reads as "for each `i` drawn from this range."
- `${classify(i)}` — string interpolation for an expression (use curly braces for anything more than a simple variable name).

Run it. You should see:
```
1 is positive
2 is positive
3 is positive
4 is positive
5 is positive
```

Now try with a list:

```scala
val numbers = List(-3, 0, 7, -1, 12)
for (n <- numbers) {
  println(s"$n is ${classify(n)}")
}
```

**What to notice:** the same `for (x <- collection)` syntax works for any collection, not just ranges.

---

## Exercise 5: `while` Loop

`while` exists in Scala but is rarely used idiomatically — most "looping" is done with `for` or collection methods. Still, you should know what it looks like.

```scala
var i = 1
while (i <= 5) {
  println(s"i is now $i")
  i = i + 1
}
```

Add this inside `main`. Run and observe.

**What to notice:**
- `var` instead of `val` — we need a mutable variable to update the counter. This is one of the few cases where `var` is appropriate.
- `i = i + 1` — reassignment. Would not compile with `val`.
- Same shape as a Python or Java `while` loop.

You should see:
```
i is now 1
i is now 2
i is now 3
i is now 4
i is now 5
```

---

## Final Challenge: FizzBuzz

Now you're on your own. Write a function `fizzbuzz(n: Int): String` that returns:
- `"FizzBuzz"` if `n` is divisible by both 3 and 5
- `"Fizz"` if divisible by 3 only
- `"Buzz"` if divisible by 5 only
- the number itself as a string otherwise

Then loop from 1 to 20 and print each result.

**Hints:**
- Use the modulo operator `%` to test divisibility (e.g. `n % 3 == 0`).
- Convert a number to a string with `n.toString`.
- You can solve this with `if`/`else` or with `match` — try both if you have time.
- Use a `for` loop over `1 to 20`.

**Expected output:**
```
1
2
Fizz
4
Buzz
Fizz
7
8
Fizz
Buzz
11
Fizz
13
14
FizzBuzz
16
17
Fizz
19
Buzz
```