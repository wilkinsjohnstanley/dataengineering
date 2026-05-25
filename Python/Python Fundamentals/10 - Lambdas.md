# Lambdas

A **lambda** is a small, anonymous function defined in a single expression. Where `def` creates a named function with a full body, `lambda` creates a throwaway function inline.

---

## Syntax

```python
lambda parameters: expression
```

The function takes the given parameters and returns the result of the expression. There's no `return` keyword — the expression's value is returned automatically.

```python
square = lambda x: x * x
square(5)           # 25

add = lambda a, b: a + b
add(3, 4)           # 7
```

These are equivalent to:

```python
def square(x):
    return x * x

def add(a, b):
    return a + b
```

---

## Limitations

Lambdas are intentionally restricted:

- **Single expression only.** No statements — no assignments, no `if`/`else` blocks (though ternary expressions are allowed), no loops, no `try`/`except`.
- **No docstrings.**
- **No annotations / type hints.**

If your function needs more than one expression, use `def`.

Ternary expressions work inside lambdas:

```python
classify = lambda x: "positive" if x > 0 else "non-positive"
classify(5)         # 'positive'
classify(-3)        # 'non-positive'
```

---

## Where Lambdas Are Actually Useful

Lambdas shine when you need a short function as an argument to another function and defining a named function would be overkill. The most common cases:

### Sorting with a key function

```python
names = ["Charlie", "Alice", "Bob"]
sorted(names, key=lambda name: name.lower())
# ['Alice', 'Bob', 'Charlie']

# Sort a list of tuples by the second element
pairs = [(1, "b"), (3, "a"), (2, "c")]
sorted(pairs, key=lambda pair: pair[1])
# [(3, 'a'), (1, 'b'), (2, 'c')]
```

### `map()`, `filter()`, and `reduce()`

```python
numbers = [1, 2, 3, 4, 5]

# Double each number
list(map(lambda x: x * 2, numbers))
# [2, 4, 6, 8, 10]

# Keep only even numbers
list(filter(lambda x: x % 2 == 0, numbers))
# [2, 4]

# Sum all numbers
from functools import reduce
reduce(lambda acc, x: acc + x, numbers)
# 15
```

### As callbacks or simple handlers

```python
buttons = {
    "greet": lambda: print("Hello!"),
    "exit": lambda: print("Goodbye!"),
}
buttons["greet"]()      # Hello!
```

---

## Lambdas vs. List Comprehensions

For `map` and `filter` operations, list comprehensions are often cleaner:

```python
# Lambda + map
list(map(lambda x: x * 2, numbers))

# List comprehension (preferred)
[x * 2 for x in numbers]

# Lambda + filter
list(filter(lambda x: x % 2 == 0, numbers))

# List comprehension (preferred)
[x for x in numbers if x % 2 == 0]
```

The list comprehension versions are more readable and more Pythonic. Use lambdas when you need to pass a function as an argument (like `key=` in `sorted()`), not when you're just transforming a list.

---

## Assigning Lambdas to Variables

You *can* assign a lambda to a variable, but PEP 8 (Python's style guide) explicitly discourages it:

```python
# Discouraged
square = lambda x: x * x

# Preferred
def square(x):
    return x * x
```

The reason: if you're giving the function a name anyway, use `def`. It's clearer, supports docstrings, and gives better error messages (a lambda's name in tracebacks shows up as `<lambda>` rather than the variable name).

Lambda's purpose is to be anonymous and inline. If you need a named, reusable function, `def` is always the better choice.
