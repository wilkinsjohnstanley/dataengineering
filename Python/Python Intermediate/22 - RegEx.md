# RegEx

**Regular expressions** (regex) are patterns used to match, search, and manipulate text. Python's `re` module provides full regex support. Regex is powerful for validating input, extracting data from strings, and performing complex find-and-replace operations.

---

## Basic Usage

```python
import re

# Search for a pattern in a string
result = re.search(r"world", "hello world")
if result:
    print(result.group())       # 'world'
```

Always use **raw strings** (`r"..."`) for regex patterns. This prevents Python from interpreting backslashes as escape sequences before the regex engine sees them.

---

## Core Functions

| Function | Description |
|---|---|
| `re.search(pattern, string)` | Find the first match anywhere in the string. Returns a match object or `None`. |
| `re.match(pattern, string)` | Match only at the beginning of the string. |
| `re.fullmatch(pattern, string)` | Match the entire string against the pattern. |
| `re.findall(pattern, string)` | Return all non-overlapping matches as a list of strings. |
| `re.finditer(pattern, string)` | Return all matches as an iterator of match objects. |
| `re.sub(pattern, replacement, string)` | Replace all matches with the replacement string. |
| `re.split(pattern, string)` | Split the string at each match. |

```python
import re

text = "Call 555-1234 or 555-5678 for info"

# Find all phone numbers
re.findall(r"\d{3}-\d{4}", text)
# ['555-1234', '555-5678']

# Replace phone numbers
re.sub(r"\d{3}-\d{4}", "XXX-XXXX", text)
# 'Call XXX-XXXX or XXX-XXXX for info'

# Split on non-word characters
re.split(r"\W+", "one, two, three")
# ['one', 'two', 'three']
```

---

## Pattern Syntax

### Character Classes

| Pattern | Matches |
|---|---|
| `.` | Any character except newline |
| `\d` | Any digit (`[0-9]`) |
| `\D` | Any non-digit |
| `\w` | Any word character (`[a-zA-Z0-9_]`) |
| `\W` | Any non-word character |
| `\s` | Any whitespace (space, tab, newline) |
| `\S` | Any non-whitespace |
| `[abc]` | Any one of a, b, or c |
| `[a-z]` | Any lowercase letter |
| `[^abc]` | Any character except a, b, or c |

### Quantifiers

| Pattern | Meaning |
|---|---|
| `*` | 0 or more |
| `+` | 1 or more |
| `?` | 0 or 1 (optional) |
| `{n}` | Exactly n times |
| `{n,}` | n or more times |
| `{n,m}` | Between n and m times |

Quantifiers are **greedy** by default — they match as much as possible. Add `?` to make them **lazy** (match as little as possible):

```python
text = "<b>bold</b> and <i>italic</i>"

re.findall(r"<.*>", text)       # ['<b>bold</b> and <i>italic</i>'] — greedy
re.findall(r"<.*?>", text)      # ['<b>', '</b>', '<i>', '</i>'] — lazy
```

### Anchors

| Pattern | Meaning |
|---|---|
| `^` | Start of string (or line with `re.MULTILINE`) |
| `$` | End of string (or line with `re.MULTILINE`) |
| `\b` | Word boundary |

```python
re.findall(r"\bcat\b", "the cat scattered cats")
# ['cat'] — only matches the standalone word, not inside 'scattered' or 'cats'
```

---

## Groups

Parentheses `()` create **capturing groups** that let you extract specific parts of a match:

```python
pattern = r"(\d{3})-(\d{4})"
match = re.search(pattern, "Call 555-1234")

match.group()       # '555-1234' (entire match)
match.group(1)      # '555' (first group)
match.group(2)      # '1234' (second group)
match.groups()      # ('555', '1234')
```

**Named groups** use `(?P<name>...)` for readability:

```python
pattern = r"(?P<area>\d{3})-(?P<number>\d{4})"
match = re.search(pattern, "Call 555-1234")

match.group("area")     # '555'
match.group("number")   # '1234'
```

When `findall` is used with groups, it returns the group contents instead of the full match:

```python
re.findall(r"(\d{3})-(\d{4})", "Call 555-1234 or 555-5678")
# [('555', '1234'), ('555', '5678')]
```

---

## Alternation and Non-Capturing Groups

Use `|` for "or":

```python
re.findall(r"cat|dog", "I have a cat and a dog")
# ['cat', 'dog']
```

Use `(?:...)` for grouping without capturing (when you need grouping for structure but don't need to extract the group):

```python
re.findall(r"(?:Mr|Mrs|Ms)\. \w+", "Mr. Smith and Mrs. Jones")
# ['Mr. Smith', 'Mrs. Jones']
```

---

## Compiling Patterns

If you use the same pattern repeatedly, compile it for better performance:

```python
pattern = re.compile(r"\d{3}-\d{4}")

pattern.search("Call 555-1234")
pattern.findall("555-1234 and 555-5678")
pattern.sub("XXX-XXXX", "Call 555-1234")
```

The compiled pattern object has the same methods as the `re` module functions.

---

## Flags

Flags modify how patterns behave:

| Flag | Effect |
|---|---|
| `re.IGNORECASE` (or `re.I`) | Case-insensitive matching |
| `re.MULTILINE` (or `re.M`) | `^` and `$` match at line boundaries, not just string boundaries |
| `re.DOTALL` (or `re.S`) | `.` matches newlines too |
| `re.VERBOSE` (or `re.X`) | Allows comments and whitespace in patterns for readability |

```python
re.findall(r"python", "Python PYTHON python", re.IGNORECASE)
# ['Python', 'PYTHON', 'python']
```

`re.VERBOSE` is especially useful for complex patterns:

```python
pattern = re.compile(r"""
    (\d{3})     # area code
    [-.\s]?     # optional separator
    (\d{3})     # first three digits
    [-.\s]?     # optional separator
    (\d{4})     # last four digits
""", re.VERBOSE)
```

---

## Common Patterns

```python
# Email (simplified — real email validation is more complex)
r"[\w.+-]+@[\w-]+\.[\w.]+"

# URL
r"https?://[\w./\-?=&#]+"

# IP address (basic)
r"\d{1,3}\.\d{1,3}\.\d{1,3}\.\d{1,3}"

# Date (YYYY-MM-DD)
r"\d{4}-\d{2}-\d{2}"

# Comma-separated values
r"[^,]+"
```

---

## Practical Examples

**Extract all email addresses from text:**
```python
text = "Contact alice@example.com or bob@company.org for details"
emails = re.findall(r"[\w.+-]+@[\w-]+\.[\w.]+", text)
# ['alice@example.com', 'bob@company.org']
```

**Clean up whitespace:**
```python
text = "too   many    spaces   here"
cleaned = re.sub(r"\s+", " ", text)
# 'too many spaces here'
```

**Validate input format:**
```python
def is_valid_date(s):
    return bool(re.fullmatch(r"\d{4}-\d{2}-\d{2}", s))

is_valid_date("2026-03-24")    # True
is_valid_date("03-24-2026")    # False
```

**Parse structured log lines:**
```python
log = "2026-03-24 14:30:00 ERROR Database connection failed"
match = re.match(r"(\S+ \S+) (\w+) (.+)", log)
timestamp, level, message = match.groups()
```
