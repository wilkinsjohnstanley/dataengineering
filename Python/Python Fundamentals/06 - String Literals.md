# String Literals

Strings are one of the most frequently used types in Python. A **string literal** is a sequence of characters written directly in your source code, enclosed in quotes.

---

## Creating Strings

Python accepts single quotes, double quotes, or triple quotes — they all create `str` objects:

```python
s1 = 'single quotes'
s2 = "double quotes"
s3 = '''triple single quotes'''
s4 = """triple double quotes"""
```

Single and double quotes are interchangeable. The convention is to pick one and be consistent. Triple-quoted strings can span multiple lines:

```python
query = """
SELECT *
FROM users
WHERE active = 1
"""
```

---

## Escape Characters

Use a backslash (`\`) to include special characters in a string:

| Escape Sequence | Meaning |
|---|---|
| `\n` | Newline |
| `\t` | Tab |
| `\\` | Literal backslash |
| `\'` | Literal single quote |
| `\"` | Literal double quote |

```python
print("line one\nline two")
# line one
# line two

print("column1\tcolumn2")
# column1    column2
```

---

## Raw Strings

Prefix a string with `r` to create a **raw string**, where backslashes are treated as literal characters. This is especially useful for regex patterns and Windows file paths:

```python
path = r"C:\Users\data\new_file.csv"
pattern = r"\d{3}-\d{4}"
```

Without the `r`, Python would try to interpret `\U`, `\d`, `\n` etc. as escape sequences.

---

## String Operations

Strings are **sequences**, so they support indexing, slicing, and iteration:

```python
s = "Python"
s[0]            # 'P'
s[-1]           # 'n'
s[0:3]          # 'Pyt'
s[::2]          # 'Pto' (every other character)

for char in s:
    print(char)
```

**Concatenation and repetition:**

```python
"hello" + " " + "world"    # 'hello world'
"ha" * 3                    # 'hahaha'
```

**Common string methods:**

```python
s = "  Hello, World!  "

s.strip()           # 'Hello, World!' — remove leading/trailing whitespace
s.lower()           # '  hello, world!  '
s.upper()           # '  HELLO, WORLD!  '
s.replace("World", "Python")  # '  Hello, Python!  '
s.split(",")        # ['  Hello', ' World!  ']
",".join(["a", "b", "c"])     # 'a,b,c'

"hello".startswith("he")      # True
"hello".endswith("lo")        # True
"hello world".title()         # 'Hello World'
"42".isdigit()                # True
```

Strings are **immutable** — every method returns a new string rather than modifying the original.

---

## f-Strings (Formatted String Literals)

**f-strings**, introduced in Python 3.6, are the preferred way to embed expressions inside strings. Prefix the string with `f` and put expressions in curly braces:

```python
name = "Alice"
age = 30
print(f"Name: {name}, Age: {age}")
# Name: Alice, Age: 30
```

You can put any valid expression inside the braces:

```python
f"2 + 2 = {2 + 2}"                     # '2 + 2 = 4'
f"{'hello'.upper()}"                    # 'HELLO'
f"Pi is approximately {3.14159:.2f}"    # 'Pi is approximately 3.14'
```

**Format specifiers** go after a colon inside the braces:

```python
value = 1234567.89

f"{value:,.2f}"         # '1,234,567.89' — comma separator, 2 decimal places
f"{value:.0f}"          # '1234568' — no decimals (rounds)
f"{42:08d}"             # '00000042' — zero-padded to 8 digits
f"{'left':<10}"         # 'left      ' — left-aligned, 10 chars wide
f"{'right':>10}"        # '     right' — right-aligned
f"{'center':^10}"       # '  center  ' — centered
```

---

## Older Formatting Methods

You'll encounter these in existing code:

**`str.format()`:**

```python
"Name: {}, Age: {}".format("Alice", 30)
"Name: {name}, Age: {age}".format(name="Alice", age=30)
```

**`%` formatting (printf-style):**

```python
"Name: %s, Age: %d" % ("Alice", 30)
```

Both work but f-strings are more readable and generally preferred for new code.

---

## Multiline and String Joining

For building long strings, avoid repeated concatenation with `+` in a loop — it creates a new string object each time, which is inefficient. Use `str.join()` instead:

```python
# Inefficient
result = ""
for word in words:
    result += word + " "

# Better
result = " ".join(words)
```

For long string literals that you want to break across lines in your source code, use implicit concatenation — adjacent string literals are automatically joined:

```python
message = (
    "This is a very long message "
    "that spans multiple lines "
    "in the source code."
)
# 'This is a very long message that spans multiple lines in the source code.'
```

No `+` needed — Python joins them at compile time.
