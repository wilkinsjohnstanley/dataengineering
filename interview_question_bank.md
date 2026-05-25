# Data Engineering Interview Question Bank
This is not a perfect exhaustive list of all questions you might get asked. This is a set of questions covering the important topics which are most likely to come up in your interview. This is based on a conversation between InfoSys and Revature to make sure we are in alignment about what topics have been covered in training.
---

## 1. Python & Core Programming

### OOP & Language Fundamentals
1. Explain the four pillars of OOP in Python (encapsulation, inheritance, polymorphism, abstraction).
2. What is the difference between a class method, static method, and instance method?
3. How does Python implement multiple inheritance? What is the MRO (Method Resolution Order)?
4. What are dunder/magic methods? Give examples of `__init__`, `__str__`, `__repr__`.
5. What is the difference between `__new__` and `__init__`?
6. What are abstract classes and how do you implement one in Python?

### Data Structures & Collections
7. List vs Tuple vs Set vs Dict — when would you use each?
8. What is the time complexity of common list, dict, and set operations?
9. How does a Python dictionary work internally (hashing)?
10. What is a `defaultdict`, `Counter`, `OrderedDict`, `namedtuple`?
11. How do you remove duplicates from a list while preserving order?
12. Difference between shallow copy and deep copy.

### File Handling
13. How do you read a large file in Python without loading it entirely into memory?
14. Difference between `read()`, `readline()`, and `readlines()`.
15. What does the `with` statement do and why use it for file handling?
16. How would you read/write CSV and JSON files in Python?

### Functions & Functional Concepts
17. Lambda functions — what's a real use case?
18. Explain `map()`, `filter()`, and `reduce()` with examples.
19. What are `*args` and `**kwargs`?
20. What are decorators? Write a simple decorator.
21. What are generators and how do they differ from regular functions? What is `yield`?
22. List comprehension vs generator expression.

### Exception Handling
23. Walk through the `try`/`except`/`else`/`finally` structure.
24. How do you create a custom exception?
25. Difference between `Exception` and `BaseException`.

---

## 2. SQL & Advanced SQL

### Joins & Aggregations
26. Explain INNER, LEFT, RIGHT, FULL OUTER, and CROSS JOIN with examples.
27. Write a query to find the second-highest salary from an `employees` table.
28. Difference between `WHERE` and `HAVING`.
29. Difference between `GROUP BY` and `PARTITION BY`.
30. Write a JOIN query that returns employees and their department names.

### Window Functions
31. What are window functions? Name common ones.
32. Difference between `ROW_NUMBER()`, `RANK()`, and `DENSE_RANK()`.
33. Use case for `LAG()` and `LEAD()`.
34. Write a query to find the running total of sales by month.
35. Write a query to find the top 3 salaries per department.

### CTEs & Subqueries
36. CTE vs Subquery — when do you choose one over the other?
37. What is a recursive CTE? Provide an example use case.
38. Correlated vs non-correlated subqueries.

### General SQL
39. What are indexes? When do they hurt performance?
40. Difference between `UNION` and `UNION ALL`.
41. Difference between `DELETE`, `TRUNCATE`, and `DROP`.
42. What are ACID properties?

---

## 3. NoSQL (MongoDB)

43. SQL vs NoSQL — key differences and when to choose each.
44. What are the main types of NoSQL databases? (document, key-value, column, graph)
45. MongoDB CRUD basics — write examples for `insertOne`, `find`, `updateOne`, `deleteOne`.
46. Embedded documents vs references — when to use each?
47. What is sharding in MongoDB?

---

## 4. Data Modeling

48. Fact tables vs Dimension tables — key differences.
49. Star schema vs Snowflake schema — pros and cons.
50. What are Slowly Changing Dimensions (SCDs)? Explain Types 1, 2, and 3.
51. What is a surrogate key vs a natural key?
52. Normalization vs Denormalization — when do you use each in analytics?
53. What is a conformed dimension?
54. How would you model a sales data warehouse?

