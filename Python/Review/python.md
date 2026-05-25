# Unit: Python

## Modules
* [Basics](#basics)
* [Datatypes](#datatypes)
* [Object Oriented Programming](#oop)
* [Exception Handling](#exception-handling)
* [File Handling](#file-handling)
* [Python-Modules](#python-modules)


## Required 

## Basics
[Back to top](#unit:-python)

* **What is the difference between an interpreter and a compiler?**
    1. **Interpreter**: Translates and executes code line-by-line. Python uses an interpreter.
        * *Pros*: Easier to debug, good for dynamic languages, immediate execution of code.
        * *Cons*: Generally slower execution, runtime errors may occur.
    2. **Compiler**: Translates the entire program into machine code before execution.
        * *Pros*: Faster execution after compilation, better optimization.
        * *Cons*: Longer initial compile time, harder to debug

* **Why do we call Python a dynamically typed language?**
    * Python is called a dynamically typed language because the type of a variable is determined at runtime, not in advance. 
    * In other words, when you assign a value to a variable, Python automatically figures out the type of the variable based on the value assigned. 
    * This is in contrast to statically typed languages, where you must declare the type of a variable before you assign a value to it.

* **What are the different variable scopes in Python?**
    * The main types of scopes are: 
        1. **Local (function) scope**
            * Code block of any Python function or Lambda expression
            * Created at function call, `not` at function definition
        2. **Global (module) scope**
            * Top-most scope in our Python program
            * Contains all of the names we defined at the top level of the program/module
            * Visible everywhere in our code
        3. **Enclosing (non local) scope**
            * Exists only for nested functions
            * Contains the names that we define in the enclosing function
        4. **Built-in scope**
            * Special Python scope, are pre-built into Python
            * Automatically loaded by Python when we run a program or script

* **What are the different types of operators in Python?**
    * Python provides several types of operators:
        * **Arithmetic Operators**: +, -, *, /, %, **, //
        * **Comparison Operators**: ==, !=, >, <, >=, <=
        * **Logical Operators**: and, or, not
        * **Assignment Operators**: =, +=, -=, *=, /=, %=, **=, //=
        * **Bitwise Operators**: &, |, ^, ~, <<, >>
        * **Membership Operators**: in, not in
        * **Identity Operators**: is, is not

* **How do you take user input in Python?**
    * You can take user input in Python using the input() function. 
    * It reads a line of text from the user and returns it as a string.

* **What are comments in Python and how do you use them?**
    * Comments in Python are used to explain code and make it more readable. 
    * They are ignored by the interpreter. 
    * Single-line comments start with **#**, and multi-line comments can be written using **triple quotes (''' or """)**.

* **What are flow control statements in Python?**
    * Flow control statements in Python manage the execution flow of the program based on conditions. 
    * The main flow control statements are:
        * **Conditional Statements**: if, elif, else
        * **Loops**: for, while
        * **Break and Continue Statements**: break, continue
        * **Pass Statement**: pass


## Datatypes
[Back to top](#unit:-python)

* **What are some of the data types in Python that you know about?**
    * Python has several built-in data types, including:
        1. Numeric:
            * `int`, `float`, `complex`
        2. Sequence:
            * `str`, `list`, `tuple`
        3. Binary:
            * `bytes`, `bytearray`
        4. Mapping:
            * `dict`
        5. Boolean:
            * `bool`
        6. Set:
            * `set`, `frozenset`

* **Talk about string in python. How to create a multiline string?**
    * A string (str) is an immutable sequence of characters enclosed in **single, double, or triple quotes**.
    * To create a multiline string, use **triple quotes**. For Example:
        ```python
        msg = ''' Hi Andrew,
            this is how to create 
            a multiline string.
            '''
        ```
* **What are some string methods?**
    * Some commonly used methods:
        * **`str.count()`**: Returns the count of how many times a specific value occurs in a string
        * **`str.find()`**: Searches the string for the specific value and returns the index of where it was found
        * **`str.isalpha()`**: Returns `True` if all the characters in a given string are characters in the alphabet
        * **`str.isupper()`**: Returns `True` if all the characters in a given string are upper case letters
        * **`str.endswith()`**: Returns `True` if the string ends with the specified suffix, otherwise `False`.
        * **`str.isdigit()`**: Returns `True` if all characters in the string are digits and there is at least one character, otherwise `False`.

* **What is a list in Python and how is it different from an array?**
    1. **List**
        * A *list* in Python is an ordered, mutable sequence of elements that can contain items of different types. 
        * Lists are defined using square brackets ([]), and elements are separated by commas.
    2. **Array**
        * *Arrays* in Python are similar to lists but are provided by the **array module**. 
        * They are more memory-efficient and are used to store collections of items of the same type. 
        * Arrays can only store elements of a single data type, which is defined when the array is created.

* **What are some list methods?**
    * Some commonly used methods: 
        * **`listappend(x)`**: Adds an item **x** to the end of the list.
        * **`list.extend(iterable)`**: Extends the list by appending all the items from the **iterable**.
        * **`list.insert(i, x)`**: Inserts an item **x** at a given position **i**.
        * **`list.remove(x)`**: Removes the first item from the list whose value is **x**. Raises a `ValueError` if there is no such item.
        * **`list.pop([i])`**: Removes the item at the given position, **i** in the list, and returns it. If no index is specified, `pop()` removes and returns the last item in the list.
        * **`list.sort()`**: Sorts the items of the list.
        * **`list.reverse()`**: Reverses the elements of the list in place.

* **What is a tuple in Python and when should you choose a list vs. a tuple?**
    * A **tuple** in Python is an ordered, immutable sequence of elements. Tuples can contain items of different types and are defined using parentheses (()). 
    * Once a tuple is created, its elements cannot be modified (immutable).
    * Choose a *List* When:
        * You need a collection of items that might change over time.
        * You need to add, remove, or modify elements. 
    * Choose a *Tuple* When:
        * You need a collection of items that should remain constant.
        * You need a hashable type (tuples can be used as keys in dictionaries, lists cannot).
        * You need to return multiple values from a function and want to ensure the returned data is not modified.

* **What is a dictionary in Python? Name some built-in methods.**
    * A **dictionary** in Python is an unordered collection of key-value pairs, where each key is unique and immutable (e.g., strings, numbers, tuples), and values can be of any data type.
    * Dictionaries are defined using **curly braces {}** with pairs separated by **commas,** and each key is separated from its value by a **colon :**.
    * Some commonly used methods:
        * **`dict.keys()`**: Returns a view object that displays a list of all the keys in the dictionary.
        * **`dict.values()`**: Returns a view object that displays a list of all the values in the dictionary.
        * **`dict.items()`**: Returns a view object that displays a list of tuples, each containing a key-value pair.
        * **`dict.get(key[, default])`**: Returns the value for the specified key if the key is in the dictionary, otherwise returns the specified default value (or `None` if no default value is provided).
        * **`dict.pop(key[, default])`**: Removes the specified key and returns the corresponding value. If the key is not found, and a default value is provided, returns the default value. Otherwise, it raises a `KeyError`.


* **What is a set in Python? Name some built-in methods.**
    * A **set** in Python is an unordered collection of unique elements. 
    * Sets are mutable, meaning you can add and remove items, but they do not allow duplicate values. 
    * Sets are defined using curly braces {} or the **set() function**.
    * Some commonly used methods:
        * **`set.add(elem)`**: Adds an element to the set.
        * **`set.remove(elem)`**: Removes the specified element from the set. Raises a `KeyError` if the element is not found.
        * **`set.discard(elem)`**: Removes the specified element from the set if it is present. Does not raise an error if the element is not found.
        * **`set.pop()`**: Removes and returns an arbitrary element from the set. Raises a `KeyError` if the set is empty.
        * **`set.union(*others)`**: Returns a new set with elements from the set and all others.
        * **`set.intersection(*others)`**: Returns a new set with elements common to the set and all others.
        * **`set.difference(*others)`**: Returns a new set with elements in the set that are not in the others.

* **What is a boolean in Python? How do you use it?**
    * A boolean **(bool)** represents one of two values: **True** or **False**. 
    * It is often used in conditional statements and logical operations.

## OOP 
[Back to top](#unit:-python)

* **What are the four main principles of OOP?**
    * The four main principles of OOP are:
        * **Encapsulation**: Bundling the data (attributes) and methods (functions) that operate on the data into a single unit, or class, and restricting access to some of the object's components.
        * **Inheritance**: Mechanism by which one class (subclass/child class) can inherit attributes and methods from another class (superclass/parent class).
        * **Polymorphism**: It allows methods to do different things based on the object it is acting upon.
        * **Abstraction**: Hiding the complex implementation details and showing only the necessary features of an object.

* **What is the `__init__` method in Python?**
    * The **`__init__`** method in Python is a special method that is automatically called when a new instance of a class is created. 
    * It is used for initializing the object's attributes. It is also known as a **constructor**.

* **What is inheritance and how is it implemented in Python?**
    * Inheritance is a feature of OOP that allows a class (child class) to inherit attributes and methods from another class (parent class). 
    * In Python, inheritance is implemented by specifying the parent class in parentheses after the child class name. 
    * **For example**:
        ```python
            class A:
                # some code
            class B(A):  # inheriting class A properties in class B
                # some code
        ```

* **What are the types of inheritance present in python?**
    * There are 5 types of inheritance in python:
        * **Single inheritance**: One class inherits the property of another class.
        * **Multiple inheritance**: Child class inherit properties of more than one parent class.
        * **Multilevel inheritance**: One derived class inherit the properties of another derived class.
        * **Hierarchical inheritance**: More than 1 derived class inherits from a single base class.
        * **Hybrid inheritance**: When in a program there are more than one type of inheritance is applied.

* **What is the purpose of the super() function?**
    * The **`super()`** function in Python is used to call a method from the parent class. 
    * It is commonly used in the **`__init__`** method to ensure that the parent class is properly initialized when a child class is instantiated.

* **Explain polymorphism in Python? What are its type?**
    * Polymorphism in python states that we can use the same function with same signature in both parent and child class. It allows the object to have multiple forms. 
    * Unlike other programming languages, python **does not support compile time polymorphism**, that is method overloading. If there are two functions with same name in a class, the last function specified will override the earlier one. 
    * It only **supports the run time polymorphism**, that is, method overriding.

* **What do you mean by method overriding?**
    * Method overriding comes under runtime polymorphism and has the abilty by which a parent or base class functions can be redefined again in child or derived class. 
    * The method present in both parent and child should be same with same number of arguments.

* **What is encapsulation and how is it implemented in Python?**
    * Encapsulation is the concept of wrapping data and methods that work on data within a single unit or class and restricting access to some of the object's components. 
    * In Python, encapsulation is implemented by **defining private variables and methods** using a **double underscore prefix (__)**.

* **What is an abstract class and how do you define it in Python?**
    * An abstract class is a class that cannot be instantiated and often contains one or more abstract methods that must be implemented by subclasses. 
    * In Python, abstract classes are defined using the **`abc`** module and the **`ABC`** class. 
    * Abstract methods are defined with the **`@abstractmethod`** decorator. 


## Exception Handling
[Back to top](#unit:-python)

* **What is exception handling in Python?**
    * Exception handling in Python is a mechanism to handle runtime errors, allowing the program to continue its execution or terminate gracefully. 
    * It involves using **try, except, else, and finally** blocks to catch and handle exceptions.

* **What is the purpose of the else block in a try-except structure?**
    * The **else** block in a try-except structure is executed if no exceptions are raised in the try block. 
    * It is used to define code that should run only if the try block is successful. 

* **Can you give an example of a situation where you would use a finally block? When is it executed?**
    * A finally block is typically used for cleanup actions, such as **closing a file** or **releasing resources**, that must be executed regardless of whether an exception occurred or not.
    * It is always executed **after the try and except blocks**.

* **How do you throw an exception in Python?**
    * You can throw an exception in Python using the **raise** statement, optionally providing an exception class and a message.

* **What is the purpose of custom exceptions, and how do you create one in Python?**
    * Custom exceptions are used to create specific error types that are more descriptive and relevant to the application's context. 
    * You create a custom exception by defining a new class that inherits from the built-in **Exception class**.



## File Handling 
[Back to top](#unit:-python)

* **What is the need of file handling in programming?**
    * File handling is an essential aspect of programming for several reasons:
        1. **Data Persistence**:
            * Files provide a way to store data permanently, beyond the lifetime of the program execution. 
            * This is crucial for saving user data, configuration settings, logs, and more.
        2. **Data Sharing and Transfer**:
            * Files can be used to share data between different programs or components of a system.
        3. **Data Backup**:
            * Regularly saving data to files allows for backups, protecting against data loss due to software crashes, hardware failures, or other issues.
        4. **Logging and Debugging**:
            * Files are commonly used to log program activities, errors, and important events
        5. **Large Data Handling**:
            * Files enable the handling of large amounts of data that may not fit into memory, allowing programs to process data in chunks.

* **How do you read the contents of a file in Python?**
    * You can read the contents of a file using the **`read()`**, **`readline()`**, or **`readlines()`** methods. 

* **How do you write to a file in Python?**
    * You can write to a file using the **`write()`** or **`writelines()`** methods.

### pip 

* **What is pip and what is it used for?**
    * **pip** is the package installer for Python. 
    * It allows you to install, upgrade, and manage Python packages from the Python Package Index (PyPI) and other package indexes.

* **How do you install a package using pip?**
    * Use the **`pip install`** command followed by the package name.

* **How do you upgrade a package using pip?**
    * Use the **`pip install --upgrade`** command followed by the package name.

* **How do you uninstall a package using pip?**
    * Use the **`pip uninstall`** command followed by the package name.

* **How do you list all installed packages using pip?**
    * Use the **`pip list`** command.


## Preferred

* **How do you rename or delete a file in Python?**
    * You can rename or delete a file using **`rename()`** or **`remove()`** method, respectively, of the **`os`** module.
    * **For Example**:
        ```python
        import os

        os.rename('old_name.txt', 'new_name.txt')

        os.remove('new_name.txt')
        ```

* **Is there any difference between r+ and w+ modes of file handling in python?**
    * Yes, there are some differences between both these modes and choosing the correct file mode is crucial in some scenarios such as:
        1. **File Existence**:
            * r+: Requires the file to exist; raises an error if the file does not exist.
            * w+: Creates a new file if it does not exist, or truncates the file if it does exist.
        2. **Content Preservation**:
            * r+: Preserves the existing content of the file.
            * w+: Erases the existing content of the file.
        3. **Use Cases**:
            * r+: Use when you need to read and update an existing file without erasing its content.
            * w+: Use when you need to write new content (and possibly read it back) and do not need to preserve any existing content in the file.

* **Tell the difference among read(), readline(), and readlines() in file handling.**
    * **`read()`**: Reads the entire file or a specified number of bytes.
    * **`readline()`**: Reads a single line from the file.
    * **`readlines()`**: Reads all the lines in the file and returns them as a list of strings.

* **What is a complex number in Python?**
    * A complex number has a **real part** and an **imaginary part**, represented as **`a + bj`** where a is the real part and b is the imaginary part.
    * Example:
        ```python
        z = 3 + 4j
        print(z.real)  # Output: 3.0
        print(z.imag)  # Output: 4.0
       ```

## Exception Handling
* **What is the difference between checked and unchecked exceptions, and how does Python handle them?**
    * Python does not have a distinction between checked and unchecked exceptions as found in some other languages like Java. 
    * In Python, **all exceptions are unchecked**, meaning they are not required to be declared or caught explicitly.

* **What is exception chaining in Python?**
    * Exception chaining occurs when one exception is raised while handling another exception. 
    * In Python, this can be done explicitly using the **`from`** keyword. 
    * **For example**:
        ```python
        try:
            raise ValueError("Initial error")
        except ValueError as e:
            raise KeyError("Secondary error") from e
            
        ```

* **What are some common built-in exceptions in Python?**
    * Some common built-in exceptions in Python include:
        * **Exception**: Base class for all exceptions.
        * **ValueError**: Raised when a function receives an argument of the correct type but an inappropriate value.
        * **TypeError**: Raised when an operation or function is applied to an object of inappropriate type.
        * **IndexError**: Raised when trying to access an element from a list or tuple with an invalid index.
        * **KeyError**: Raised when trying to access a dictionary with a key that doesn't exist.
        * **FileNotFoundError**: Raised when trying to open a file that doesn't exist.
        * **ZeroDivisionError**: Raised when dividing by zero.

* **What is the purpose of the with statement in exception handling?**
    * The **with** statement is used to wrap the execution of a block of code, ensuring that certain cleanup code is executed. 
    * It is commonly used in file operations, to handle exceptions and resource management more efficiently.
    * **For example**:
        ```python
        try:
            with open('example.txt', 'r') as file:
                content = file.read()
                # Perform operations with the file content
        except FileNotFoundError:
            print("The file does not exist.")

        ```

## File Handling

* **What are the different modes for opening a file in Python?**
    * The different modes for opening a file in Python include:
        * **'r'**: Read (default mode). Opens the file for reading.
        * **'w'**: Write. Opens the file for writing (creates a new file or truncates the existing file).
        * **'a'**: Append. Opens the file for writing and appends new data to the end.
        * **'b'**: Binary mode. Used in conjunction with other modes (e.g., 'rb', 'wb') to read or write binary files.
        * **'t'**: Text mode (default). Used in conjunction with other modes (e.g., 'rt', 'wt') to read or write text files.
        * **'x'**: Exclusive creation. Opens the file for exclusive creation, failing if the file already exists.
        * **'+'**: Read and write. Used in conjunction with other modes (e.g., 'r+', 'w+') to allow both reading and writing.



## Python Modules
[Back to top](#unit:-python)

### Math(math)

* **What is the purpose of the math module in Python?**
    * The math module provides access to mathematical functions and constants, such as **trigonometric functions, logarithms, square roots, and constants like π (pi) and e**. 
    * It is useful for performing complex mathematical calculations.

* **What is the difference between math.floor() and math.ceil()?**
    * **`math.floor()`** returns the largest integer less than or equal to the given number, while **`math.ceil()`** returns the smallest integer greater than or equal to the given number.
    * For example, **`math.floor(4.7)`** will have an output as **4**, while **`math.ceil(4.7)`** will result in **5**. 

* **Name some of the built-in methods of math module.**
    1. **Trigonometric Functions**
        * math.sin(x): Returns the sine of x radians.
        * math.cos(x): Returns the cosine of x radians.
        * math.tan(x): Returns the tangent of x radians.
    2. **Exponential and Logarithmic Functions**
        * math.exp(x): Returns e raised to the power of x.
        * math.log10(x): Returns the base-10 logarithm of x.
        * math.log2(x): Returns the base-2 logarithm of x.
    3. **Power and Root Functions**
        * math.pow(x, y): Returns x raised to the power of y.
        * math.sqrt(x): Returns the square root of x.
    4. **Rounding and Absolute Functions**
        * math.ceil(x): Returns the smallest integer greater than or equal to x.
        * math.floor(x): Returns the largest integer less than or equal to x.
        * math.fabs(x): Returns the absolute value of x. 

### JSON(json)

* **What is the purpose of the json module in Python?**
    * The **`json`** module provides functions for parsing JSON (JavaScript Object Notation) data and converting Python objects to JSON format. 
    * It is useful for reading and writing JSON data, which is a common data format for APIs and configuration files.

* **How do you convert a Python dictionary to a JSON string?**
    * Using **`json.dumps()`** function.

* **How do you parse a JSON string into a Python dictionary?**
    * Using **`json.loads()`** function.

* **What is the difference between load() and loads()?**
    * **`json.load()`**: Reads JSON data from a file and parses it into a Python object.
    * **`json.loads()`**: Parses a JSON string and converts it into a Python object.

* **What is the difference between dump() and dumps()?**
    * **`json.dump()`**: Writes a Python object as JSON to a file.
    * **`json.dumps()`**: Serializes a Python object to a JSON formatted string.

### Regex(re)

* **What is the purpose of the re module in Python? Name some built-in methods.**
    * The **`re`** module provides support for regular expressions, which are patterns used for matching and manipulating strings. 
    * It is useful for tasks such as **searching, replacing, and validating strings**.
    * Various built-in methods are:
        * **`re.compile(pattern)`**: Compiles a regular expression pattern into a regular expression object, which can be used for matching.
        * **`re.search(pattern, string)`**: Searches the string for a match to the pattern and returns a match object if found otherwise, returns None.
        * **`re.match(pattern, string)`**: Determines if the pattern matches at the beginning of the string. Returns a match object if found otherwise, returns None.
        * **`re.fullmatch(pattern, string)`**: Checks if the entire string matches the pattern. Returns a match object if found otherwise, returns None.
        * **`re.findall(pattern, string)`**: Finds all non-overlapping matches of the pattern in the string and returns them as a list.
        * **`re.sub(pattern, repl, string, count=0)`**: Replaces the occurrences of the pattern in the string with repl. If count is specified, only that many occurrences are replaced.

### Logging(logging) 

* **What is the purpose of the logging module in Python?**
    * The logging module provides a flexible framework for emitting log messages from Python programs. 
    * It is useful for tracking events that happen during software execution, which can be critical for debugging and monitoring applications.

* **How do you create a basic log message in Python using the logging module?**
    * Use the **`logging.basicConfig()`** function to configure the logging, and then use logging functions such as **`logging.debug()`**, **`logging.info()`**, **`logging.warning()`**, **`logging.error()`**, and **`logging.critical()`**.
    * For example:
        ```python
        import logging

        logging.basicConfig(level=logging.DEBUG)
        logging.debug("This is a debug message")
        logging.info("This is an info message")
        logging.warning("This is a warning message")

        ```

* **How do you log messages to a file instead of the console?**
    * Configure the logging to write to a file using the filename parameter in logging.basicConfig(). 
    * Example: 
        ```python
        import logging

        logging.basicConfig(filename='app.log', level=logging.DEBUG)
        logging.info("This message will be logged to a file")
        ```

* **What are the different logging levels?**
    * Various logging levels includes:
        * **NOTSET (0)**: This level is used to indicate that the logging level is not set.
        * **DEBUG (10)**: Provides detailed information, typically of interest only when diagnosing problems.
        * **INFO (20)**: Provides informational messages that highlight the progress of the application.
        * **WARNING (30)**: Indicates something unexpected happened, or indicative of some problem in the near future (e.g., ‘disk space low’). 
        * **ERROR (40)**: Indicates a more serious problem, indicating that the program may not be able to perform some function.
        * **CRITICAL (50)**: Indicates a very serious error, indicating that the program itself may be unable to continue running.

### pylint

* **What is pylint and why is it used?**
    * **pylint** is a static code analysis tool for Python that checks for errors in Python code, enforces a coding standard, and looks for code smells. 
    * It helps improve code quality by identifying issues such as syntax errors, bad practices, and code formatting issues.

* **How do you run pylint on a Python file?**
    * You can run pylint from the command line by specifying the Python file you want to analyze. 
    * Example: **` pylint my_script.py `**




## Stretch

* **What is a generator expression in Python, and why you might use one instead of a list comprehension?"**
    * A generator expression is similar to a list comprehension, but it returns a generator object instead of building the whole list in memory.
        * Keywords to listen for: lazy evaluation, generator object, iterator, on-the-fly
    * Generators are more memory efficient, especially with large datasets, because they yield items one at a time.
        * Look for: memory efficiency, performance, streaming data, when working with large inputs
    * You can iterate over a generator only once. After that, it’s exhausted.
        * non-repeatable, stateful, not subscriptable
    * Good use could be for processing large log files without loading them all into memory.”
        * or scenarios involving large data, file streaming, API data, etc.

* **Since Python doesn't support traditional method overloading, how can you mimic method overloading in a Python class? Can you give an example or explain different approaches?"**
    * Python doesn’t support traditional method overloading based on different argument signatures like Java or C++.
        * no native overloading, last method definition overrides previous, dynamic typing
    * Common Ways to Mimic Overloading:
        * Default arguments
        ```python
            def greet(self, name=None):
                if name:
                    print(f"Hello, {name}")
                else:
                    print("Hello, world")
        ```
        * \*args and \*\*kwargs
            ```python
            def greet(self, *args):
                if args:
                    print("Hello", args[0])
                else:
                    print("Hello world")
            ```
        * Type inspection with isinstance()
        ```python
        def do(self, value):
            if isinstance(value, int):
                print("Got int")
            elif isinstance(value, str):
                print("Got str")
        ```
        * functools.singledispatch
        ```python
        from functools import singledispatch

        @singledispatch
        def process(value):
            print("Default")

        @process.register
        def _(value: int):
            print("Integer")

        @process.register
        def _(value: str):
            print("String")
        ```
* **Can you explain what Jupyter Notebooks are used for in Python, and why they might be preferred over writing plain Python scripts in some situations?**
    * Jupyter Notebooks are an interactive coding environment where you can write and run Python code in cells.
        * They’re commonly used in data science, research, education, and quick prototyping.
        * Look for: interactive, cell-based, inline results, notebooks as documents
    * Key Features include:
        * Code and output in one place
        * Markdown support (for documentation or explanation)
        * Visualization support (e.g., matplotlib, seaborn)
        * Cell-by-cell execution
        * Export to HTML/PDF/Slides
    * It’s great for data exploration and visualizing results step-by-step.
    * Good for teaching or sharing workflows.
    * Not ideal for production code — I’d use scripts or modules instead.
    * Possible Pitfalls: 
        * It can hide state between cells and lead to bugs.
        * Harder to version control than plain .py files

* **Can you explain what a namespace is in Python, and how Python decides which variable value to use if there are multiple variables with the same name?**
    * A namespace in Python is a container that maps names (like variable or function names) to objects.
        * It’s basically how Python keeps track of what things are called and where they live.
        * Look for: name-to-object mapping, context container, label system
    * Types of Namespaces
        * There are different levels — local, enclosing, global, and built-in.
        * Might refer to LEGB rule (Local, Enclosing, Global, Built-in)
        * Look for: local scope, function scope, module-level/global scope, Python built-ins
    * How Python Resolves Names (LEGB Rule)
        * If Python sees a variable, it looks for it in the Local scope first, then Enclosing functions, then Global, and finally Built-in.”
    * It helps avoid naming conflicts and keeps variables isolated where needed.
        * Improper use can lead to bugs — like unintentionally modifying global variables from within a function.”

