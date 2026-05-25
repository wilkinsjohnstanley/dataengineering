# OOP and Python

**Object-Oriented Programming (OOP)** is a programming paradigm that organizes code around objects — bundles of data (attributes) and behavior (methods) that represent concepts in your program. Python is an object-oriented language from the ground up: everything in Python is an object, including integers, strings, and functions.

---

## Classes and Objects

A **class** is a blueprint for creating objects. An **object** (or **instance**) is a specific thing created from that blueprint.

```python
class Dog:
    def __init__(self, name, breed):
        self.name = name
        self.breed = breed

    def bark(self):
        return f"{self.name} says woof!"

my_dog = Dog("Rex", "Labrador")     # create an instance
print(my_dog.name)                   # Rex
print(my_dog.bark())                 # Rex says woof!
```

- **`__init__`** is the **initializer** (often called the constructor, though technically `__new__` creates the object). It runs automatically when you create a new instance.
- **`self`** is a reference to the current instance. It's the first parameter of every instance method. Python passes it automatically — you don't include it when calling the method.

---

## Instance vs. Class Attributes

**Instance attributes** are set on `self` and are unique to each object:

```python
class Counter:
    def __init__(self):
        self.count = 0      # each instance gets its own count

    def increment(self):
        self.count += 1
```

**Class attributes** are defined on the class itself and shared by all instances:

```python
class Counter:
    total_counters = 0      # shared across all instances

    def __init__(self):
        self.count = 0
        Counter.total_counters += 1
```

---

## Methods

### Instance Methods

Regular methods that operate on an instance. First parameter is `self`:

```python
class Rectangle:
    def __init__(self, width, height):
        self.width = width
        self.height = height

    def area(self):
        return self.width * self.height
```

### Class Methods

Operate on the class itself, not an instance. Decorated with `@classmethod`, first parameter is `cls`:

```python
class User:
    def __init__(self, name, email):
        self.name = name
        self.email = email

    @classmethod
    def from_string(cls, user_string):
        name, email = user_string.split(",")
        return cls(name.strip(), email.strip())

user = User.from_string("Alice, alice@example.com")
```

Class methods are commonly used as alternative constructors.

### Static Methods

Functions that belong to a class logically but don't need access to the instance or the class. Decorated with `@staticmethod`:

```python
class MathUtils:
    @staticmethod
    def is_even(n):
        return n % 2 == 0

MathUtils.is_even(4)       # True
```

---

## Inheritance

A class can **inherit** from another class, gaining its attributes and methods. The child class can then add new behavior or override existing behavior.

```python
class Animal:
    def __init__(self, name):
        self.name = name

    def speak(self):
        return f"{self.name} makes a sound"

class Dog(Animal):
    def speak(self):                        # override
        return f"{self.name} barks"

class Cat(Animal):
    def speak(self):                        # override
        return f"{self.name} meows"

dog = Dog("Rex")
cat = Cat("Whiskers")
print(dog.speak())      # Rex barks
print(cat.speak())      # Whiskers meows
```

Use `super()` to call the parent class's method:

```python
class Dog(Animal):
    def __init__(self, name, breed):
        super().__init__(name)              # call Animal's __init__
        self.breed = breed
```

Python supports **multiple inheritance** — a class can inherit from more than one parent:

```python
class FlyingFish(Fish, Bird):
    pass
```

This is powerful but can be complex. Python uses the **Method Resolution Order (MRO)** to determine which parent's method to call. You can inspect it with `ClassName.__mro__`.

---

## Encapsulation

Python doesn't have strict access modifiers like `private` or `protected`. Instead, it uses naming conventions:

- `public_method` — No underscore. Part of the public API.
- `_internal_method` — Single leading underscore. Convention for "internal use." Not enforced, but signals to other developers that it's not part of the public interface.
- `__private_method` — Double leading underscore. Triggers **name mangling** — Python renames it to `_ClassName__private_method` to make accidental access from subclasses harder. Not truly private, but strongly discourages external use.

```python
class Account:
    def __init__(self, balance):
        self.__balance = balance        # name-mangled

    def get_balance(self):
        return self.__balance

acct = Account(100)
acct.__balance              # AttributeError
acct._Account__balance      # 100 (accessible but don't do this)
acct.get_balance()          # 100 (proper access)
```

---

## Properties

**Properties** let you define methods that are accessed like attributes, giving you control over getting and setting values:

```python
class Temperature:
    def __init__(self, celsius):
        self._celsius = celsius

    @property
    def celsius(self):
        return self._celsius

    @celsius.setter
    def celsius(self, value):
        if value < -273.15:
            raise ValueError("Below absolute zero")
        self._celsius = value

    @property
    def fahrenheit(self):
        return self._celsius * 9/5 + 32

temp = Temperature(25)
print(temp.celsius)         # 25 (calls the getter)
print(temp.fahrenheit)      # 77.0
temp.celsius = 30           # calls the setter
temp.celsius = -300         # ValueError
```

---

## Dunder (Magic) Methods

Methods surrounded by double underscores — like `__init__`, `__str__`, `__len__` — are **dunder methods** (short for "double underscore"). They let you hook into Python's built-in behavior:

```python
class Vector:
    def __init__(self, x, y):
        self.x = x
        self.y = y

    def __repr__(self):
        return f"Vector({self.x}, {self.y})"

    def __add__(self, other):
        return Vector(self.x + other.x, self.y + other.y)

    def __eq__(self, other):
        return self.x == other.x and self.y == other.y

    def __len__(self):
        return 2

v1 = Vector(1, 2)
v2 = Vector(3, 4)
print(v1 + v2)         # Vector(4, 6) — uses __add__
print(v1 == v2)        # False — uses __eq__
print(repr(v1))        # Vector(1, 2) — uses __repr__
```

Common dunder methods:

| Method | Triggered by |
|---|---|
| `__init__` | Object creation |
| `__str__` | `str()`, `print()` |
| `__repr__` | `repr()`, debugger display |
| `__len__` | `len()` |
| `__getitem__` | `obj[key]` |
| `__setitem__` | `obj[key] = value` |
| `__contains__` | `in` operator |
| `__eq__`, `__lt__`, etc. | Comparison operators |
| `__add__`, `__mul__`, etc. | Arithmetic operators |
| `__enter__`, `__exit__` | `with` statement |

---

## Polymorphism

**Polymorphism** means different types can be used through the same interface. In Python, this happens naturally through **duck typing** — if an object has the right methods, it works, regardless of its class:

```python
def get_length(item):
    return len(item)

get_length("hello")         # 5 (string)
get_length([1, 2, 3])       # 3 (list)
get_length({"a": 1})        # 1 (dict)
```

Python doesn't check the type — it just calls `__len__()` on whatever you pass. If the object has that method, it works. If not, you get an `AttributeError`. This is summarized as: "If it walks like a duck and quacks like a duck, it's a duck."
