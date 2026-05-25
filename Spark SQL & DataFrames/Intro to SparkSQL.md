# Data Abstractions & Spark SQL — Introduction

## What Are Data Abstractions in Spark?

Spark gives you multiple ways to represent and work with distributed data. These are its **data abstractions** — APIs that hide the complexity of distributed computing behind familiar programming patterns.

There are three, in order of evolution:

1. **RDDs (Resilient Distributed Datasets)** — Spark's original API. Low-level, untyped, maximum control. You work with raw objects and define every operation explicitly.
2. **DataFrames** — Higher-level, structured API. Data is organized into named columns (like a database table or a Pandas DataFrame). This is what you'll use most.
3. **Datasets** — Typed version of DataFrames, available in Scala and Java only. Not covered in this module (covered in Week 6 with Scala).

Each abstraction builds on the one before it. DataFrames are implemented on top of RDDs, but with a query optimizer (Catalyst) that RDDs don't have.

## Where Does Spark SQL Fit?

Spark SQL is not a separate tool — it's the engine underneath DataFrames. When you write:

```python
df.select("name").filter(df.age > 30).groupBy("department").count()
```

...you're using Spark SQL. The DataFrame API **is** the Spark SQL API.

You can also write raw SQL strings:

```python
df.createOrReplaceTempView("employees")
spark.sql("SELECT department, COUNT(*) FROM employees WHERE age > 30 GROUP BY department")
```

Both approaches go through the same execution engine and produce identical results. The DataFrame API and the SQL string interface are two ways to express the same operations.

## Why Both RDDs and DataFrames?

| | RDDs | DataFrames |
|---|---|---|
| **Level** | Low-level | High-level |
| **Schema** | No schema — raw objects | Named columns with types |
| **Optimization** | None — runs exactly as written | Catalyst optimizer rewrites your query |
| **Use when** | Custom logic, unstructured data, legacy code | Structured data, SQL-like operations, most workloads |

In practice, DataFrames are the default for nearly everything. RDDs still matter for understanding how Spark works under the hood and for edge cases where you need fine-grained control.

## What's Covered in This Section

- **RDDs**: How they work, transformations vs. actions, key-value operations, shared variables
- **DataFrames**: Creating them, common operations, aggregations

By the end of this section, you should be comfortable working with both abstractions and understand when to reach for each one.