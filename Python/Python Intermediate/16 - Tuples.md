# Tuples

A **tuple** is an ordered, immutable sequence. Once created, you can't add, remove, or change its elements. Tuples are used when you need a fixed collection of items — coordinates, database rows, function return values, or anything that shouldn't change after creation.

---

## Creating Tuples

```python
point = (3, 4)
rgb = (255, 128, 0)
single = (42,)              # trailing comma is required for single-element tuples
empty = ()

# Parentheses are optional in most contexts — it's the comma that makes a tuple
coordinates = 3, 4          # same as (3, 4)
```

The single-element gotcha is worth emphasizing:

```python
not_a_tuple = (42)          # this is just the integer 42 in parentheses
actual_tuple = (42,)        # this is a tuple containing 42
type(not_a_tuple)           # <class 'int'>
type(actual_tuple)          # <class 'tuple'>
```

Create tuples from other iterables:

```python
tuple([1, 2, 3])            # (1, 2, 3)
tuple("hello")              # ('h', 'e', 'l', 'l', 'o')
tuple(range(5))             # (0, 1, 2, 3, 4)
```

---

## Indexing and Slicing

Tuples support the same indexing and slicing as lists:

```python
t = (10, 20, 30, 40, 50)
t[0]            # 10
t[-1]           # 50
t[1:3]          # (20, 30)
t[::-1]         # (50, 40, 30, 20, 10)
```

---

## Immutability

You cannot modify a tuple after creation:

```python
t = (1, 2, 3)
t[0] = 10       # TypeError: 'tuple' object does not support item assignment
t.append(4)     # AttributeError: 'tuple' object has no attribute 'append'
```

However, if a tuple contains a mutable object (like a list), that inner object can still be modified:

```python
t = (1, [2, 3], 4)
t[1].append(99)         # this works
print(t)                # (1, [2, 3, 99], 4)
```

The tuple itself hasn't changed — it still holds a reference to the same list. But the list's contents changed. This is a subtle but important distinction.

---

## Tuple Unpacking

One of the most useful tuple features. You can assign each element to a separate variable in one statement:

```python
point = (3, 4)
x, y = point            # x=3, y=4

# Works with any iterable, not just tuples
first, second, third = [10, 20, 30]
```

**Swapping variables** without a temporary:

```python
a, b = b, a             # Python evaluates the right side first
```

**Extended unpacking** with `*`:

```python
first, *rest = [1, 2, 3, 4, 5]
# first = 1, rest = [2, 3, 4, 5]

first, *middle, last = [1, 2, 3, 4, 5]
# first = 1, middle = [2, 3, 4], last = 5
```

**Ignoring values** with `_`:

```python
_, y, _ = (1, 2, 3)     # only care about the second value
```

---

## Tuple Methods

Tuples have only two methods (since they can't be modified):

```python
t = (1, 2, 3, 2, 1)
t.count(2)              # 2 (how many times 2 appears)
t.index(3)              # 2 (index of first occurrence of 3)
```

---

## When to Use Tuples Over Lists

- **The data shouldn't change.** Coordinates, RGB values, database records — these are naturally fixed.
- **Dictionary keys.** Tuples are hashable (as long as their elements are), so they can be used as dict keys. Lists cannot.
- **Function return values.** Functions that return multiple values do so as tuples.
- **Performance.** Tuples are slightly faster than lists and use less memory, though the difference is negligible for most use cases.

```python
# Tuples as dict keys
location_names = {
    (40.7128, -74.0060): "New York",
    (51.5074, -0.1278): "London",
}

# Multiple return values
def min_max(numbers):
    return min(numbers), max(numbers)

lo, hi = min_max([3, 1, 4, 1, 5, 9])
```

---

## Named Tuples

If you find yourself creating tuples where you need to remember what each position means, consider `namedtuple`:

```python
from collections import namedtuple

Point = namedtuple("Point", ["x", "y"])
p = Point(3, 4)
p.x                     # 3
p.y                     # 4
p[0]                    # 3 (index access still works)
```

Named tuples give you the immutability of tuples with the readability of named attributes. They're a good middle ground between tuples and full classes.
