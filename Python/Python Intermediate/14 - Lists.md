# Lists

A **list** is Python's most versatile collection type — an ordered, mutable sequence that can hold items of any type. Lists are your go-to when you need an ordered collection you can modify.

---

## Creating Lists

```python
numbers = [1, 2, 3, 4, 5]
names = ["Alice", "Bob", "Charlie"]
mixed = [1, "hello", 3.14, True, None]
empty = []
```

You can also create lists from other iterables:

```python
list("hello")               # ['h', 'e', 'l', 'l', 'o']
list(range(5))              # [0, 1, 2, 3, 4]
```

---

## Indexing and Slicing

Lists are **zero-indexed**. Negative indices count from the end:

```python
items = ["a", "b", "c", "d", "e"]
items[0]            # 'a'
items[-1]           # 'e'
items[-2]           # 'd'
```

**Slicing** extracts a portion of the list. The syntax is `list[start:stop:step]` where `stop` is exclusive:

```python
items[1:3]          # ['b', 'c']
items[:3]           # ['a', 'b', 'c'] (from beginning)
items[2:]           # ['c', 'd', 'e'] (to end)
items[::2]          # ['a', 'c', 'e'] (every other item)
items[::-1]         # ['e', 'd', 'c', 'b', 'a'] (reversed)
```

Slicing returns a new list — the original is unchanged.

---

## Modifying Lists

Since lists are mutable, you can change them in place:

```python
items = [1, 2, 3, 4, 5]

# Change an element
items[0] = 10               # [10, 2, 3, 4, 5]

# Append to the end
items.append(6)              # [10, 2, 3, 4, 5, 6]

# Insert at a specific position
items.insert(1, 99)          # [10, 99, 2, 3, 4, 5, 6]

# Extend with another iterable
items.extend([7, 8])         # [10, 99, 2, 3, 4, 5, 6, 7, 8]

# Remove by value (first occurrence)
items.remove(99)             # [10, 2, 3, 4, 5, 6, 7, 8]

# Remove by index (returns the removed item)
items.pop()                  # removes 8, returns 8
items.pop(0)                 # removes 10, returns 10

# Clear all items
items.clear()                # []
```

---

## Common List Operations

```python
numbers = [3, 1, 4, 1, 5, 9, 2, 6]

len(numbers)                # 8
min(numbers)                # 1
max(numbers)                # 9
sum(numbers)                # 31

numbers.count(1)            # 2 (how many times 1 appears)
numbers.index(5)            # 4 (index of first occurrence of 5)

3 in numbers                # True
10 in numbers               # False
```

---

## Sorting

```python
numbers = [3, 1, 4, 1, 5, 9]

# Sort in place (modifies the list)
numbers.sort()               # [1, 1, 3, 4, 5, 9]
numbers.sort(reverse=True)   # [9, 5, 4, 3, 1, 1]

# Return a new sorted list (original unchanged)
original = [3, 1, 4, 1, 5]
new_list = sorted(original)  # [1, 1, 3, 4, 5]
# original is still [3, 1, 4, 1, 5]
```

Sort with a key function for custom ordering:

```python
words = ["banana", "apple", "cherry"]
words.sort(key=len)          # ['apple', 'banana', 'cherry']

data = [("Alice", 30), ("Bob", 25), ("Charlie", 35)]
data.sort(key=lambda x: x[1])
# [('Bob', 25), ('Alice', 30), ('Charlie', 35)]
```

---

## List Comprehensions

A concise way to create lists by transforming or filtering existing iterables:

```python
# Basic transformation
squares = [x ** 2 for x in range(10)]
# [0, 1, 4, 9, 16, 25, 36, 49, 64, 81]

# With a condition
evens = [x for x in range(20) if x % 2 == 0]
# [0, 2, 4, 6, 8, 10, 12, 14, 16, 18]

# Transform + filter
upper_long = [name.upper() for name in names if len(name) > 3]
```

Nested comprehension (flattening a list of lists):

```python
matrix = [[1, 2], [3, 4], [5, 6]]
flat = [item for row in matrix for item in row]
# [1, 2, 3, 4, 5, 6]
```

---

## Copying Lists

Assignment doesn't copy a list — it creates another reference to the same object:

```python
a = [1, 2, 3]
b = a               # b points to the same list
b.append(4)
print(a)            # [1, 2, 3, 4] — a is affected too
```

To create an independent copy:

```python
b = a.copy()         # shallow copy
b = a[:]             # also a shallow copy
b = list(a)          # also a shallow copy
```

For nested lists, use `copy.deepcopy()` to copy the inner lists as well:

```python
import copy
nested = [[1, 2], [3, 4]]
deep = copy.deepcopy(nested)
deep[0].append(99)
print(nested)        # [[1, 2], [3, 4]] — original unchanged
```

---

## Lists as Stacks and Queues

Lists work naturally as **stacks** (last in, first out):

```python
stack = []
stack.append("a")    # push
stack.append("b")
stack.pop()          # 'b' — pop from the end
```

Using lists as **queues** (first in, first out) is possible but inefficient — `pop(0)` is O(n) because every element shifts. Use `collections.deque` for queues instead:

```python
from collections import deque
queue = deque(["a", "b", "c"])
queue.append("d")       # add to right
queue.popleft()          # 'a' — remove from left, O(1)
```
