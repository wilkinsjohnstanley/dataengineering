# Identifiers and Keywords

Every name you create in Python — for a variable, function, class, module, or parameter — is an **identifier**. Python also reserves a set of words called **keywords** that have special meaning and can't be used as identifiers.

---

## Identifiers

An **identifier** is any name you assign to something in your code:

```python
count = 10          # count is an identifier (variable)
def process():      # process is an identifier (function)
class Pipeline:     # Pipeline is an identifier (class)
```

**Rules for valid identifiers:**

- Can contain letters (`a-z`, `A-Z`), digits (`0-9`), and underscores (`_`).
- Must start with a letter or underscore — never a digit.
- Case-sensitive: `name`, `Name`, and `NAME` are three different identifiers.
- Cannot be a Python keyword.

```python
# Valid
my_var = 1
_private = 2
camelCase = 3
item2 = 4

# Invalid
2nd_item = 5    # starts with a digit
my-var = 6      # hyphens aren't allowed
class = 7       # class is a keyword
```

**Naming conventions** (not enforced by Python, but expected by the community):

| Kind | Convention | Example |
|---|---|---|
| Variables and functions | `snake_case` | `row_count`, `get_data()` |
| Constants | `UPPER_SNAKE_CASE` | `MAX_RETRIES`, `API_URL` |
| Classes | `PascalCase` | `DataLoader`, `HttpClient` |
| Private (internal use) | Leading underscore | `_internal_cache` |
| "Dunder" / magic methods | Double underscores | `__init__`, `__str__` |

These conventions come from **PEP 8**, Python's official style guide. Following them makes your code immediately readable to other Python developers.

---

## Keywords

**Keywords** are reserved words that Python uses for its syntax. You cannot use them as identifiers.

Python 3.12 has 35 keywords:

```
False      await      else       import     pass
None       break      except     in         raise
True       class      finally    is         return
and        continue   for        lambda     try
as         def        from       nonlocal   while
assert     del        global     not        with
async      elif       if         or         yield
```

You can check the current list programmatically:

```python
import keyword
print(keyword.kwlist)
```

A few that sometimes trip people up:

- **`None`**, **`True`**, **`False`** — These are keywords, not just values. You can't assign to them (`True = 1` is a syntax error).
- **`is`** vs. **`==`** — `is` checks identity (same object in memory), `==` checks equality (same value). Both are keywords/operators, but `is` is the one people misuse.
- **`lambda`** — Reserved for anonymous functions, covered in a separate set of notes.
- **`nonlocal`** and **`global`** — Related to variable scope, also covered separately.

---

## Soft Keywords

Python 3.10+ introduced **soft keywords** — words that are only treated as keywords in specific contexts. Outside those contexts, they can be used as regular identifiers.

```python
# 'match' and 'case' are soft keywords
match command:
    case "quit":
        exit()
    case "help":
        show_help()

# But this is also valid:
match = "tennis"  # match used as a regular variable name
```

The soft keywords are: `match`, `case`, `type`, and `_`. This design lets Python add new syntax features without breaking existing code that happens to use those words as variable names.
