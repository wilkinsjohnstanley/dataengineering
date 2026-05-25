# NoSQL Overview

## What is NoSQL?

**NoSQL** stands for "Not Only SQL." It refers to a broad category of database systems that store and retrieve data using models other than the traditional relational tables of SQL databases. NoSQL databases were built to handle use cases where relational databases struggle — massive scale, flexible schemas, unstructured data, and high-speed reads and writes.

Relational databases have been the dominant data storage technology for decades, and they're excellent at what they do. But as data volumes exploded and application architectures evolved (web-scale apps, microservices, real-time analytics), the rigid structure and scaling limitations of relational systems became a bottleneck. NoSQL databases emerged to address those gaps.

---

## Types of NoSQL Databases

NoSQL isn't a single technology — it's a family of approaches. The four main categories are:

**Document stores** — Data is stored as documents (typically JSON or BSON). Each document is a self-contained unit with its own structure. Documents in the same collection don't have to share the same fields. MongoDB is the most well-known document database.

**Key-value stores** — The simplest model. Every piece of data is stored as a key-value pair — think of it as a dictionary or hash map. Extremely fast for lookups by key, but limited querying by value. Examples: Redis, DynamoDB, Riak.

**Column-family stores** — Data is organized by columns rather than rows. Optimized for reading and writing large volumes of data across distributed systems. Examples: Apache Cassandra, HBase.

**Graph databases** — Data is stored as nodes and edges (relationships). Designed for data where relationships are the primary concern — social networks, recommendation engines, fraud detection. Examples: Neo4j, Amazon Neptune.

---

## SQL vs. NoSQL

There is no universal winner between SQL and NoSQL — they solve different problems. Here's how they compare:

**Data model:**
- SQL databases use tables with rows and columns. Every row in a table follows the same schema.
- NoSQL databases use flexible models (documents, key-value, graphs, wide columns). Records in the same collection can have different fields.

**Schema:**
- SQL enforces a **rigid schema**. You define your table structure upfront, and every row must conform to it. Changing the schema (adding columns, changing types) requires a migration.
- NoSQL uses a **flexible schema** (sometimes called "schema-less," though that's misleading — there's usually an implicit schema in the application code). You can add fields to a document without affecting existing documents.

**Scaling:**
- SQL databases traditionally scale **vertically** — you make a single server more powerful (more CPU, RAM, storage). Horizontal scaling (spreading data across multiple servers) is possible but complex.
- NoSQL databases are designed to scale **horizontally** — you add more servers to the cluster. Data is automatically distributed across nodes. This is why NoSQL is popular at web scale.

**Relationships:**
- SQL handles relationships natively through **joins** and **foreign keys**. Complex relationships between tables are a core strength.
- NoSQL generally avoids joins. Instead, related data is either **embedded** within a single document or managed at the application level. This trades normalization for read performance.

**Consistency:**
- SQL databases prioritize **ACID** compliance (Atomicity, Consistency, Isolation, Durability). Transactions are reliable and predictable.
- Many NoSQL databases prioritize **availability and partition tolerance** over strict consistency (the CAP theorem trade-off). Some offer tunable consistency — you choose how strict you need it to be.

**Query language:**
- SQL databases use **SQL** — a standardized, powerful query language.
- NoSQL databases each have their own query mechanisms. MongoDB uses a document-based query syntax. Cassandra has CQL (which looks like SQL but isn't). Redis uses simple commands.

**When to use SQL:**
- Structured data with well-defined relationships
- Complex queries with joins and aggregations
- Applications that need strong transactional guarantees (banking, inventory)
- Data integrity is the top priority

**When to use NoSQL:**
- Rapidly evolving schemas or unstructured/semi-structured data
- High-volume, high-velocity data (IoT, social media, logs)
- Applications that need to scale horizontally
- Read-heavy workloads where denormalization improves performance
- Document-oriented data that maps naturally to objects in code

In practice, many modern systems use both — a relational database for transactional data and a NoSQL database for other workloads. This is the **polyglot persistence** approach.
