# Dictionaries

A **dictionary** (`dict`) is a collection of key-value pairs. It's Python's mapping type — you use a key to look up its associated value. Dictionaries are everywhere in Python: configuration, JSON data, counting, grouping, caching, and more.

---

## Creating Dictionaries

```python
user = {"name": "Alice", "age": 30, "active": True}
empty = {}
```

Other ways to create dicts:

```python
# From keyword arguments
user = dict(name="Alice", age=30, active=True)

# From a list of key-value pairs
pairs = [("name", "Alice"), ("age", 30)]
user = dict(pairs)

# Dict comprehension
squares = {x: x ** 2 for x in range(6)}
# {0: 0, 1: 1, 2: 4, 3: 9, 4: 16, 5: 25}
```

---

## Accessing Values

```python
user = {"name": "Alice", "age": 30, "role": "engineer"}

user["name"]            # 'Alice'
user["missing"]         # KeyError

# .get() returns None (or a default) instead of raising an error
user.get("name")        # 'Alice'
user.get("missing")     # None
user.get("missing", "N/A")  # 'N/A'
```

Use `get()` when a key might not exist and you don't want an exception.

---

## Adding, Updating, and Removing

```python
user = {"name": "Alice", "age": 30}

# Add or update a key
user["role"] = "engineer"       # adds new key
user["age"] = 31                # updates existing key

# Update multiple keys at once
user.update({"age": 32, "dept": "Data"})

# Remove a key
del user["dept"]                # KeyError if key doesn't exist

value = user.pop("role")       # removes and returns the value
# 'engineer'

value = user.pop("missing", "default")  # returns default if key not found

# Remove and return the last inserted key-value pair
user.popitem()

# Remove all keys
user.clear()
```

---

## Iterating Over Dictionaries

```python
config = {"host": "localhost", "port": 5432, "db": "mydb"}

# Iterate over keys (default)
for key in config:
    print(key)

# Iterate over values
for value in config.values():
    print(value)

# Iterate over key-value pairs
for key, value in config.items():
    print(f"{key}: {value}")
```

---

## Checking for Keys

```python
"host" in config        # True
"password" in config    # False
```

The `in` operator checks keys, not values.

---

## Dictionary Methods

| Method | Description |
|---|---|
| `d.get(key, default)` | Returns value or default (no error) |
| `d.keys()` | View of all keys |
| `d.values()` | View of all values |
| `d.items()` | View of all (key, value) pairs |
| `d.update(other)` | Merge another dict into this one |
| `d.pop(key, default)` | Remove key and return value |
| `d.setdefault(key, default)` | Return value if key exists, otherwise set and return default |
| `d.copy()` | Shallow copy |

`setdefault` is useful for building up dict values:

```python
groups = {}
for name, dept in [("Alice", "Eng"), ("Bob", "Sales"), ("Carol", "Eng")]:
    groups.setdefault(dept, []).append(name)
# {'Eng': ['Alice', 'Carol'], 'Sales': ['Bob']}
```

---

## Merging Dictionaries

```python
defaults = {"color": "blue", "size": "medium"}
overrides = {"size": "large", "weight": "heavy"}

# Python 3.9+: merge operator
merged = defaults | overrides
# {'color': 'blue', 'size': 'large', 'weight': 'heavy'}

# Python 3.9+: in-place merge
defaults |= overrides

# Works in all versions
merged = {**defaults, **overrides}
```

Later values override earlier ones when keys conflict.

---

## Keys Must Be Hashable

Dictionary keys must be **hashable** — meaning they must be immutable and have a consistent hash value. Strings, numbers, and tuples work. Lists and dicts don't:

```python
{[1, 2]: "value"}          # TypeError — lists aren't hashable
{(1, 2): "value"}          # valid — tuples are hashable
```

---

## Nested Dictionaries

Dicts can contain other dicts, which is common when working with JSON-like data:

```python
users = {
    "alice": {"age": 30, "role": "engineer"},
    "bob": {"age": 25, "role": "analyst"},
}

users["alice"]["role"]      # 'engineer'
```

For deeply nested access where keys might be missing, chaining `get()` calls avoids errors:

```python
users.get("charlie", {}).get("role", "unknown")
# 'unknown'
```

---

## Dictionary Comprehensions

```python
# Invert a dictionary (swap keys and values)
original = {"a": 1, "b": 2, "c": 3}
inverted = {v: k for k, v in original.items()}
# {1: 'a', 2: 'b', 3: 'c'}

# Filter a dictionary
scores = {"Alice": 85, "Bob": 62, "Charlie": 91}
passing = {name: score for name, score in scores.items() if score >= 70}
# {'Alice': 85, 'Charlie': 91}
```

---

## Performance

Dictionary lookups, insertions, and deletions are **O(1)** on average — constant time regardless of the dictionary's size. This makes dicts extremely efficient for key-based access. In contrast, searching for a value in a list is O(n).

This is why converting a list to a dict (or set) is a common optimization when you need repeated lookups.
