# Data Engineering Interview Prep — Tiered Topic List

## 🔴 Tier 1: Required (Must Know Cold)

**Big Data Fundamentals**
- What "big data" means and why traditional tools break down
- The 5 V's: Volume, Velocity, Variety, Veracity, Value
- Structured vs semi-structured vs unstructured data
- ETL vs ELT: definitions, differences, when each is used
- The general shape of a data pipeline: ingestion → storage → processing → serving/visualization
- Batch vs streaming at a high level (use cases for each)
- OLTP vs OLAP systems
- Data lake vs data warehouse (intro level — deeper comparison lives in Tier 2)
- Distributed computing basics: why we split work across nodes, parallelism vs concurrency
- Where Hadoop/Spark fit in the big data landscape

**Python**
- OOP fundamentals: classes, inheritance, encapsulation, polymorphism
- Core data structures: list/tuple/set/dict — when to use, time complexity
- File handling: reading large files, `with` statements, CSV/JSON I/O
- Functions: lambdas, `*args`/`**kwargs`, list comprehensions
- Exception handling: try/except/else/finally, custom exceptions
- Generators and `yield` (memory-efficient processing)

**SQL**
- All JOIN types (INNER, LEFT, RIGHT, FULL, CROSS) with examples
- Aggregations: GROUP BY, HAVING vs WHERE
- Window functions: ROW_NUMBER, RANK, DENSE_RANK, LAG, LEAD, running totals
- Subqueries and basic CTEs
- Classic problems: Nth highest salary, top N per group
- UNION vs UNION ALL; DELETE vs TRUNCATE vs DROP

**NoSQL / MongoDB**
- SQL vs NoSQL tradeoffs
- Basic CRUD: insertOne, find, updateOne, deleteOne
- Document model basics; when NoSQL fits

**Data Modeling**
- Fact vs dimension tables
- Star schema basics
- Primary/foreign keys, surrogate vs natural keys

**Spark / PySpark Basics**
- What Spark is, why faster than MapReduce
- SparkSession vs SparkContext
- RDD vs DataFrame (know when to use DataFrame)
- Lazy evaluation
- Transformations vs actions (5 examples each)
- DataFrame ops: select, withColumn, filter, groupBy/agg
- Joins in PySpark
- Null handling: na.fill, na.drop
- Reading/writing CSV and JSON

**Power BI**
- Components: Desktop, Service, Gateway
- Calculated column vs measure
- Basic DAX measure
- Slicers, filters, basic dashboards

**Git & Agile**
- Branching, commits, merge vs rebase basics
- Pull requests / code review flow
- Sprint structure, standups, stories vs tasks

---

## 🟡 Tier 2: Preferred (Strong Candidates Know)

**SQL Performance**
- Indexes: when they help, when they hurt
- Query plan reading basics
- Recursive CTEs
- Correlated vs non-correlated subqueries
- ACID properties

**PySpark for ETL**
- Building a full ETL flow: read → transform → write
- Spark SQL: registering temp views, querying DataFrames as SQL
- cache() vs persist()
- Narrow vs wide transformations
- DAG concept

**File Formats**
- Parquet deeply: columnar layout, compression, predicate pushdown
- Why Parquet beats CSV/JSON for analytics
- Schema evolution basics
- Be ready to compare Parquet to another format conceptually

**Data Modeling Depth**
- Snowflake schema vs star (tradeoffs)
- SCD Type 1 vs Type 2 (Type 2 is the most common interview question)
- Normalization vs denormalization in analytics context
- Modeling a sales warehouse end-to-end

**Hive & Hadoop Concepts**
- Hadoop ecosystem components (HDFS, YARN, MapReduce)
- Hive managed vs external tables
- Partitioning vs bucketing
- Data lake vs data warehouse

**Project Walkthrough**
- Be able to walk through Project 1 (batch pipeline) confidently: ingestion source, transformations applied, storage layer, output/visualization
- Know *why* each tech choice was made

---

## 🟢 Tier 3: Stretch (Differentiators)

**Spark Optimization**
- Partitioning strategy and `repartition` vs `coalesce`
- Bucketing for join optimization
- Shuffle: what it is, why it's expensive
- Broadcast joins (when Spark uses them, how to hint)
- Data skew and mitigation (salting, AQE)
- Catalyst optimizer at a high level
- Debugging a slow Spark job (step-by-step approach)

**Modern Lakehouse**
- Delta Lake: ACID on a data lake, what problems it solves over Parquet
- Time travel
- Iceberg vs Delta at a conceptual level

**Cloud / AWS**
- IaaS vs PaaS vs SaaS
- S3 vs HDFS
- EMR — what it is, when to use
- Glue vs EMR
- Local vs cluster mode
- Cluster managers: YARN, Kubernetes, Standalone

**Scala for Spark**
- val vs var, immutability mindset
- Case classes (and why Spark loves them)
- map vs flatMap
- Pattern matching
- Higher-order functions, traits

**Pipeline Design Scenarios**
- Designing a daily S3 → PySpark → warehouse pipeline
- Handling late-arriving data
- Handling schema drift
- Batch vs streaming decision criteria
- Implementing SCD Type 2 in PySpark

---

## Suggested Prep Strategy

Lock down Tier 1 first — those are the gatekeeper questions. A wobble on JOIN types or window functions ends interviews. Tier 2 separates "passable" from "hire." Tier 3 is what gets candidates remembered — picking 1–2 stretch areas to speak fluently about (Delta Lake or Spark optimization are high-leverage picks) is more valuable than surface-level coverage of all of it.
