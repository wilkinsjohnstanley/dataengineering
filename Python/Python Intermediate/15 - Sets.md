# Sets

A **set** is an unordered collection of unique elements. Sets are optimized for membership testing, deduplication, and mathematical set operations like union and intersection.

---

## Creating Sets

```python
colors = {"red", "green", "blue"}
numbers = {1, 2, 3, 4, 5}
empty_set = set()               # not {} — that creates an empty dict
```

Create a set from another iterable (duplicates are automatically removed):

```python
set([1, 2, 2, 3, 3, 3])        # {1, 2, 3}
set("mississippi")              # {'m', 'i', 's', 'p'}
```

---

## Key Characteristics

- **Unordered.** Sets don't maintain insertion order. You can't access elements by index.
- **Unique elements only.** Adding a duplicate has no effect.
- **Elements must be hashable.** You can store numbers, strings, and tuples in a set — but not lists, dicts, or other sets (because they're mutable and therefore not hashable).

```python
{1, [2, 3]}          # TypeError — lists aren't hashable
{1, (2, 3)}          # valid — tuples are hashable
```

---

## Adding and Removing Elements

```python
s = {1, 2, 3}

s.add(4)              # {1, 2, 3, 4}
s.add(2)              # {1, 2, 3, 4} — no effect, 2 already exists

s.remove(3)           # {1, 2, 4} — raises KeyError if not found
s.discard(10)         # no error if the element doesn't exist

s.pop()               # removes and returns an arbitrary element
s.clear()             # empty set
```

Use `discard()` over `remove()` when you're not sure if the element exists and don't want an error.

---

## Set Operations

Sets support the standard mathematical set operations:

```python
a = {1, 2, 3, 4, 5}
b = {4, 5, 6, 7, 8}
```

| Operation | Method | Operator | Result |
|---|---|---|---|
| Union | `a.union(b)` | `a \| b` | `{1, 2, 3, 4, 5, 6, 7, 8}` |
| Intersection | `a.intersection(b)` | `a & b` | `{4, 5}` |
| Difference | `a.difference(b)` | `a - b` | `{1, 2, 3}` |
| Symmetric difference | `a.symmetric_difference(b)` | `a ^ b` | `{1, 2, 3, 6, 7, 8}` |

- **Union** — All elements from both sets.
- **Intersection** — Only elements present in both.
- **Difference** — Elements in `a` that aren't in `b`.
- **Symmetric difference** — Elements in either set but not both.

---

## Subset and Superset

```python
a = {1, 2, 3}
b = {1, 2, 3, 4, 5}

a.issubset(b)         # True (or: a <= b)
b.issuperset(a)       # True (or: b >= a)
a.isdisjoint({6, 7})  # True — no elements in common
```

---

## Practical Uses

**Deduplication:**
```python
names = ["Alice", "Bob", "Alice", "Charlie", "Bob"]
unique_names = list(set(names))     # ['Alice', 'Bob', 'Charlie']
```

Note: converting to a set and back to a list doesn't preserve order. If order matters, use `dict.fromkeys()`:

```python
unique_ordered = list(dict.fromkeys(names))
# ['Alice', 'Bob', 'Charlie'] — order preserved
```

**Fast membership testing:**
```python
# Checking membership in a set is O(1), vs O(n) for a list
valid_codes = {"US", "CA", "UK", "DE", "FR"}
if country_code in valid_codes:
    process(country_code)
```

**Finding commonalities or differences between datasets:**
```python
users_last_month = {"alice", "bob", "charlie", "diana"}
users_this_month = {"bob", "charlie", "eve", "frank"}

new_users = users_this_month - users_last_month     # {'eve', 'frank'}
churned = users_last_month - users_this_month       # {'alice', 'diana'}
retained = users_last_month & users_this_month      # {'bob', 'charlie'}
```

---

## Frozen Sets

A **frozenset** is an immutable version of a set. It supports all the same operations except modification (no `add`, `remove`, etc.):

```python
fs = frozenset([1, 2, 3])
fs.add(4)                   # AttributeError

# Frozensets can be used as dict keys or set elements (since they're hashable)
groups = {frozenset({1, 2}): "group_a", frozenset({3, 4}): "group_b"}
```

---

## Set Comprehensions

```python
text = "hello world"
unique_chars = {char for char in text if char != " "}
# {'h', 'e', 'l', 'o', 'w', 'r', 'd'}
```
