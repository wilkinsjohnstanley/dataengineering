# Unit Testing

**Unit testing** is the practice of writing code that automatically verifies your other code works correctly. A unit test checks a small, isolated piece of functionality — a function, a method, a single behavior — and confirms it produces the expected result.

---

## Why Write Tests

- **Catch bugs early.** A failing test tells you exactly what broke and where.
- **Refactor with confidence.** When you change code, tests tell you whether existing behavior still works.
- **Document expected behavior.** Tests show how code is supposed to be used and what it should return.
- **Save time.** Manual testing doesn't scale. Automated tests run in seconds and can be repeated endlessly.

---

## unittest — Python's Built-in Framework

Python ships with `unittest`, a testing framework modeled after Java's JUnit:

```python
import unittest

def add(a, b):
    return a + b

class TestAdd(unittest.TestCase):
    def test_positive_numbers(self):
        self.assertEqual(add(2, 3), 5)

    def test_negative_numbers(self):
        self.assertEqual(add(-1, -1), -2)

    def test_zero(self):
        self.assertEqual(add(0, 0), 0)

if __name__ == "__main__":
    unittest.main()
```

Run it:

```bash
python -m unittest test_example.py
```

### Common Assertions

| Assertion | Checks |
|---|---|
| `assertEqual(a, b)` | `a == b` |
| `assertNotEqual(a, b)` | `a != b` |
| `assertTrue(x)` | `x` is truthy |
| `assertFalse(x)` | `x` is falsy |
| `assertIsNone(x)` | `x is None` |
| `assertIsNotNone(x)` | `x is not None` |
| `assertIn(a, b)` | `a in b` |
| `assertIsInstance(a, b)` | `isinstance(a, b)` |
| `assertRaises(Error)` | The code raises the expected exception |
| `assertAlmostEqual(a, b)` | `a ≈ b` (for floating-point comparison) |

### Testing for Exceptions

```python
class TestDivide(unittest.TestCase):
    def test_divide_by_zero(self):
        with self.assertRaises(ZeroDivisionError):
            result = 10 / 0
```

### setUp and tearDown

Use these methods to run setup/cleanup code before and after each test:

```python
class TestDatabase(unittest.TestCase):
    def setUp(self):
        self.connection = create_connection()
        self.connection.execute("CREATE TABLE test (id INT)")

    def tearDown(self):
        self.connection.execute("DROP TABLE test")
        self.connection.close()

    def test_insert(self):
        self.connection.execute("INSERT INTO test VALUES (1)")
        result = self.connection.execute("SELECT * FROM test").fetchall()
        self.assertEqual(len(result), 1)
```

`setUp` runs before every test method. `tearDown` runs after every test method, even if the test fails.

---

## pytest — The Preferred Alternative

**pytest** is a third-party testing framework that's simpler and more powerful than `unittest`. Most Python projects use it. Install it with `pip install pytest`.

### Basic pytest usage

```python
# test_math.py
def add(a, b):
    return a + b

def test_add_positive():
    assert add(2, 3) == 5

def test_add_negative():
    assert add(-1, -1) == -2

def test_add_zero():
    assert add(0, 0) == 0
```

No class needed, no special assertion methods — just plain `assert` statements. Run with:

```bash
pytest test_math.py
pytest                      # discovers and runs all test files
pytest -v                   # verbose output
pytest test_math.py::test_add_positive  # run a specific test
```

### Why pytest over unittest

- **Less boilerplate.** No classes or `self.assertEqual` — just functions and `assert`.
- **Better error messages.** When an assertion fails, pytest shows the actual values involved.
- **Fixtures.** A powerful, flexible alternative to setUp/tearDown.
- **Plugins.** A rich ecosystem of plugins for coverage, parallel execution, and more.
- **Runs unittest tests too.** pytest can discover and run existing `unittest.TestCase` classes.

### Fixtures

Fixtures provide setup and teardown logic. They're more flexible than `setUp`/`tearDown` because they're composable and only injected into tests that need them:

```python
import pytest

@pytest.fixture
def sample_data():
    return [1, 2, 3, 4, 5]

@pytest.fixture
def empty_list():
    return []

def test_sum(sample_data):
    assert sum(sample_data) == 15

def test_length(sample_data):
    assert len(sample_data) == 5

def test_empty(empty_list):
    assert len(empty_list) == 0
```

pytest automatically passes the fixture's return value to any test that has a parameter matching the fixture name.

Fixtures with cleanup:

```python
@pytest.fixture
def temp_file():
    path = "test_output.txt"
    yield path                  # test runs here
    os.remove(path)             # cleanup after test
```

### Parametrized Tests

Run the same test with different inputs:

```python
import pytest

@pytest.mark.parametrize("input,expected", [
    (1, 1),
    (2, 4),
    (3, 9),
    (4, 16),
])
def test_square(input, expected):
    assert input ** 2 == expected
```

This runs four tests from a single test function.

### Testing Exceptions in pytest

```python
import pytest

def test_divide_by_zero():
    with pytest.raises(ZeroDivisionError):
        1 / 0

def test_invalid_conversion():
    with pytest.raises(ValueError, match="invalid literal"):
        int("not_a_number")
```

---

## Test Organization

A common project layout:

```
my_project/
├── src/
│   └── calculator.py
├── tests/
│   ├── __init__.py
│   ├── test_calculator.py
│   └── conftest.py          # shared fixtures
├── requirements.txt
└── pyproject.toml
```

**Naming conventions:**
- Test files start with `test_` (e.g., `test_calculator.py`).
- Test functions start with `test_` (e.g., `test_add`).
- Test classes start with `Test` (e.g., `TestCalculator`).

pytest discovers tests automatically based on these naming conventions.

---

## What Makes a Good Unit Test

- **Tests one thing.** Each test verifies a single behavior or scenario.
- **Independent.** Tests don't depend on each other or on execution order.
- **Repeatable.** Same result every time, regardless of environment.
- **Fast.** Unit tests should run in milliseconds. Slow tests discourage running them.
- **Readable.** A failing test name should tell you what broke without reading the code.

Name tests to describe the scenario and expected outcome:

```python
def test_withdraw_reduces_balance():
    ...

def test_withdraw_insufficient_funds_raises_error():
    ...

def test_empty_cart_total_is_zero():
    ...
```