---

## 5. Big Data Fundamentals (Hadoop & Hive)

55. What is the Hadoop ecosystem? Name the core components.
56. What is MapReduce? Walk through a word-count example.
57. What is YARN and what role does it play?
58. What is Hive? How does it relate to Hadoop?
59. Hive managed tables vs external tables.
60. What is partitioning vs bucketing in Hive?
61. Data Lake vs Data Warehouse — key differences.

---

## 6. PySpark & Spark Fundamentals

### Core Concepts
62. What is Apache Spark? Why is it faster than MapReduce?
63. What is a `SparkSession`? How does it differ from `SparkContext`?
64. RDD vs DataFrame vs Dataset — when to use each?
65. What is lazy evaluation? Why does Spark use it?
66. Transformations vs Actions — give 5 examples of each.
67. What is the DAG in Spark?
68. Narrow vs wide transformations — examples?

### DataFrames & Spark SQL
69. How do you create a DataFrame in PySpark? (from CSV, JSON, list, RDD)
70. Difference between `select()` and `withColumn()`.
71. How do you handle nulls in PySpark? (`na.fill`, `na.drop`)
72. What is `groupBy().agg()` — give an example.
73. How do you join two DataFrames? Types of joins available.
74. What is Spark SQL? How do you register a temp view?
75. Difference between `cache()` and `persist()`.

---

## 7. Spark Advanced

76. What is partitioning in Spark? How do you control it?
77. What is bucketing and how does it help joins?
78. What is a shuffle? Why is it expensive?
79. What is a broadcast join? When does Spark use it?
80. Explain skew and how to handle it (salting, AQE).
81. What is the Catalyst optimizer?
82. Delta Lake basics — what problems does it solve over plain Parquet?
83. ACID transactions in Delta Lake — how do they work?
84. Time travel in Delta Lake — what is it?
85. Iceberg vs Delta Lake — high-level differences.

---

## 8. File Formats

86. Parquet vs JSON vs CSV — pros, cons, when to use.
87. What is a columnar format and why is it efficient for analytics?
88. What is schema evolution? How does Parquet handle it?
89. Avro vs Parquet — when to use which? <-- Avro not in our curriculum, but imagine a new tech came out and you needed to compare and contrast to parquet. Know parquet well enough to be able to compare it to something else, but don't worry specifically about Avro. Parquet is great for compression, analytical querying, and is supported by spark. It's for structured columnar data.

---

## 9. Visualization & BI

90. What is Power BI? Main components (Desktop, Service, Gateway).
91. What is DAX? Provide a simple measure example.
92. Calculated column vs measure in Power BI.
93. What is a star schema in Power BI's data model?
94. What are filters, slicers, and drill-throughs?

---

## 10. Scala & Functional Programming

95. `val` vs `var` — what's the difference?
96. What is a case class? Why is it useful in Spark?
97. What is `map` vs `flatMap`? Give an example.
98. What is pattern matching in Scala?
99. What are higher-order functions?
100. Why is immutability important in functional programming?
101. What are traits in Scala?

---

## 11. Cloud Basics (AWS)

102. IaaS vs PaaS vs SaaS — examples of each.
103. What is AWS EMR? When would you use it?
104. S3 vs HDFS — differences and use cases.
105. What is AWS Glue? How does it compare to EMR?
106. Local mode vs cluster mode in Spark — when to use each?
107. What is a cluster manager? (YARN, Kubernetes, Standalone)

---

## 12. End-to-End Pipeline Scenarios (Project-Based)

108. Walk through a batch ETL pipeline you've built (ingestion → processing → storage → visualization).
109. How would you design a pipeline to ingest daily CSV files from S3, transform with PySpark, and load into a warehouse?
110. How would you handle late-arriving data?
111. How would you handle schema changes in source data?
112. How do you decide between batch and streaming for a use case?
113. How would you optimize a slow Spark job? (walk through your debugging steps)
114. How would you implement SCD Type 2 in PySpark?
