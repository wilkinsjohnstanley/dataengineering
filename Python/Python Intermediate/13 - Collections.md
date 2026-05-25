# Collections

Python's built-in **collection types** — lists, tuples, sets, and dictionaries — are the core data structures you'll use to organize and manipulate groups of values. Each type has different characteristics that make it suited for different tasks.

---

## Overview

| Type | Ordered | Mutable | Duplicates | Syntax |
|---|---|---|---|---|
| `list` | Yes | Yes | Yes | `[1, 2, 3]` |
| `tuple` | Yes | No | Yes | `(1, 2, 3)` |
| `set` | No | Yes | No | `{1, 2, 3}` |
| `dict` | Yes* | Yes | Keys: No | `{"a": 1, "b": 2}` |

*Dicts preserve insertion order as of Python 3.7.

**Ordered** means items have a defined position and can be accessed by index. **Mutable** means you can add, remove, or change items after creation. **Duplicates** refers to whether the collection allows the same value to appear more than once.

---

## Choosing the Right Collection

- **Need an ordered, changeable sequence?** → `list`
- **Need an ordered, unchangeable sequence?** → `tuple`
- **Need uniqueness, fast membership checks?** → `set`
- **Need to map keys to values?** → `dict`

Each of these is covered in its own set of notes with full details on syntax, methods, and usage patterns.

---

## Common Operations Across Collections

Most collections support these operations:

```python
len(collection)             # number of items
item in collection          # membership test
for item in collection:     # iteration
    print(item)
```

You can convert between collection types:

```python
list({3, 1, 2})             # [1, 2, 3] (order may vary for sets)
set([1, 2, 2, 3])           # {1, 2, 3} (duplicates removed)
tuple([1, 2, 3])            # (1, 2, 3)
list("hello")               # ['h', 'e', 'l', 'l', 'o']
```

---

## Comprehensions

Python offers a concise syntax for creating collections called **comprehensions**:

**List comprehension:**
```python
squares = [x ** 2 for x in range(10)]
# [0, 1, 4, 9, 16, 25, 36, 49, 64, 81]

evens = [x for x in range(20) if x % 2 == 0]
# [0, 2, 4, 6, 8, 10, 12, 14, 16, 18]
```

**Set comprehension:**
```python
unique_lengths = {len(word) for word in ["hello", "world", "hi", "hey"]}
# {2, 3, 5}
```

**Dictionary comprehension:**
```python
word_lengths = {word: len(word) for word in ["hello", "world", "hi"]}
# {'hello': 5, 'world': 5, 'hi': 2}
```

Comprehensions are more readable and faster than building collections with loops. You can add conditions (`if`) and even nest them, though deeply nested comprehensions hurt readability.

---

## The `collections` Module

Python's standard library includes a `collections` module with specialized container types beyond the basics:

- **`namedtuple`** — Tuples with named fields, so you can access elements by name instead of index.
- **`defaultdict`** — A dict that provides a default value for missing keys instead of raising `KeyError`.
- **`Counter`** — A dict subclass for counting occurrences of items.
- **`deque`** — A double-ended queue with efficient append/pop from both ends.
- **`OrderedDict`** — A dict that remembers insertion order (less necessary since Python 3.7 dicts are ordered, but still useful for `move_to_end()` and equality comparison that considers order).

```python
from collections import Counter, defaultdict, namedtuple

# Counter
word_counts = Counter(["apple", "banana", "apple", "cherry", "apple"])
word_counts.most_common(2)      # [('apple', 3), ('banana', 1)]

# defaultdict
grouped = defaultdict(list)
for name, dept in [("Alice", "Eng"), ("Bob", "Eng"), ("Carol", "Sales")]:
    grouped[dept].append(name)
# {'Eng': ['Alice', 'Bob'], 'Sales': ['Carol']}

# namedtuple
Point = namedtuple("Point", ["x", "y"])
p = Point(3, 4)
p.x                             # 3
```

These show up frequently in real-world Python code and are worth knowing.
