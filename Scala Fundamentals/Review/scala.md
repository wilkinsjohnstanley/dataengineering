# Unit: Scala

## Table of Contents

| Module |
| ---- |
| [Scala - Introduction](#scala-introduction) |
| [Scala - Classes and Objects](#classes-and-objects) |
| [Scala - Functional Programming](#functional-programming) |
| [Scala - Collections](#collections) |
| [Scala - JDBC](#jdbc) |
| [Scala - Exceptions](#exceptions) |
| [Scala - Intermediate](#intermediate) |
| [Scala - Advanced](#advanced) |

## Scala Introduction

[Back to top](#unit-scala)

* **Explain the features of Scala as a language**
   Scala is a high-level, compiled language which supports both functional and object-oriented programming. It is similar to Java and runs on the JVM but has a more concise and expressive syntax. Like Java, it is statically typed, and you can easily use Java libraries with Scala and vice versa.

* **What code is required to run any Scala program, and how would you execute it?**
   You must have a main method, either by declaring it yourself in a class, or by creating an object which extends `App`. You must also have the scala compiler and a JVM installed. You compile the code with `scalac NameOfClass.scala` and then run it on the JVM with `scala NameOfClass`

* **What is the difference between `val` and `var`?**
   `val` is used to declare values that are immutable and cannot be changed - like final in Java. `var` is used for declaring a mutable variable. `val` should be preferred unless there is a good reason to use `var`.

* **Explain how the type system of Scala works?**
  * Scala uses static typing and can do type inference. Static typing means that the data type of the value or variable cannot be changed, so a `String` will always be a `String`, etc. Type inference means that the data type does not need to be explicitly declared; the compiler can infer what the data type of the variable is from the context. For example, `var myPerson = new Person()`, the compiler knows that `myPerson` is of type `Person`. Due to static typing, it must always be a `Person`, we cannot change it to be an `Animal` later.

* **If you want to explicitly declare a data type, how to do that?**
   Use a colon then the data type after the variable name, like `val x: String = "hello"`

* **What are the control flow statements of Scala?**
  * `if/else if/else` statements which can be included inline as opposed to using the ternary operator.
  * `match` statements are similar to `switch` statements in other languages and can be used with any data type.
  * for-loops use the syntax `for (i <- x to y by j) ...` and can be used to iterate over things like strings and arrays.
  * We can use the `yield` keyword to create for-expressions. `while` and `do-while` are similar to other languages as well.

* **What are the numeric data types in Scala? How are strings represented? Which type represents no value?**
  * Byte, Int, Short, Long, Double, Float, Boolean. Strings are just multiple Chars in memory.
  * `Any` represents any value (any data type).
  * `Unit` represents no value and is often used for method or function return types.
  * **What is the size of an Int? a Double? (the default integer and decimal types)**
    * Int: 32bit, Double: 64bit

* **What is a tuple?**
    A tuple is a container for multiple values, which is useful for returning multiple values without needing to construct an object to store them.

* **What does it mean that a function returns `Unit` in Scala?**
  * Unit signifies no return type, it is a void function

* **How do you achieve string interpolation?**
  * `s”string interpolation with $variables”`
  * Able to embed variable refs within string literals using the `$varName` syntax.
  * 3 methods: `s`, `f`, `raw`.
    * `s` allows usage of variables directly in string, or arbitrary expression in curly braces like `${1+1}`.
    * `f` allows formatted strings similar to java printf. Type safe. Can’t pass a format string for a `double` to an `int`.
    * `raw` is similar to `s` but does not replace escape characters. `\n` prints as `\n` not a new line.

* **What's the difference between an expression and a statement?**
  * And expression involves an evaluation to a value.
  * A statement is an action.
  * `x + 5` is a statement.
  * `Print(x)` is an expression

* **What's the difference between a `while` loop and a `do-while` loop?**
  * A `while` loop executes a set of instructions as long as a certain end condition is not met.
  * A `do while` loop always performs the instructions the first time before testing the condition so it will always execute at least once.
  * A `while` loop tests the condition first and may not execute at all

* **What is a REPL?**
  * The Scala REPL (“Read-Evaluate-Print-Loop”) is a command-line interpreter that you use as a "playground" area to test your Scala code
  * **How does the Scala REPL store the results of evaluated expressions?**
    * The REPL creates variables as needed with the naming convention `res+INT` starting with res*
    * Any expression that isn't assigned to a user created variable is assigned to a res variable

* **Is Scala statically or dynamically typed?**
  * Scala is statically typed

* **Do we need to declare type for our variables in Scala? always?**
  * Generally type is inferred when creating variables.
  * There are occasions where type needs to be explicit such as within function definitions, or recursive functions

* **How does Scala relate to the JRE and JVM?**
  * Scala runs on the Java virtual machine which is a component of the Java Runtime Environment
  * **What is the JDK and what does it let us do?**
    * JDK is the Java Development Kit. It’s a dev environment for building java applications. It includes the Java Runtime Environment(JRE), and interpreter, compiler( javac), archiver (jar), doc generation tool(Javadoc)
  * **What is the JRE and what does it let us do?**
    * JRE is the Java Runtime Environment provides components needed to execute java programs including the Java Virtual Machine, core classes, and other core files.
  * **What's the name for the code written in .class files?**
    * Bytecode

* **How does Scala relate to Java?**
  * Scala provides interoperability with Java you can directly reference libraries written in either directly in Scala or Java code. Scala code can be compiled to bytecode and run on a java virtual machine. Scala merges functional programming and object-oriented programming and has syntax using curly braces similar to java

* **What is sbt?**
  * sbt is an open source build tool for scala and java similar to maven and ant for compilation, testing, dependency management, etc
  * sbt uses a specific build file where you can list dependencies. When the project is built, sbt reads the file and downloads and includes the dependencies to be used.

## Classes and Objects

[Back to top](#unit-scala)

* **What is the difference between the class and the object keywords?**
   The object keyword declares a singleton - that is, it is the only instance of its class. An object is created lazily when it is referenced. Objects are commonly created for utility methods. An object with the same name of a class is called a companion object and are used for methods and values not specific to instances of the class. If you are familiar with Java, a companion object is where you would place static methods and fields.

* **What is the difference between a class and a case class?**
  * A case class adds a few features to classes:
    * Case class constructors are `public val` fields by default
    * `apply` method created in the companion object, so case classes do not need the `new` keyword to be instantiated
    * Often used in `match` expressions for pattern matching
    * Has a copy method by default
    * `equals`, `hashCode`, and `toString` methods are generated
    * Good for modeling immutable data
    * Compared by structure (internal state) not reference address
  * **What methods get generated when we declare a case class?**
    * `apply`, `unapply`
    * `copy`
    * `equals`/`hashCode`/`toString`/accessors
    * No mutators because all constructor params are `val`
  * **What does the apply method do?**
    * it constructs the object when instantiating a case class

* **What is a case object?**
  * A case object:
    * is serializable
    * has a default `hashCode` implementation
    * used for enums and messaging features

* **What does the `sealed` keyword do?**
  * Prevents the class from being extended outside of the file in which it is declared

* **What is the significance of the Any class in Scala?**
  * Any is the superclass of all scala classes
  * When creating collections that contain different types, Any is the collection type

## Functional Programming

[Back to top](#unit-scala)

* **What is object-oriented programming? How is it different from from functional programming? How does Scala support both?**
  * OOP - Abstraction: supported with classes, traits, abstract keyword
  * OOP - Polymorphism: method overloading, overriding (use 'override' keyword)
  * OOP - Inheritance: extending classes and using traits
  * OOP - Encapsulation: public by default. use private keyword to hide
  * Functional - functions treated as first-class data types, can be declared and passed as parameters
  * Functional - Scala supports defining functions inline and passing anonymous functions

* **What is a pure function? Why is it a good practice to use pure functions?**
  * A pure function does not have any side effects, which means it does not mutate any data outside of itself. It purely takes in input and returns a certain output. Using pure functions reduces the possibility of unintended consequences from a function and makes it easier to test.
  * **What are some examples of side effects?**
    * Sending/receiving data to/from console or file. Mutating state.
  * **Why might we want to write an application using pure functions instead of impure functions?**
    * One reason is to prevent mutation/manipulation of data.
    * Code res-use
    * Pure functions are easy to test due to predictability and easier to grasp in large codebase because we don’t have to consider outside influences.

* **What does it mean that functions are first class citizens in Scala?**
  * It means functions have the same operability as other entities
  * Functions can be passed as arguments to other functions, assigned to variables, etc

* **What is a Lambda?**
  * Lambda Expression refers to an expression that uses an anonymous function instead of variable or value.
  * Lambda expressions are more convenient when we have a simple function to be used in one place.
    * These expressions are faster and more expressive than defining a whole function.
  * We can make our lambda expressions reusable for any kind of transformations.
  * It can iterate over a collection of objects and perform some kind of transformation to them.

* **What does map do?**
  * Takes an function as an argument and applies it to all elements in a collection - returns the same type of collection.
  * It is a higher order function

* **What does filter do?**
  * Filter extracts the desired elements from a collection
  * Returns a new collection containing only those elements.

* **What is a higher order function? How can it be useful?**
  * A higher order function is a function that returns another function. It can be useful as a way of achieving abstraction.

* **What is the difference between map and flatMap methods?**
  * map is used to perform an operation on each element of the collection, flatMap will flatten any nested arrays so that the result is only a 1D collection.

* **What is an anonymous function (lambdas)? If you have a List object, how could you use an anonymous function to double the values in it?**
  * Anonymous functions are functions with no name and can be passed as parameters directly. They can be written with the arrow notation for taking parameters:

    ```scala
    list.map(el => el * 2)
    ```

* **Why might we want mutable state (OOP) in our application? Why might we want immutable state (FP)?**
  * Mutable: when you want to change values after creation
  * Immutable: you might want to run concurrently because immutability helps circumvent issues with multi-threading and simplify handling collections
  * This question is open-ended, don't focus on finding the "right" answer

## Collections

[Back to top](#unit-scala)

* **What are some Scala-specific collections?**
  * `ArrayBuffer`
  * `List`
  * `Vector`
  * `Map`
  * `Set`

* **What are generics and how are they useful?**
    Generics let you take a type as a parameter. They enforce compile-time type safety and are useful specifically for collections (e.g. List[Int] will only ever be a list of integers).

* **Scala Collections: Mutable? Indexed? When to use it?**
  * By default all collections are immutable, but can import mutable versions:
  * `List`:
    * Indexed
    * Maintains order in immutable linked list.
    * Good when you want to maintain order and want to add/remove easily but not necessarily find particular element
  * `Set`:
    * Default immutable Collection of unique elements
    * Unordered
    * Used when order doesn’t matter and collection will not contain duplicate values.
    * Mutable version available
  * `Map`:
    * Default immutable used when you want to store key:value pairs
    * Mutable version available
  * `ArrayBuffer`:
    * Mutable sequence, index access
    * No immutable version
  * `Vector`
    * Indexed
    * Immutable
    * Offer constant time to access any element in list though slower than reading head of list or array
    * Much more convenient to write.
    * Currently the default implementation of immutable sequences according to doc.scala-lang.org

## JDBC

[Back to top](#unit-scala)

See [JDBC in the SQL unit](./sql.md#jdbc).

## Exceptions

[Back to top](#unit-scala)

* **What the difference between an Exception and an Error? How do you handle exceptions?**
    Exceptions are unexpected events that are potentially recoverable. Errors are serious problems that should not and cannot be recovered from. Handle exceptions with try/catch/finally blocks or duck them with the throws keyword.

## Intermediate

[Back to top](#unit-scala)

* **What is the difference between a trait and a class?**
  * A trait is like a Java interface, it defines the method signatures but no implementation or behavior for them. You can extend a trait, but you can extend multiple traits using the `with` keyword. You can also add implemented methods to traits to have them work like "mixins".

* **How do we define an auxiliary constructor?**
  * Created by defining methods named `this`.
  * Each constructor must have a different signature and must call one of the previously defined constructors.
  * A bit arbitrary as you can just set default values for the variables.

## Advanced

[Back to top](#unit-scala)

* What is a `Future`?
    A `Future` represents a value that may be available in the future, or an exception if it could not be made available. A `Future` always wraps a `Success` or `Failure` object which are `Try` types. To work with the result of the `Future`, use a callback method like `onComplete`.

* How can you achieve concurrency with Scala?
    You can use Java's Thread class or you can use Scala's `Future` by passing a block of code into the `Future` constructor. It's useful for running operations in parallel and then performing operations on the result. You can write asynchronous code that executes when the `Future` completes.
