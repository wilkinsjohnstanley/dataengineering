# Functions

A **function** is a reusable block of code that performs a specific task. You define it once and call it whenever you need that behavior. Functions are how you organize code, avoid repetition, and build abstractions.

---

## Defining and Calling Functions

Use the `def` keyword, followed by the function name, parameters in parentheses, and a colon. The body is indented:

```python
def greet(name):
    return f"Hello, {name}!"

message = greet("Alice")
print(message)              # Hello, Alice!
```

A function that doesn't explicitly `return` anything returns `None`:

```python
def log(message):
    print(f"[LOG] {message}")

result = log("starting")   # prints [LOG] starting
print(result)               # None
```

---

## Parameters and Arguments

**Parameters** are the names listed in the function definition. **Arguments** are the values you pass when calling the function.

### Positional Arguments

Matched by position — first argument goes to the first parameter, and so on:

```python
def power(base, exponent):
    return base ** exponent

power(2, 10)        # base=2, exponent=10 → 1024
```

### Keyword Arguments

Specified by name, so order doesn't matter:

```python
power(exponent=10, base=2)  # same result: 1024
```

You can mix positional and keyword arguments, but positional must come first:

```python
power(2, exponent=10)   # valid
power(base=2, 10)       # SyntaxError
```

### Default Values

Parameters can have default values. If the caller omits the argument, the default is used:

```python
def connect(host, port=5432, timeout=30):
    print(f"Connecting to {host}:{port} (timeout={timeout}s)")

connect("localhost")                    # port=5432, timeout=30
connect("localhost", 3306)              # port=3306, timeout=30
connect("localhost", timeout=10)        # port=5432, timeout=10
```

Parameters with defaults must come after parameters without defaults in the definition.

**Gotcha — mutable default arguments:** Default values are evaluated once, when the function is defined, not each time it's called. Mutable defaults (like lists or dicts) are shared across calls:

```python
def append_to(item, target=[]):    # dangerous
    target.append(item)
    return target

append_to(1)    # [1]
append_to(2)    # [1, 2] — not [2]!
```

The fix is to use `None` as the default and create a new object inside the function:

```python
def append_to(item, target=None):
    if target is None:
        target = []
    target.append(item)
    return target
```

---

## `*args` and `**kwargs`

**`*args`** collects extra positional arguments into a tuple:

```python
def total(*numbers):
    return sum(numbers)

total(1, 2, 3, 4)      # 10
```

**`**kwargs`** collects extra keyword arguments into a dictionary:

```python
def create_user(**info):
    for key, value in info.items():
        print(f"{key}: {value}")

create_user(name="Alice", role="admin", active=True)
# name: Alice
# role: admin
# active: True
```

You can combine them:

```python
def func(required, *args, **kwargs):
    print(required, args, kwargs)

func("a", "b", "c", x=1, y=2)
# a ('b', 'c') {'x': 1, 'y': 2}
```

---

## Return Values

A function can return any object — including multiple values as a tuple:

```python
def divide(a, b):
    quotient = a // b
    remainder = a % b
    return quotient, remainder

q, r = divide(17, 5)   # q=3, r=2
```

Technically this returns a single tuple `(3, 2)`, but **tuple unpacking** on the left side assigns each element to a separate variable.

---

## Docstrings

A string literal immediately after the `def` line serves as the function's **docstring** — its documentation:

```python
def calculate_tax(amount, rate=0.08):
    """Calculate tax on a given amount.

    Args:
        amount: The base amount.
        rate: Tax rate as a decimal. Defaults to 0.08.

    Returns:
        The tax amount.
    """
    return amount * rate
```

Access it with `help(calculate_tax)` or `calculate_tax.__doc__`.

---

## Functions as First-Class Objects

In Python, functions are objects. You can assign them to variables, pass them as arguments, return them from other functions, and store them in data structures:

```python
def square(x):
    return x * x

operation = square          # assign function to a variable
operation(5)                # 25

functions = [square, abs, len]
functions[0](4)             # 16
```

Passing a function as an argument:

```python
def apply(func, value):
    return func(value)

apply(square, 6)            # 36
apply(str.upper, "hello")   # 'HELLO'
```

---

## Type Hints

Python supports optional **type hints** (also called type annotations). They don't enforce types at runtime — they're documentation that tools like `mypy` can check statically:

```python
def greet(name: str) -> str:
    return f"Hello, {name}!"

def add(a: int, b: int) -> int:
    return a + b
```

Type hints make function signatures self-documenting and help IDEs provide better autocomplete and error detection.
