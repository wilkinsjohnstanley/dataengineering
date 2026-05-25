# Operators

**Operators** are symbols that perform operations on values and variables. Python provides a comprehensive set covering arithmetic, comparison, logic, assignment, and more.

---

## Arithmetic Operators

| Operator | Operation | Example | Result |
|---|---|---|---|
| `+` | Addition | `7 + 3` | `10` |
| `-` | Subtraction | `7 - 3` | `4` |
| `*` | Multiplication | `7 * 3` | `21` |
| `/` | Division (float) | `7 / 3` | `2.3333...` |
| `//` | Floor division | `7 // 3` | `2` |
| `%` | Modulo (remainder) | `7 % 3` | `1` |
| `**` | Exponentiation | `2 ** 10` | `1024` |

A few things to note:

- `/` always returns a `float`, even when dividing evenly: `6 / 3` gives `2.0`.
- `//` truncates toward negative infinity, not toward zero: `-7 // 2` gives `-4`, not `-3`.
- `%` follows the sign of the divisor: `-7 % 3` gives `2`.

---

## Comparison Operators

These return `True` or `False`.

| Operator | Meaning | Example |
|---|---|---|
| `==` | Equal to | `5 == 5` → `True` |
| `!=` | Not equal to | `5 != 3` → `True` |
| `<` | Less than | `3 < 5` → `True` |
| `>` | Greater than | `5 > 3` → `True` |
| `<=` | Less than or equal | `5 <= 5` → `True` |
| `>=` | Greater than or equal | `6 >= 5` → `True` |

Python supports **chained comparisons**, which is unusual among languages:

```python
1 < x < 10          # True if x is between 1 and 10 (exclusive)
a == b == c          # True if all three are equal
```

This is equivalent to `1 < x and x < 10`, but cleaner to read.

---

## Logical Operators

| Operator | Meaning | Example |
|---|---|---|
| `and` | True if both are true | `True and False` → `False` |
| `or` | True if either is true | `True or False` → `True` |
| `not` | Inverts the boolean | `not True` → `False` |

Python uses **short-circuit evaluation**: `and` stops at the first falsy value, `or` stops at the first truthy value. The operator returns the value that determined the result, not necessarily `True` or `False`:

```python
0 and "hello"       # 0 (stopped at first falsy)
"" or "default"     # "default" (stopped at first truthy)
"a" and "b"         # "b" (both truthy, returns last)
```

This pattern is commonly used for default values:

```python
name = user_input or "Anonymous"
```

---

## Assignment Operators

The basic assignment operator is `=`. Python also supports **augmented assignment** operators that combine an operation with assignment:

```python
x = 10
x += 3              # x = x + 3 → 13
x -= 2              # x = x - 2 → 11
x *= 4              # x = x * 4 → 44
x /= 2              # x = x / 2 → 22.0
x //= 3             # x = x // 3 → 7.0
x %= 5              # x = x % 5 → 2.0
x **= 3             # x = x ** 3 → 8.0
```

Python also supports **walrus operator** (`:=`), introduced in Python 3.8, which assigns and returns a value in a single expression:

```python
# Without walrus
data = input()
if len(data) > 10:
    print(f"Too long: {len(data)}")

# With walrus
if (n := len(input())) > 10:
    print(f"Too long: {n}")
```

---

## Identity Operators

| Operator | Meaning |
|---|---|
| `is` | True if both operands are the same object |
| `is not` | True if they are different objects |

`is` checks **identity** (same object in memory), not equality. The most common use is checking for `None`:

```python
x = None
x is None           # True (correct way)
x == None           # True but discouraged
```

Always use `is` / `is not` when comparing to `None`, `True`, or `False`.

---

## Membership Operators

| Operator | Meaning |
|---|---|
| `in` | True if value is found in the sequence |
| `not in` | True if value is not found |

```python
"a" in "abc"                # True
3 in [1, 2, 3]              # True
"key" in {"key": "value"}   # True (checks keys in dicts)
5 not in (1, 2, 3)          # True
```

---

## Bitwise Operators

These operate on integers at the bit level. They're less common in everyday Python but show up in flags, permissions, and certain algorithms.

| Operator | Operation | Example |
|---|---|---|
| `&` | AND | `5 & 3` → `1` |
| `\|` | OR | `5 \| 3` → `7` |
| `^` | XOR | `5 ^ 3` → `6` |
| `~` | NOT (invert) | `~5` → `-6` |
| `<<` | Left shift | `1 << 3` → `8` |
| `>>` | Right shift | `8 >> 2` → `2` |

---

## Operator Precedence

When multiple operators appear in an expression, Python evaluates them in a defined order. From highest to lowest precedence:

1. `**` (exponentiation)
2. `~`, `+x`, `-x` (unary operators)
3. `*`, `/`, `//`, `%`
4. `+`, `-`
5. `<<`, `>>`
6. `&`
7. `^`
8. `|`
9. Comparisons (`==`, `!=`, `<`, `>`, `<=`, `>=`, `is`, `in`)
10. `not`
11. `and`
12. `or`

When in doubt, use parentheses. They make your intent explicit and cost nothing:

```python
result = (a + b) * c    # clear
result = a + b * c      # relies on precedence — less obvious
```
