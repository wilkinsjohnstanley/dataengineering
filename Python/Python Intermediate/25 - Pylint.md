# Pylint

**Pylint** is a static analysis tool that checks Python code for errors, enforces coding standards, and identifies code smells — all without running the code. It helps you catch bugs early, maintain consistent style, and improve code quality.

---

## What Pylint Does

Pylint analyzes your source code and reports on:

- **Errors (E)** — Actual bugs, like using a variable before it's defined or calling a method that doesn't exist.
- **Warnings (W)** — Code that works but is likely wrong or problematic, like unused imports or catching overly broad exceptions.
- **Convention violations (C)** — Style issues, like variable names that don't follow PEP 8 or missing docstrings.
- **Refactor suggestions (R)** — Code that could be simplified or restructured, like overly complex functions or too many arguments.
- **Information (I)** — Informational messages about the analysis itself.

---

## Installation and Basic Usage

```bash
pip install pylint
```

Run it against a file or module:

```bash
pylint my_script.py
pylint my_package/
```

Sample output:

```
************* Module my_script
my_script.py:1:0: C0114: Missing module docstring (missing-module-docstring)
my_script.py:3:0: C0103: Variable name "x" doesn't conform to snake_case naming style (invalid-name)
my_script.py:5:0: W0612: Unused variable 'result' (unused-variable)
my_script.py:8:4: E1101: Instance of 'str' has no 'append' member (no-member)

-----------------------------------
Your code has been rated at 3.50/10
```

Each message includes the file, line number, message code, description, and symbolic name.

---

## Understanding the Score

Pylint gives your code a score out of 10. A perfect 10 means no issues found. The score is useful as a trend — watch it improve over time rather than obsessing over hitting 10 on every file. Some legitimate code patterns trigger warnings that are safe to suppress.

---

## Message Categories and Codes

Each message has a code that starts with a letter indicating its category:

| Prefix | Category | Example |
|---|---|---|
| `C` | Convention | `C0103: invalid-name` |
| `R` | Refactor | `R0913: too-many-arguments` |
| `W` | Warning | `W0612: unused-variable` |
| `E` | Error | `E1101: no-member` |
| `F` | Fatal | `F0001: internal error` |

You can look up any message code in the Pylint documentation for a detailed explanation.

---

## Disabling Messages

Sometimes Pylint flags code that's intentional. You can suppress specific messages:

**Inline (for a single line):**
```python
x = 42  # pylint: disable=invalid-name
```

**For a block:**
```python
# pylint: disable=missing-docstring
def helper():
    pass
# pylint: enable=missing-docstring
```

**For an entire file (at the top):**
```python
# pylint: disable=too-few-public-methods
```

**In the configuration file (project-wide):**
```ini
[MESSAGES CONTROL]
disable=missing-docstring,
        too-few-public-methods
```

Only suppress messages you've considered and decided are acceptable. Blanket disabling defeats the purpose of using a linter.

---

## Configuration

Pylint is highly configurable. Generate a default configuration file:

```bash
pylint --generate-rcfile > .pylintrc
```

This creates a `.pylintrc` file with all options and their defaults. Common settings to customize:

```ini
[FORMAT]
max-line-length=120              # default is 100

[BASIC]
good-names=i,j,k,x,y,f,df      # short variable names that are acceptable

[DESIGN]
max-args=8                       # max function arguments before warning

[MESSAGES CONTROL]
disable=C0114,                   # missing-module-docstring
        C0115,                   # missing-class-docstring
        C0116                    # missing-function-docstring
```

Pylint also supports `pyproject.toml` for configuration:

```toml
[tool.pylint.messages_control]
disable = [
    "missing-module-docstring",
    "missing-function-docstring",
]

[tool.pylint.format]
max-line-length = 120
```

---

## Common Messages You'll See

| Code | Name | What it means |
|---|---|---|
| `C0103` | `invalid-name` | Variable/function name doesn't follow conventions |
| `C0114` | `missing-module-docstring` | Module has no docstring |
| `C0301` | `line-too-long` | Line exceeds max length |
| `W0611` | `unused-import` | An import that's never used |
| `W0612` | `unused-variable` | A variable that's assigned but never read |
| `W0621` | `redefined-outer-name` | Local variable shadows a name from an outer scope |
| `W0718` | `broad-exception-caught` | Catching `Exception` instead of a specific type |
| `R0913` | `too-many-arguments` | Function has too many parameters |
| `R0914` | `too-many-locals` | Function has too many local variables |
| `E0401` | `import-error` | Module could not be imported |
| `E1101` | `no-member` | Accessing an attribute that doesn't exist on the type |

---

## Pylint vs. Other Tools

| Tool | Purpose |
|---|---|
| **Pylint** | Comprehensive linter — errors, style, complexity, code smells |
| **Flake8** | Lighter linter focused on PEP 8 style and basic errors |
| **mypy** | Static type checker — verifies type annotations |
| **Black** | Code formatter — automatically reformats code (no configuration) |
| **Ruff** | Fast all-in-one linter and formatter (Rust-based, increasingly popular) |

These tools are complementary. A common setup is Pylint or Ruff for linting, Black or Ruff for formatting, and mypy for type checking. Many teams run these automatically on every commit using pre-commit hooks or CI/CD pipelines.

---

## Integrating with Your Workflow

Most editors and IDEs can run Pylint automatically as you type:

- **VS Code** — Install the Pylint extension. Issues appear as squiggly underlines.
- **PyCharm** — Has its own built-in inspections but also supports Pylint as an external tool.

Running Pylint in CI/CD ensures that code quality checks happen on every pull request, not just when individual developers remember to run them locally.
