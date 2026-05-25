# Simple and Compound Statements

Python code is made up of **statements** — instructions that the interpreter executes. Statements fall into two categories: **simple statements** that fit on a single line, and **compound statements** that contain groups of other statements.

---

## Simple Statements

A **simple statement** is a single logical line of code. These are the building blocks of Python programs.

**Assignment:**
```python
x = 10
name = "Alice"
a, b = 1, 2            # multiple assignment
```

**Expression statements** — Any expression can be used as a statement. The value is computed and discarded (unless it produces a side effect like printing):
```python
print("hello")          # function call — side effect is output
x + 1                   # valid but pointless — result is discarded
```

**`return`** — Exits a function and optionally sends a value back:
```python
def add(a, b):
    return a + b
```

**`import`** — Brings a module or specific names into scope:
```python
import os
from pathlib import Path
```

**`pass`** — Does nothing. Used as a placeholder where a statement is syntactically required:
```python
def not_yet_implemented():
    pass
```

**`break` and `continue`** — Control loop execution:
```python
for i in range(10):
    if i == 5:
        break           # exit the loop entirely
    if i % 2 == 0:
        continue        # skip to the next iteration
    print(i)            # prints 1, 3
```

**`raise`** — Triggers an exception:
```python
raise ValueError("invalid input")
```

**`del`** — Removes a name from the namespace or an item from a collection:
```python
x = 10
del x                   # x is no longer defined

items = [1, 2, 3]
del items[0]            # items is now [2, 3]
```

**`assert`** — Tests a condition and raises `AssertionError` if it's false. Used for debugging and sanity checks:
```python
assert len(data) > 0, "data must not be empty"
```

---

## Compound Statements

A **compound statement** contains a header line ending with a colon (`:`) and a body of indented statements. The body can contain both simple and other compound statements.

### `if` / `elif` / `else`

Conditional execution:

```python
score = 85

if score >= 90:
    grade = "A"
elif score >= 80:
    grade = "B"
elif score >= 70:
    grade = "C"
else:
    grade = "F"
```

Python has no `switch` or `case` statement in versions before 3.10. From Python 3.10+, there's **structural pattern matching** using `match`/`case`.

### `for` loops

Iterate over any iterable (list, string, range, dict, file, etc.):

```python
for name in ["Alice", "Bob", "Charlie"]:
    print(name)

for i in range(5):       # 0, 1, 2, 3, 4
    print(i)

for key, value in {"a": 1, "b": 2}.items():
    print(f"{key}: {value}")
```

The optional `else` clause on a `for` loop runs if the loop completes without hitting a `break`:

```python
for item in items:
    if item == target:
        print("found")
        break
else:
    print("not found")   # only runs if break was never hit
```

### `while` loops

Repeat while a condition is true:

```python
count = 0
while count < 5:
    print(count)
    count += 1
```

`while` also supports an `else` clause with the same break-related behavior as `for`.

### `try` / `except` / `finally`

Exception handling (covered in detail in the Exceptions notes):

```python
try:
    result = 10 / 0
except ZeroDivisionError:
    print("can't divide by zero")
finally:
    print("this always runs")
```

### `with` statement

Context management — ensures setup and cleanup happen reliably:

```python
with open("data.txt") as f:
    content = f.read()
# File is automatically closed here, even if an error occurred
```

### Function and class definitions

`def` and `class` are compound statements — the body is indented under the header:

```python
def greet(name):
    return f"Hello, {name}"

class User:
    def __init__(self, name):
        self.name = name
```

---

## Indentation

Python uses **indentation** to define blocks, not braces or keywords. The standard is **4 spaces** per level. Tabs work but mixing tabs and spaces causes errors.

```python
if True:
    print("indented 4 spaces")      # this is inside the if
    if True:
        print("indented 8 spaces")  # nested block
print("back to top level")          # this is outside the if
```

This is not optional or cosmetic — indentation *is* Python's syntax for grouping statements. Getting it wrong produces `IndentationError`.

---

## Multiple Statements on One Line

You can put multiple simple statements on one line with semicolons, but it's generally discouraged for readability:

```python
x = 1; y = 2; z = 3    # legal but not recommended
```

The exception is very short, related assignments that read better together.
