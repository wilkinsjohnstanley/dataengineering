# Types and Values

Python is a **dynamically typed** language. You don't declare the type of a variable — the type is determined by the value you assign to it, and it can change at any time.

---

## Dynamic Typing

In a statically typed language like Java, you declare a variable's type upfront and it's fixed:

```java
int count = 10;      // count is an int, always
count = "hello";     // compile error
```

In Python, the variable is just a name that points to an object. The object has a type, not the variable:

```python
count = 10          # count points to an int object
count = "hello"     # now count points to a str object — no error
```

You can check the type of any value with `type()`:

```python
type(42)          # <class 'int'>
type(3.14)        # <class 'float'>
type("hello")     # <class 'str'>
type(True)        # <class 'bool'>
```

---

## Core Built-in Types

### Numeric Types

**`int`** — Integer values with no size limit. Python handles arbitrarily large integers natively.

```python
x = 42
big = 10 ** 100    # a 1 followed by 100 zeros — no overflow
```

**`float`** — Floating-point numbers (decimals). Implemented as 64-bit IEEE 754 doubles.

```python
pi = 3.14159
sci = 2.5e6        # 2,500,000.0 (scientific notation)
```

Floating-point arithmetic has precision limits — this is not a Python quirk, it's how all languages represent decimals in binary:

```python
0.1 + 0.2          # 0.30000000000000004
```

For exact decimal math (financial calculations, etc.), use the `decimal` module.

**`complex`** — Complex numbers with real and imaginary parts. Rarely used outside scientific computing.

```python
z = 3 + 4j
z.real              # 3.0
z.imag              # 4.0
```

### Boolean Type

**`bool`** — Either `True` or `False`. Booleans are a subclass of `int` — `True` is `1`, `False` is `0`.

```python
True + True         # 2
False * 10          # 0
isinstance(True, int)  # True
```

### String Type

**`str`** — A sequence of Unicode characters. Strings are **immutable** — once created, they can't be changed in place.

```python
name = "Python"
name[0]             # 'P'
name[0] = "J"       # TypeError — strings are immutable
```

Strings are covered in more depth in the String Literals notes.

### NoneType

**`None`** is Python's null value. It represents the absence of a value.

```python
result = None
type(result)        # <class 'NoneType'>
```

Functions that don't explicitly return something return `None`:

```python
def greet():
    print("hi")

x = greet()         # prints "hi"
print(x)            # None
```

---

## Type Conversion

Python doesn't implicitly convert between most types (no auto-coercion of strings to numbers, for example). You convert explicitly using the type name as a function:

```python
int("42")           # 42
float("3.14")       # 3.14
str(100)            # "100"
bool(0)             # False
bool("")            # False
bool("anything")    # True
```

**Truthiness:** Every value in Python has a boolean interpretation. These are **falsy** (evaluate to `False`):

- `None`
- `0`, `0.0`, `0j`
- `""` (empty string)
- `[]`, `()`, `{}`, `set()` (empty collections)

Everything else is **truthy**. This matters for `if` statements and boolean logic:

```python
data = []
if not data:
    print("list is empty")   # this prints
```

---

## Everything is an Object

In Python, every value is an **object** — integers, strings, functions, even classes themselves. Every object has:

- An **identity** (its memory address, checked with `is` or `id()`)
- A **type** (checked with `type()`)
- A **value** (the data it holds)

```python
x = 42
id(x)               # some memory address
type(x)             # <class 'int'>
x                   # 42
```

This "everything is an object" design means you can pass integers to functions, store functions in lists, and inspect types at runtime — all naturally.

---

## Mutable vs. Immutable

Objects in Python are either **mutable** (can be changed in place) or **immutable** (cannot be changed after creation).

| Immutable | Mutable |
|---|---|
| `int`, `float`, `bool` | `list` |
| `str` | `dict` |
| `tuple` | `set` |
| `frozenset` | `bytearray` |

When you "change" an immutable object, you're actually creating a new object:

```python
x = 10
x = x + 1          # x now points to a new int object (11)
```

Mutability has implications for function arguments, dictionary keys (must be immutable), and unexpected side effects when multiple variables reference the same mutable object.
