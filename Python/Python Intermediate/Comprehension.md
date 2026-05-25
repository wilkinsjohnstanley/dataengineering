# Python Comprehensions

Comprehensions are syntactic sugar for building collections in a single expression instead of using a loop.

## General Pattern

```
[expression for item in iterable if condition]
```

The `if condition` part is optional.

## List Comprehension

```python
# Loop version
squares = []
for x in range(5):
    squares.append(x ** 2)

# Comprehension version
squares = [x ** 2 for x in range(5)]
# [0, 1, 4, 9, 16]

# With filter
evens = [x for x in range(10) if x % 2 == 0]
# [0, 2, 4, 6, 8]
```

## Dict Comprehension

```python
{name: len(name) for name in ["Alice", "Bob"]}
# {'Alice': 5, 'Bob': 3}
```

## Set Comprehension

```python
{x % 3 for x in range(10)}
# {0, 1, 2}
```

## Generator Expression

Uses parentheses instead of brackets. Produces values lazily (one at a time, not all in memory).

```python
sum(x ** 2 for x in range(1000))
```

## When to Use

- Comprehensions are great for simple transformations and filters
- If it doesn't fit cleanly on one line, use a regular loop
- Avoid nested comprehensions — they're hard to read and debug
- These are the only four types of comprehension in Python (list, dict, set, generator)