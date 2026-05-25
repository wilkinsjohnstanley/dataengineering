# Exceptions

An **exception** is an event that disrupts the normal flow of a program. When Python encounters an error at runtime — dividing by zero, accessing a missing key, opening a file that doesn't exist — it raises an exception. If the exception isn't handled, the program crashes with a traceback.

---

## How Exceptions Work

When an error occurs, Python creates an exception object and "raises" it. The interpreter then looks for code that handles that specific exception. If it finds a handler, execution continues there. If not, the program terminates and prints a traceback.

```python
print(1 / 0)
```

```
Traceback (most recent call last):
  File "example.py", line 1, in <module>
    print(1 / 0)
ZeroDivisionError: division by zero
```

The traceback tells you: what went wrong (`ZeroDivisionError`), where it happened (`line 1`), and a message (`division by zero`).

---

## Common Built-in Exceptions

| Exception | When it's raised |
|---|---|
| `SyntaxError` | Invalid Python syntax (caught before execution) |
| `NameError` | Using a variable that hasn't been defined |
| `TypeError` | Operation on an incompatible type |
| `ValueError` | Right type but wrong value (e.g., `int("abc")`) |
| `IndexError` | List index out of range |
| `KeyError` | Dictionary key not found |
| `AttributeError` | Accessing an attribute that doesn't exist |
| `FileNotFoundError` | Opening a file that doesn't exist |
| `ZeroDivisionError` | Dividing by zero |
| `ImportError` | Module or name can't be imported |
| `StopIteration` | Iterator has no more items |

All built-in exceptions inherit from `BaseException`. Most exceptions you'll work with inherit from `Exception`, a subclass of `BaseException`.

---

## Handling Exceptions: `try` / `except`

Wrap code that might fail in a `try` block and specify how to handle specific exceptions with `except`:

```python
try:
    value = int(input("Enter a number: "))
    result = 100 / value
    print(f"Result: {result}")
except ValueError:
    print("That's not a valid number")
except ZeroDivisionError:
    print("Can't divide by zero")
```

You can catch multiple exception types in one `except` clause:

```python
except (ValueError, TypeError):
    print("Invalid input")
```

To access the exception object itself:

```python
except ValueError as e:
    print(f"Error: {e}")
```

---

## The `else` Clause

Code in the `else` block runs only if no exception was raised in the `try` block:

```python
try:
    value = int(input("Enter a number: "))
except ValueError:
    print("Invalid input")
else:
    print(f"You entered {value}")   # only runs if conversion succeeded
```

This keeps the `try` block focused on the code that might fail, and the `else` block handles the success case.

---

## The `finally` Clause

Code in the `finally` block always runs — whether an exception occurred or not. It's used for cleanup:

```python
f = None
try:
    f = open("data.txt")
    data = f.read()
except FileNotFoundError:
    print("File not found")
finally:
    if f:
        f.close()       # always close the file
```

In practice, the `with` statement handles this pattern more cleanly for file operations.

---

## Raising Exceptions

Use `raise` to trigger an exception yourself:

```python
def set_age(age):
    if age < 0:
        raise ValueError("Age cannot be negative")
    return age

set_age(-5)     # ValueError: Age cannot be negative
```

Re-raise the current exception with a bare `raise`:

```python
try:
    process_data()
except Exception as e:
    log_error(e)
    raise           # re-raises the same exception
```

---

## Custom Exceptions

Create your own exception types by subclassing `Exception`:

```python
class InsufficientFundsError(Exception):
    def __init__(self, balance, amount):
        self.balance = balance
        self.amount = amount
        super().__init__(
            f"Cannot withdraw {amount}: only {balance} available"
        )

class BankAccount:
    def __init__(self, balance):
        self.balance = balance

    def withdraw(self, amount):
        if amount > self.balance:
            raise InsufficientFundsError(self.balance, amount)
        self.balance -= amount
```

Custom exceptions make your error handling more specific and meaningful. Name them with an `Error` suffix by convention.

---

## Exception Hierarchy

The exception class hierarchy matters when catching exceptions. A handler for a parent class catches all its subclasses:

```python
try:
    data = {"key": "value"}
    print(data["missing"])
except LookupError:         # catches KeyError (a subclass of LookupError)
    print("Key not found")
```

A simplified view of the hierarchy:

```
BaseException
├── SystemExit
├── KeyboardInterrupt
├── Exception
│   ├── ArithmeticError
│   │   ├── ZeroDivisionError
│   │   └── OverflowError
│   ├── LookupError
│   │   ├── IndexError
│   │   └── KeyError
│   ├── ValueError
│   ├── TypeError
│   ├── OSError
│   │   └── FileNotFoundError
│   └── ...
```

Avoid catching bare `Exception` or `BaseException` unless you have a specific reason — it can mask bugs by swallowing unexpected errors silently.

---

## Best Practices

- **Catch specific exceptions.** Don't use a bare `except:` or `except Exception:` as your default approach. Catching too broadly hides bugs.
- **Don't use exceptions for flow control.** If you can check a condition before it causes an error, that's usually clearer (though Python does lean toward "easier to ask forgiveness than permission" — EAFP — in some cases).
- **Keep `try` blocks small.** Only wrap the code that might actually raise the exception, so you don't accidentally catch an error from a different line.
- **Use `finally` or `with` for cleanup.** Don't rely on the happy path for resource cleanup.
- **Let unexpected exceptions propagate.** If you don't know how to handle it, don't catch it. A traceback is more useful than a silently swallowed error.
