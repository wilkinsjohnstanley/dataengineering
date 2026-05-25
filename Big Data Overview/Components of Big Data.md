# Components of Big Data

The components of big data describe the layers of a big data system — what needs to happen to go from raw data to useful output. Think of it as a pipeline: ingestion → storage → processing → analysis → visualization. In practice, the boundaries between layers aren't always crisp (Hive does both processing and analysis, for example), but this is a useful mental model.

---

## 1. Data Ingestion

This is the entry point — how data gets into the system. Ingestion must handle data from many sources, in many formats, at varying speeds.

**Two modes of ingestion:**

- **Batch ingestion** — Data is collected over a period and loaded on a schedule (e.g., hourly, nightly). Suited for large historical loads or periodic syncs. Simpler to build and manage, but introduces latency.
- **Real-time / streaming ingestion** — Data is captured and delivered as it's generated, with minimal delay. Necessary for time-sensitive use cases like fraud detection or live monitoring.

**Common ingestion tools:**

- **Apache Kafka** — Distributed event streaming platform. The standard for real-time ingestion at scale. Producers publish messages to topics; consumers read from them.
- **Apache Flume** — Designed for collecting and moving large volumes of log data into HDFS. Simpler than Kafka but less flexible.
- **Apache Sqoop** — Transfers data between relational databases (RDBMS) and Hadoop/HDFS. Used for batch ingestion of structured data from systems like MySQL, Oracle, SQL Server.
- **Apache NiFi** — Visual data flow tool for routing, transforming, and delivering data between systems. Strong on provenance tracking and ease of use.

**Key considerations:** reliability (what happens if ingestion fails?), scalability (can it keep up as volume grows?), exactly-once vs. at-least-once delivery guarantees.

---

## 2. Data Storage

Once data is ingested, it needs to be stored in a way that supports massive scale, fault tolerance, and varied data formats.

**Key storage concepts:**

- **Distributed storage** — Data is split into blocks and spread across many machines. Replication (typically 3 copies) ensures no single machine failure causes data loss.
- **Schema-on-write vs. schema-on-read** — Traditional warehouses enforce structure at write time. Data lakes store raw data and apply structure at query time, providing more flexibility.

**Common storage systems:**

- **HDFS (Hadoop Distributed File System)** — The original big data storage layer. Splits files into large blocks (default 128MB), distributes them across the cluster, and replicates for fault tolerance. Optimized for sequential reads of large files, not random access.
- **Amazon S3 / Azure Blob / Google Cloud Storage** — Cloud object storage. Increasingly replacing HDFS as the default storage layer due to cost, scalability, and separation of storage from compute.
- **HBase** — A NoSQL database built on top of HDFS for random, real-time read/write access. Used when low-latency lookups are needed alongside batch storage.

**File formats matter at this layer:**

- **CSV / JSON** — Human-readable, but inefficient at scale. No built-in compression or column pruning.
- **Parquet** — Columnar format, highly compressed, efficient for analytical queries that only need certain columns. The go-to format in most modern pipelines.
- **ORC** — Similar to Parquet, optimized for Hive. Common in Hadoop-native environments.
- **Avro** — Row-based, schema-embedded, good for streaming and data exchange between systems.

---

## 3. Data Processing

This is where the heavy lifting happens — transforming, cleaning, enriching, and aggregating raw data into something usable.

**Batch processing:**

- **MapReduce** — Hadoop's original processing engine. Splits work into Map (filter/transform) and Reduce (aggregate) phases. Reliable but slow due to writing intermediate results to disk between steps.
- **Apache Spark** — The dominant replacement for MapReduce. Processes data in-memory, making it significantly faster. Supports batch, streaming, SQL, ML, and graph processing in one framework.
- **Apache Hive** — SQL interface over big data. Translates SQL queries into MapReduce or Tez jobs. Makes big data accessible to analysts who know SQL.
- **Apache Tez** — Execution engine that optimizes DAGs (directed acyclic graphs) of tasks. Faster than MapReduce; often used as Hive's backend instead of MapReduce.

