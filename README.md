# Notes-Content
## Prep for 2026-05-20 QC:
### QC Question Banks:
 - [Apache Kafka](https://github.com/2403-Data-Engineering/Notes-Content/blob/main/Apache%20Kafka/review/kafka.md)
 - [Scala](https://github.com/2403-Data-Engineering/Notes-Content/blob/main/Scala%20Fundamentals/Review/scala.md)
 - [Spark Streaming](https://github.com/2403-Data-Engineering/Notes-Content/blob/main/Spark%20Fundamentals/Review/QC%20Question%20Bank%20-%20spark.md) - All Spark questions in here, including streaming
### Reading Questions:
 - [AI & ML](https://github.com/2403-Data-Engineering/Notes-Content/blob/main/AI%20%26%20ML%20Fundamentals/review/reading%20questions.md)
 - [Apache Kafka](https://github.com/2403-Data-Engineering/Notes-Content/blob/main/Apache%20Kafka/review/reading_questions.md)
 - [Scala](https://github.com/2403-Data-Engineering/Notes-Content/blob/main/Scala%20Fundamentals/Review/Scala%20Reading%20Questions.md)
 - [Spark Streaming](https://github.com/2403-Data-Engineering/Notes-Content/blob/main/Spark%20Streaming/review/spark-streaming-reading-questions.md)


## Previous QCs:
## Prep for 2026-05-04 QC:

 - [PowerBI & DAX](https://github.com/2403-Data-Engineering/Notes-Content/tree/main/PowerBI%20%26%20DAX/Review) - Concentrate on the powerBI visualizations and power query transformations.
 - [Open Table Formats](https://github.com/2403-Data-Engineering/Notes-Content/tree/main/Open%20Table%20Formats/review) - Delta and Iceberg
 - [RDDs](https://github.com/2403-Data-Engineering/Notes-Content/tree/main/RDDs/review) - In-memory data structures for spark operations
 - [SparkSQL & DataFrames](https://github.com/2403-Data-Engineering/Notes-Content/tree/main/Spark%20SQL%20%26%20DataFrames/review) - The core transofmation APIs
 - [Spark Fundamentals](https://github.com/2403-Data-Engineering/Notes-Content/tree/main/Spark%20Fundamentals/Review) - Review file includes fundamentals as well as advanced stuff we haven't seen yet




# Master Quiz Review

This document consolidates everything covered in detail during training. Use it as your primary study guide.

**Scope reminder:** Hadoop and Hive are covered for **historical context only** — you won't be asked about HiveQL syntax or deep internals. You should understand what these technologies *are*, what problems they solved, and the core concepts (HDFS, MapReduce, partitioning/bucketing) because they inform the modern tools we'll cover later.

---

# 1. Cloud Fundamentals (AWS)

## 1.1 Service Models: IaaS, PaaS, SaaS

The three cloud service models describe **how much of the stack the provider manages vs. you**.

| Model | What the provider manages | What you manage | Example |
|---|---|---|---|
| **IaaS** (Infrastructure as a Service) | Hardware, networking, virtualization | OS, runtime, apps, data | EC2, S3 |
| **PaaS** (Platform as a Service) | Everything up through runtime | Your app code and data | Elastic Beanstalk, RDS |
| **SaaS** (Software as a Service) | Entire stack including the app | Just your usage/data | Gmail, Salesforce |

**Rule of thumb:** moving from IaaS → SaaS, you give up control but gain convenience.

## 1.2 Regions and Availability Zones

- **Region**: A geographic area (e.g., `us-east-1` in Northern Virginia). Regions are fully isolated from each other.
- **Availability Zone (AZ)**: A physically isolated data center (or cluster of them) within a region. A region typically has 3+ AZs.
- **Why this matters**: Deploying across multiple AZs gives you **high availability** — if one AZ has an outage, the others keep running. Deploying across regions gives you **disaster recovery** and lower latency for global users.

## 1.3 Core AWS Services

**EC2 (Elastic Compute Cloud)** — Virtual servers in the cloud. You pick an instance type (CPU/RAM), an OS image (AMI), and AWS gives you a machine you can SSH into. This is pure IaaS.

**S3 (Simple Storage Service)** — Object storage. You store files ("objects") in "buckets." Massively scalable, highly durable (11 nines of durability), accessed via HTTP API. Used for backups, data lakes, static website hosting, etc. Not a file system — you can't mount it and edit files in place.

**RDS (Relational Database Service)** — Managed relational databases. AWS handles backups, patching, failover, and scaling. Supports engines like PostgreSQL, MySQL, Oracle, SQL Server. This is PaaS — you get a database endpoint and credentials, not a server to administer.

---

# 2. Linux Fundamentals

## 2.1 Navigating the File System

| Command | What it does |
|---|---|
| `pwd` | Print working (current) directory |
| `ls` | List files in current directory |
| `ls -la` | List all files (including hidden) with details |
| `cd <path>` | Change directory |
| `cd ~` | Go to home directory |
| `cd ..` | Go up one level |

**Key distinction:**
- **`/`** — root of the entire filesystem
- **`~`** — your home directory (e.g., `/home/yourname`)

## 2.2 Manipulating Files

| Command | What it does |
|---|---|
| `mkdir <name>` | Create a directory |
| `touch <name>` | Create an empty file (or update timestamp) |
| `cp <src> <dst>` | Copy a file |
| `cp -r <src> <dst>` | Copy a directory recursively |
| `mv <src> <dst>` | Move or rename |
| `rm <file>` | Delete a file |
| `rm -r <dir>` | Delete a directory recursively |
| `cat <file>` | Print file contents to terminal |

**Warning:** `rm` doesn't move things to a trash — it's gone.

## 2.3 Linux Concepts

- **Kernel**: The core of the OS — manages hardware, memory, processes. You rarely interact with it directly.
- **Shell**: The command interpreter (bash, zsh, etc.) you type commands into. It runs on top of the kernel.
- **OS**: The whole package — kernel + shell + utilities + libraries.
- **RAM vs. Disk**: RAM is fast but volatile (gone when powered off). Disk is slower but persistent.

---

# 3. Dimensional Modeling

This is the deepest topic in the quiz. Expect questions on grain, star vs. snowflake, and SCDs especially.

## 3.1 Core Concepts

**Dimensional modeling** is a design approach for organizing data to make analytical querying simple and fast. Popularized by **Ralph Kimball**. The core idea: separate data into **facts** (things that happened) and **dimensions** (the context around what happened).

**OLTP vs. Dimensional:**
- **OLTP (transactional)** databases are optimized for individual operations (insert/update/delete). They're heavily **normalized** to eliminate redundancy.
- **Dimensional models** are optimized for analytical queries. They're intentionally **denormalized** to minimize joins.
- Same tools (RDBMS), different goals.

## 3.2 Fact Tables vs. Dimension Tables

**Fact tables** store measurable events — what happened.
- Each row = one business event at the declared grain
- Contains **numeric measures** (revenue, quantity, duration)
- Contains **foreign keys** pointing to dimension tables

**Dimension tables** describe the entities involved in those events — who/what/where/when/how.
- Rows represent instances of business entities (products, customers, stores, dates)
- Columns are **descriptive attributes** (names, categories, addresses, tiers)
- Typically wide and flat

**Measure vs. attribute:**
- A **measure** is a numeric value that gets aggregated (sum, avg, count).
- A **dimension attribute** is a descriptive value used to filter, group, or label.

## 3.3 Grain

The **grain** of a fact table is the precise definition of what one row represents — e.g., "one line item on a receipt" or "one package shipped."

**Why grain is the most important decision:**
The grain determines which dimensions attach to the fact table, which measures belong on it, and what questions it can answer. An unclear or inconsistent grain causes miscounts. If you think the grain is "one transaction" but it's actually "one line item," you'll overcount transactions whenever someone buys more than one product. The numbers look plausible but are wrong — that's what makes grain mistakes dangerous.

## 3.4 Star Schema vs. Snowflake Schema

**Star schema** — each dimension is a single **flat, denormalized table**. All descriptive attributes live directly on the dimension. The fact table sits in the center with dimensions radiating outward.

**Snowflake schema** — dimensions are **normalized**, broken into sub-tables. Hierarchies (product → subcategory → category → department) are split into separate tables joined by foreign keys.

**Comparison:**

| | Star | Snowflake |
|---|---|---|
| **Query simplicity** | Simple, fewer joins | Complex, deeper join chains |
| **Query performance** | Faster | Slower |
| **Storage** | Some redundancy | No redundancy |
| **Hierarchy changes** | Update every affected row | Update one row in the parent table |
| **BI tool compatibility** | Excellent (Tableau, Power BI expect this) | More awkward |
| **Analyst friendliness** | High | Lower |

**Which is more common?** **Star schema, by far.** Storage savings from snowflaking are rarely worth the added complexity, especially since modern columnar formats (Parquet, ORC) compress repeated values efficiently anyway.

**When is snowflaking the right call?** When a hierarchy changes frequently. Reassigning all New York stores from "Northeast" to "Atlantic" in a star schema requires updating every affected row. In a snowflake, you update one row in the region table and every store picks up the change through the join.

## 3.5 Query Pattern

Every analytical query against a dimensional model follows the same shape:

> Join fact to dimensions → filter on dimension attributes → group by dimension attributes → aggregate fact measures.

## 3.6 Keys: Natural vs. Surrogate

- **Natural key** — an identifier from the source system (e.g., `CUST-5001`).
- **Surrogate key** — a system-generated integer that uniquely identifies a row in the dimension table.

**Why surrogate keys?** They're stable, compact, and **required for SCD Type 2** — when a dimension record is versioned, the natural key appears on multiple rows and can't serve as a primary key. The surrogate gives each version a unique identifier so fact rows can point to a specific version.

## 3.7 Slowly Changing Dimensions (SCDs)

SCDs define how to handle dimension attributes that change over time (a customer moves, a product gets recategorized, an employee changes roles). The strategy determines whether historical reports reflect what things looked like **at the time of the event** or **only what they look like now**.

### SCD Type 1 — Overwrite
- **How:** Overwrite the old value with the new one. No history preserved.
- **Use when:** History doesn't matter. Typos, data entry corrections, fixing bad values.
- **Downside:** Historical fact rows now link to the updated value — past sales appear under the customer's *new* city, not the city they lived in at purchase time.

### SCD Type 2 — Add a New Row
- **How:** Keep the old row, insert a new row with a **new surrogate key**. Add tracking columns: `effective_date`, `expiration_date`, `is_current`.
- **Use when:** You need accurate historical reporting. Customer location, employee department, product category.
- **Why it works:** Fact rows loaded before a change point to the old surrogate key; new fact rows point to the new surrogate key. Historical queries automatically get the correct version.
- **Tracking columns typically added:**
  - `effective_date` — when this version became active
  - `expiration_date` — when it was superseded (often `9999-12-31` for current rows)
  - `is_current` — boolean flag for the active version

### SCD Type 3 — Add a Column
- **How:** Add a new column alongside the current one to hold the previous value. One row per entity.
- **Use when:** Only one level of history ("current vs. previous") is needed.
- **Limitation:** Only captures **one prior state**. If the value changes again, the oldest prior value is lost.

**Can one dimension use different SCD types for different columns?** Yes. SCD type is a per-attribute decision. A customer table might use Type 1 for a corrected phone number and Type 2 for loyalty tier changes.

**Which type matters most?** **Type 2** — most common in production, most complex to implement, and the most likely to introduce bugs if handled incorrectly.

## 3.8 Other Dimensional Concepts

**Denormalization** — intentionally storing redundant data on wide dimension tables (repeating "Electronics" on every electronics product row) to eliminate joins. Redundancy cost is negligible at dimension-table scale.

**Conformed dimensions** — dimension tables shared across multiple fact tables. Enables cross-process analysis: a product dimension used by both a sales fact table and a returns fact table lets you calculate return rates by product category.

**Bridge tables** — resolve **many-to-many relationships** that don't fit the fact-dimension model (e.g., students in multiple courses, where each course has multiple students). Sits between two dimensions without duplicating fact rows.

**Date dimension** — a pre-built dimension table with calendar attributes (day of week, month, quarter, fiscal year, is_holiday) so every query can join to them without recomputing. Makes time-based grouping consistent across all fact tables.

---

# 4. Big Data

## 4.1 What is Big Data? The 5 V's

Big Data refers to datasets too large or complex to be handled by traditional data processing tools. It's characterized by five V's:

- **Volume** — the sheer amount of data
- **Velocity** — the speed at which data is generated and must be processed
- **Variety** — different data types (structured, semi-structured, unstructured) from different sources
- **Veracity** — the quality and trustworthiness of the data
- **Value** — the ability to turn data into actionable insight

## 4.2 Hadoop (High-Level Context)

**Hadoop** is an open-source framework for distributed storage and processing of large datasets across clusters of commodity hardware. It was the dominant big data platform of the 2010s and is now largely superseded by cloud-native tools — but its ideas live on everywhere.

**Three core components:**

1. **HDFS (Hadoop Distributed File System)** — a distributed file system that stores data across many machines.
2. **YARN (Yet Another Resource Negotiator)** — a cluster resource manager that allocates CPU and memory to jobs.
3. **MapReduce** — a programming model for processing data in parallel across the cluster.

### HDFS Architecture (high-level)

- **NameNode** — the master; manages the filesystem namespace and tracks where blocks are stored.
- **DataNodes** — the workers; actually store the data blocks.
- **Fault tolerance** — every block is **replicated** (default: 3 copies) across different DataNodes. If a DataNode fails, the data is still available elsewhere.

### YARN (high-level)

Introduced in Hadoop 2.0 to separate resource management from job scheduling. Key pieces: ResourceManager (master), NodeManager (per-node worker), ApplicationMaster (manages a specific job's lifecycle), and Container (a unit of allocated resources).

## 4.3 MapReduce (High-Level Context)

MapReduce is a programming model that processes large datasets by breaking work into two phases that run in parallel:

1. **Map phase** — processes input records and emits intermediate key-value pairs.
2. **Shuffle & sort** — the framework groups all values with the same key together.
3. **Reduce phase** — aggregates the grouped values and produces the final output.

**Workflow:** input splits → map tasks → shuffle/sort → reduce tasks → output to HDFS.

**Why it mattered:** it let you process massive datasets on cheap commodity hardware by moving computation *to the data* (instead of pulling data to a central processor).

**Why it's been replaced:** slow (writes intermediate results to disk between stages), clunky API, hard to write. Modern tools like Spark keep the programming model but run in memory and expose much nicer APIs.

## 4.4 Hive (High-Level Context)

**Hive** is a data warehouse layer that sits on top of Hadoop. It lets you query HDFS data using SQL-like syntax. Behind the scenes, Hive originally translated those queries into MapReduce jobs.

**Key ideas:**
- **Schema on read** — data is stored as raw files in HDFS; the schema is applied when you query, not when you load. (Contrast with traditional RDBMS: schema on write.)
- **LOAD once, SELECT many** — Hive is meant for analytical workloads, not transactional ones. It supports SELECT well; INSERT/UPDATE/DELETE are limited and don't have full ACID guarantees.
- **Hive Metastore** — stores metadata about tables: schemas, column types, partition info, file locations. The actual data lives in HDFS.

**Managed vs. External tables:**
- **Managed** — Hive owns the data. Drop the table, the files are deleted too.
- **External** — Hive only owns the metadata. Drop the table, the files stay in HDFS.

## 4.5 Partitioning and Bucketing

These are two techniques for organizing data within a table to make queries faster. The concepts generalize well beyond Hive — you'll see them in Spark, BigQuery, Snowflake, and most modern big data tools.

### Partitioning

- **What it is:** physically splitting a table's data into **subdirectories** based on the value of a column. For example, partitioning a sales table by `year` creates directories like `year=2022/`, `year=2023/`, `year=2024/`.
- **Why:** when a query filters on the partition column (`WHERE year = 2024`), the engine reads only that directory instead of scanning the whole table — this is called **partition pruning**.
- **Good candidates:** low-cardinality columns that appear frequently in WHERE clauses — year, date, country, state, region.
- **Bad candidates:** high-cardinality columns (like user_id or timestamp to the second) — you'd get millions of tiny partitions, which hurts performance instead of helping.

### Bucketing

- **What it is:** splitting data into a fixed number of **files** based on a hash of a column's value. Instead of subdirectories, you get files like `000000_0`, `000001_0`, ..., `00000N_0` inside the table directory.
- **Why:** speeds up joins and aggregations by reducing **shuffling** — if two tables are bucketed the same way on their join key, matching rows land in the same buckets and can be joined without a full shuffle.
- **Good candidates:** high-cardinality columns (user_id, transaction_id, timestamp) where partitioning would create too many partitions.
- **Can you bucket without partitioning?** Yes. Bucketing was developed in part to solve the "over-partitioning" problem — too many partitions create more overhead than they save.

### Data Skew

**Skew** happens when one partition or bucket has vastly more data than the others. It matters because parallel processing is only as fast as its slowest worker — if one bucket has 90% of the data, the other workers finish quickly and sit idle while the overloaded one grinds on. Skew is a common real-world cause of slow big data jobs.

### Partition vs. Bucket — Quick Comparison

| | Partition | Bucket |
|---|---|---|
| **Physical layout** | Subdirectory per value | Fixed number of files in the directory |
| **Best for** | Low-cardinality filter columns | High-cardinality join/aggregation columns |
| **Number** | One per distinct value (unbounded) | Fixed at table creation |
| **Improves** | Filter queries (partition pruning) | Joins and aggregations (reduces shuffle) |

---

# 5. Quick-Reference Checklist

Before the quiz, make sure you can answer these cold:

**AWS**
- Define IaaS, PaaS, SaaS with an example of each
- Difference between a Region and an Availability Zone, and why it matters
- What EC2, S3, and RDS each are

**Linux**
- Difference between `/` and `~`
- Basic file commands: `ls`, `cd`, `mkdir`, `cp`, `mv`, `rm`, `cat`

**Dimensional Modeling**
- Fact vs. dimension table (contents, role, shape)
- What grain is and why getting it wrong is dangerous
- Star vs. snowflake — pros, cons, which is more common
- The three SCD types and when to use each
- Why SCD Type 2 needs surrogate keys

**Big Data**
- The 5 V's
- The three core Hadoop components and what each does
- How HDFS achieves fault tolerance (replication)
- The phases of a MapReduce job
- What Hive is (SQL on HDFS, schema on read, load-once/read-many)
- Managed vs. external tables
- Partitioning vs. bucketing — what each is, when to use it, what problem it solves
- What data skew is and why it hurts performance
"# dataengineering" 
