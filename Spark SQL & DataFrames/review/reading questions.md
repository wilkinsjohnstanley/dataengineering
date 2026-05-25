# Reading Questions: Spark SQL & DataFrames

Use these questions to guide your reading. You don't need to write full answers — just enough notes to discuss each one. Questions are roughly in the order the topics appear in the readings.

---

## What Spark SQL actually is

1. What are the three data abstractions Spark provides, and which one will we use most?
2. Is "Spark SQL" a separate tool or a separate database? If not, what is it?
3. What's the relationship between the DataFrame API and Spark SQL? Are they two different things or the same thing?
4. If `df.filter(...).groupBy(...).count()` and an equivalent `spark.sql("SELECT ...")` query produce identical results, what does that tell you about how Spark executes them?
5. When would you reach for RDDs instead of DataFrames?

---

## Creating DataFrames

6. Name at least four different sources you can create a DataFrame from.
7. What does `inferSchema=True` do when reading a CSV, and what are the downsides of relying on it?
8. When would you want to define an explicit schema instead of letting Spark infer one?
9. What's the purpose of `createOrReplaceTempView`? What does it let you do that you couldn't do before calling it?
10. What do `printSchema()`, `show()`, and `count()` each tell you about a DataFrame?

---

## Transforming data with the DataFrame API

11. What's the difference between `filter` and `where`? When would you use one over the other?
12. Why can't you use Python's `and` / `or` to combine filter conditions? What do you use instead, and what's the rule about parentheses?
13. What does `withColumn` do? What happens if you call it with a column name that already exists?
14. How is `when().otherwise()` similar to a SQL `CASE WHEN` expression?
15. Why is method chaining (e.g. `.filter(...).join(...).groupBy(...)`) considered the idiomatic PySpark style? What makes it possible?

---

## Joins

16. What are the main join types available, and what does each one return? (Focus on inner, left, right, outer, semi, anti.)
17. When the join key has the same column name in both DataFrames, what's the simplest way to write the join? What changes when the column names differ?

---

## Aggregations

18. What does `groupBy().agg()` do conceptually? What happens to the rows that share a group value?
19. Why is calling `.alias()` on aggregate results almost always a good idea?
20. List at least five aggregate functions from `pyspark.sql.functions`. What does each do?
21. How would you count only the rows that meet a certain condition within a group (e.g., count of "active" users per department)? What's the SQL equivalent of this pattern?
22. How can you aggregate across an entire DataFrame without grouping? What does the result look like?