**Stream processing:**

- **Spark Streaming / Structured Streaming** — Micro-batch or continuous stream processing within Spark.
- **Apache Flink** — True event-at-a-time stream processing with strong guarantees around ordering and state.
- **Kafka Streams** — Lightweight stream processing library built into Kafka.

**Common processing tasks:** deduplication, null handling, type casting, joining datasets, aggregation, filtering, enrichment from reference data.

---

## 4. Data Analysis

Once data is processed, it needs to be queried and explored to extract insights. This layer is about enabling people (analysts, data scientists, business users) to ask questions of the data.

**Query engines:**

- **Hive** — Batch SQL queries over large datasets. Good for heavy, scheduled analytical workloads.
- **Presto / Trino** — Distributed SQL query engine designed for interactive, ad-hoc queries. Much faster than Hive for exploratory work. Can query across multiple data sources (HDFS, S3, relational DBs) without moving data.
- **Spark SQL** — SQL interface within Spark. Combines the flexibility of Spark with familiar SQL syntax.

**Analysis environments:**

- **Jupyter / Zeppelin notebooks** — Interactive environments for writing code, running queries, and visualizing results inline. Popular with data scientists and analysts.
- **SQL clients** — Tools like DBeaver, DataGrip, or cloud-native query editors for running ad-hoc queries.

**Types of analysis:**

- **Descriptive** — What happened? (reports, dashboards, aggregations)
- **Diagnostic** — Why did it happen? (drill-downs, segmentation)
- **Predictive** — What will happen? (ML models, forecasting)
- **Prescriptive** — What should we do? (optimization, recommendation engines)

---

## 5. Data Visualization / Consumption

The final layer — making results accessible to the people and systems that need them.

**Dashboards and reporting tools:**

- **Tableau** — Widely used for interactive dashboards and visual analytics.
- **Power BI** — Microsoft's BI tool, strong integration with the Microsoft ecosystem.
- **Looker** — Google's BI platform, built around a semantic modeling layer (LookML).
- **Apache Superset** — Open-source alternative for dashboards and data exploration.

**Other consumption patterns:**

- **APIs** — Exposing processed data to applications via REST or GraphQL endpoints.
- **Data feeds** — Automated exports or event streams consumed by downstream systems.
- **Embedded analytics** — Charts and reports built directly into business applications.
- **Reports and exports** — Scheduled PDF/email reports, CSV exports for stakeholders who don't use BI tools.

The goal of this layer is to close the loop: data only has value when it reaches someone who can act on it.

---

## 6. Data Governance and Security (Cross-Cutting)

This isn't a step in the pipeline — it spans all layers. Governance and security ensure that data is trustworthy, compliant, and protected.

**Data governance covers:**

- **Data quality** — Monitoring for completeness, accuracy, consistency, and timeliness. Bad data in = bad decisions out.
- **Data lineage** — Tracking where data came from, how it was transformed, and where it ended up. Critical for debugging and compliance.
- **Data cataloging** — Maintaining a searchable inventory of available datasets, their schemas, owners, and descriptions. Tools: Apache Atlas, AWS Glue Catalog, Alation.
- **Metadata management** — Storing information about the data (schemas, partitioning, statistics) so tools and users can find and understand it.

**Security covers:**

- **Authentication and authorization** — Controlling who can access what. Tools: Kerberos (authentication), Apache Ranger and Apache Sentry (fine-grained authorization and access policies).
- **Encryption** — At rest (stored data) and in transit (data moving between nodes or systems).
- **Auditing** — Logging who accessed what data and when. Required for regulatory compliance.
- **Compliance** — Meeting regulatory requirements like GDPR, HIPAA, SOX, PCI-DSS depending on industry and geography.