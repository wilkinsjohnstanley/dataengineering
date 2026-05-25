# Variable Scope and Lifetime

**Scope** determines where a variable is accessible in your code. **Lifetime** determines how long a variable exists in memory. Understanding both is essential for writing functions that behave predictably.

---

## The LEGB Rule

Python resolves variable names by searching four scopes in order, known as **LEGB**:

1. **Local** — Variables defined inside the current function.
2. **Enclosing** — Variables in the local scope of any enclosing function (for nested functions).
3. **Global** — Variables defined at the top level of the module.
4. **Built-in** — Python's built-in names (`print`, `len`, `True`, etc.).

Python stops at the first scope where it finds the name. If the name isn't found anywhere, you get a `NameError`.

```python
x = "global"                    # Global scope

def outer():
    x = "enclosing"             # Enclosing scope

    def inner():
        x = "local"             # Local scope
        print(x)                # "local"

    inner()
    print(x)                    # "enclosing"

outer()
print(x)                        # "global"
```

Each `x` is a different variable in a different scope. They don't affect each other.

---

## Local Scope

Variables created inside a function exist only within that function:

```python
def calculate():
    result = 42                 # local to calculate()
    return result

calculate()
print(result)                   # NameError: name 'result' is not defined
```

Parameters are also local variables:

```python
def greet(name):                # name is local
    message = f"Hello, {name}"  # message is local
    return message
```

---

## Global Scope

Variables defined at the module level (outside any function) are in the global scope. They're accessible from anywhere in the module:

```python
MAX_RETRIES = 3                 # global

def connect():
    print(f"Trying {MAX_RETRIES} times")   # reading global — works fine
```

**Reading** a global variable from inside a function works without any special syntax. **Modifying** it requires the `global` keyword:

```python
counter = 0

def increment():
    global counter              # declare intent to modify the global
    counter += 1

increment()
print(counter)                  # 1
```

Without `global`, the assignment `counter += 1` would create a new local variable named `counter` and raise an `UnboundLocalError` (because Python sees the assignment, treats `counter` as local, but then tries to read it before it's assigned).

**Using `global` is generally discouraged.** It makes code harder to reason about because any function could change the variable. Prefer passing values as arguments and returning results.

---

## The `nonlocal` Keyword

For nested functions, `nonlocal` lets an inner function modify a variable from its enclosing function's scope:

```python
def make_counter():
    count = 0

    def increment():
        nonlocal count          # refers to the enclosing count
        count += 1
        return count

    return increment

counter = make_counter()
print(counter())                # 1
print(counter())                # 2
print(counter())                # 3
```

Without `nonlocal`, the assignment to `count` would create a new local variable in `increment`, shadowing the one in `make_counter`.

---

## Variable Lifetime

A variable's **lifetime** is how long the object it refers to stays in memory:

- **Local variables** are created when the function is called and destroyed when it returns. Each call creates a fresh set of locals.
- **Global variables** live for the entire duration of the program (or until explicitly deleted).
- **Built-in names** live for the entire Python session.

```python
def example():
    temp = [1, 2, 3]           # created on each call
    return sum(temp)
    # temp is destroyed here (eligible for garbage collection)
```

---

## Closures

When a nested function references a variable from its enclosing scope, and the outer function has returned, the inner function retains access to that variable. This is called a **closure**:

```python
def multiplier(factor):
    def multiply(x):
        return x * factor       # factor is "closed over"
    return multiply

double = multiplier(2)
triple = multiplier(3)

double(5)                       # 10
triple(5)                       # 15
```

The `factor` variable's lifetime is extended because the inner function still references it. Python keeps it alive as long as the closure exists.

---

## Common Pitfalls

### UnboundLocalError

If Python sees an assignment to a name anywhere in a function, it treats that name as local to the entire function — even before the assignment:

```python
x = 10

def broken():
    print(x)        # UnboundLocalError — Python knows x is local (because of the next line)
    x = 20          # this assignment makes x local to the whole function

broken()
```

Fix: either don't shadow the global, use `global`, or restructure your code.

### Mutable default arguments

Covered in the Functions notes, but it's a scope/lifetime issue at heart. Default argument values are created once (at function definition time) and shared across calls.

### Late binding in closures

Closures capture variables by reference, not by value. This can surprise you in loops:

```python
functions = []
for i in range(3):
    functions.append(lambda: i)

functions[0]()      # 2 (not 0!)
functions[1]()      # 2
functions[2]()      # 2
```

All three lambdas reference the same `i`, which is `2` after the loop ends. The fix is to capture the current value as a default argument:

```python
functions = []
for i in range(3):
    functions.append(lambda i=i: i)     # i=i captures current value

functions[0]()      # 0
functions[1]()      # 1
functions[2]()      # 2
```
