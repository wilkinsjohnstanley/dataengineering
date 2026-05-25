# Scala for Spark — Reading Questions

## Foundations

1. What is the difference between `val` and `var`, and why does the default matter for distributed computing?
2. What does `object` do in Scala, and what Java/Python concept does it replace?
3. What does it mean that Scala is "expression-oriented"? Give an example using `if`.
4. What is `Unit`, and when do you see it?

## Flow Control

5. What does `match` do, and what's the role of `_` in a match expression?
6. What is a `for` comprehension, and what keyword turns a `for` loop into one?
7. Why is `while` discouraged in idiomatic Scala?

## Functions

8. What's the difference between a method (`def`) and a function value (lambda)?
9. When can you use the underscore (`_`) shorthand, and when can't you?

## Collections

10. Why is prepending to a `List` (`::`) fast but appending (`:+`) slow?
11. What's the difference between `map("key")` and `map.get("key")`?
12. What is a tuple, how do you access its elements, and why do tuples matter for Spark?

## SBT and Spark Integration

13. What does `%%` do in a `libraryDependencies` entry, and why does it matter?
14. What does `import spark.implicits._` enable, and why must it come *after* the SparkSession is created?
15. What is the "Task not serializable" error, and what causes it?

## Case Classes

16. What does the `case` keyword generate for you automatically?
17. Since case classes are immutable, how do you produce a modified version of an instance?
18. Why does Spark love case classes? What do they provide for typed Datasets?

## Functional Programming for Spark

19. What's the difference between `map` and `flatMap`?
20. What is `Option`, what are its two possible values, and name two ways to handle one.
21. What does it mean to "destructure" a tuple or case class in a `match`?