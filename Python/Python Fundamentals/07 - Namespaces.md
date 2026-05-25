# Namespaces

A **namespace** is a mapping from names to objects. Every time you create a variable, define a function, or import a module, that name is stored in a namespace. Namespaces are how Python keeps track of what every name in your program refers to.

---

## What a Namespace Actually Is

Think of a namespace as a dictionary where the keys are identifier names (strings) and the values are the objects those names point to. When you write `x = 10`, Python adds an entry `"x": 10` to the current namespace.

```python
x = 10
y = "hello"
# The namespace now has entries for 'x' and 'y'
```

Namespaces prevent name collisions. Two different modules can both define a function called `process()` without conflict, because each module has its own namespace.

---

## Types of Namespaces

Python maintains several namespaces simultaneously, organized by scope:

**Built-in namespace** — Contains Python's built-in functions and exceptions (`print`, `len`, `TypeError`, etc.). Created when the Python interpreter starts. There's one shared built-in namespace for the entire program.

**Global namespace** — One per module (per `.py` file). Contains names defined at the top level of the module — variables, functions, classes, and imports. Created when the module is loaded, and lasts until the interpreter exits.

**Local namespace** — Created when a function is called. Contains the function's parameters and any variables defined inside it. Destroyed when the function returns.

**Enclosing namespace** — Relevant for nested functions. The local namespace of the outer function acts as the enclosing namespace for the inner function.

```python
# Built-in namespace: print, len, int, str, etc.

x = "global"                    # Global namespace

def outer():
    y = "enclosing"             # Enclosing namespace (for inner)

    def inner():
        z = "local"             # Local namespace
        print(x, y, z)          # Can access all three

    inner()

outer()
# Output: global enclosing local
```

---

## Name Resolution — The LEGB Rule

When you use a name, Python searches for it in a specific order known as **LEGB**:

1. **L**ocal — The current function's namespace.
2. **E**nclosing — The namespace of any enclosing function (for nested functions).
3. **G**lobal — The module-level namespace.
4. **B**uilt-in — Python's built-in namespace.

Python stops at the first match. If the name isn't found in any of these, you get a `NameError`.

```python
x = "global"

def func():
    print(x)        # Not in local → not in enclosing → found in global

func()              # "global"
```

```python
def func():
    x = "local"
    print(x)        # Found in local, search stops

x = "global"
func()              # "local"
print(x)            # "global" — func's local x doesn't affect this
```

---

## Modules and Namespaces

When you import a module, you get access to its namespace:

```python
import math
math.pi             # Access 'pi' from math's namespace
math.sqrt(16)       # Access 'sqrt' from math's namespace
```

Using `from ... import` pulls specific names into your current namespace:

```python
from math import pi, sqrt
pi                  # Directly available — it's now in your global namespace
sqrt(16)
```

This is why `import math` is often preferred over `from math import *` — the latter dumps everything from the module into your namespace, which can cause name collisions and makes it hard to tell where a name came from.

---

## Inspecting Namespaces

You can examine namespaces at runtime:

```python
# Current local namespace
print(locals())

# Current global namespace
print(globals())

# A module's namespace
import math
print(dir(math))    # Lists all names in the math module
```

`dir()` with no arguments lists names in the current scope. With an object argument, it lists the object's attributes.

---

## Namespace Lifetime

- **Built-in namespace**: Lives for the entire Python session.
- **Global namespace**: Lives for the entire program execution (or until the module is garbage collected).
- **Local namespace**: Created on each function call, destroyed when the function returns. Calling the same function twice creates two separate local namespaces — one after the other.

This means local variables inside a function don't persist between calls (unless you're using closures or default mutable arguments, which are covered elsewhere).
