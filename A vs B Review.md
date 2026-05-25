# Data Engineering: Why Pick One vs Another

Quick reference for common decision points. Each entry focuses on the *why*, not the *what*.

---

## Star vs Snowflake Schema

**Star**: denormalized dimensions, one join from fact to dim.
**Snowflake**: normalized dimensions, dims split into sub-dims (more joins).

**Pick star when**: query performance matters most, BI tools are consuming it, storage is cheap, dims are relatively small. This is the default for analytics.

**Pick snowflake when**: dimensions are huge and have significant redundancy, storage cost is real, or dimensions change in ways where normalization genuinely reduces update pain.

**Key tradeoff**: query simplicity/speed (star) vs storage efficiency/normalization (snowflake). In modern cloud warehouses, storage is cheap and joins are expensive — star usually wins.

---

## Partitioning vs Bucketing

**Partitioning**: physically splits data into directories by column value (e.g., `/year=2024/month=03/`). Each partition is a separate folder.
**Bucketing**: hashes a column into a fixed number of files within a partition.

**Pick partitioning for**: columns with low-to-medium cardinality that you filter on frequently (date, region, event_type). Enables partition pruning — readers skip whole folders.

**Pick bucketing for**: high-cardinality columns used in joins or aggregations (user_id). Enables bucket-level joins without shuffles, and gives predictable file sizes.

**Use both together**: partition by date, bucket by user_id within each partition.

**Key tradeoff**: partitioning helps *filter* queries; bucketing helps *join/aggregate* queries. Over-partitioning (too many tiny partitions) is a classic mistake.

---

## Broadcast vs Shuffle Joins

**Broadcast join**: small table is sent in full to every executor; large table stays put.
**Shuffle join**: both tables get repartitioned by join key across the network.

**Pick broadcast when**: one side is small enough to fit in executor memory (Spark default threshold ~10MB, often tuned to 100MB-1GB). Avoids the network shuffle entirely.

**Pick shuffle when**: both sides are large. No way around moving data.

**Key concept**: shuffles are the most expensive operation in distributed processing. If you can broadcast, you should. Watch for: skewed keys (one key dominates → one executor does all the work), and `BroadcastTimeout` errors when the "small" side is bigger than expected.

---

## ETL vs ELT

**ETL**: Transform before loading into the warehouse. Classic on-prem pattern.
**ELT**: Load raw, then transform inside the warehouse using its compute.

**Pick ETL when**: target system is compute-limited (traditional warehouses), data must be cleaned/PII-stripped before landing, or compliance requires transformation in a controlled middle layer.

**Pick ELT when**: using a modern cloud warehouse/lakehouse with cheap, scalable compute (Snowflake, BigQuery, Databricks). Keeps raw data available for reprocessing, lets analysts use SQL.

**Key shift**: ELT became dominant because cloud warehouses decoupled storage and compute. Reprocessing raw data is now feasible, which is huge for fixing bugs and adding new transformations later.

---

## Scala vs Python (PySpark)

**Scala**: Spark's native language. Runs on the JVM directly.
**Python (PySpark)**: Python API that calls into the JVM.

**Pick Scala when**: maximum performance matters (UDFs especially), working with the lower-level Spark APIs, or the team already knows JVM ecosystems. Type safety catches bugs at compile time.

**Pick Python when**: team skills lean data science/Python, integrating with ML libraries (pandas, scikit-learn), or rapid prototyping. Most DataFrame operations have near-identical performance to Scala because they compile to the same Catalyst plan.

**Key concept**: the performance gap mostly shows up in **Python UDFs**, which serialize data between JVM and Python processes. Using built-in DataFrame functions or pandas UDFs (Arrow-based) closes most of the gap.

---

## Spark on YARN vs Kubernetes vs Standalone

**YARN**: Hadoop's resource manager. Mature, integrates with HDFS and the Hadoop ecosystem.
**Kubernetes**: Container orchestrator. Cloud-native, language-agnostic.
**Standalone**: Spark's built-in cluster manager. Simple, no extra infrastructure.

**Pick YARN when**: already running Hadoop, need tight HDFS integration, or running multi-tenant workloads with established Hadoop tooling.

**Pick Kubernetes when**: cloud-native shop, want unified infra across services (not just Spark), need elastic scaling, or want to avoid Hadoop entirely.

**Pick Standalone when**: dedicated Spark cluster, simplicity matters, or learning/dev environments.

**Key trend**: industry is moving from YARN to Kubernetes as Hadoop usage declines and cloud-native becomes default.

---

## NoSQL: Document vs Key-Value vs Wide-Column vs Graph

| Type | Examples | Shape | Best For |
|---|---|---|---|
| Document | Mongo, Couchbase | JSON-like docs | Flexible schemas, content/catalog data, when access patterns vary |
| Key-Value | Redis, DynamoDB | Simple key → value | Caches, session stores, ultra-low-latency lookups by known key |
| Wide-Column | Cassandra, HBase | Sparse rows with many columns | Time-series, high write throughput, known query patterns at huge scale |
| Graph | Neo4j | Nodes + edges | Relationship-heavy data: social networks, fraud, recommendations |

**Pick document when**: data is naturally hierarchical, schema evolves, you query by varied fields.

**Pick key-value when**: you only ever look up by a known key, latency is critical.

**Pick wide-column when**: massive write volume, queries are well-defined upfront, time-series or event data.

**Pick graph when**: the *relationships* are the query (friends-of-friends, shortest path, fraud rings). SQL can do this but performance degrades badly past 2-3 join hops.

**Pick SQL (not NoSQL) when**: you need ACID transactions, complex ad-hoc analytical queries, or relational integrity. NoSQL is not "better than SQL" — it's optimized for different access patterns.

---

## SCD Types (1 vs 2 vs 3)

Slowly Changing Dimensions — how to handle dimension data that changes over time.

**Type 1**: overwrite. No history kept.
- Use when: history doesn't matter (typo fixes, current-state-only reporting).

**Type 2**: add a new row with a version/effective-date. Full history preserved.
- Use when: you need to query historical state ("what was the customer's address when this order was placed?"). Most common type for serious analytics.

**Type 3**: add a column for previous value. Limited history (usually one prior value).
- Use when: only the most recent change matters and you want to compare old vs new in one row. Rarely used in practice.

**Key concept**: Type 2 is the workhorse. The cost is more rows and more complex queries (must filter on `is_current` or date ranges). Type 1 is fine for things where history is noise.

---

## MapReduce vs Spark

**MapReduce**: writes intermediate results to disk between every stage.
**Spark**: keeps intermediate results in memory when possible; uses a DAG to optimize across stages.

**Pick Spark when**: anything iterative (ML, graph algorithms), interactive analytics, anything where latency matters. Effectively the default for new work.

**Pick MapReduce when**: legacy systems, extremely large jobs where memory is the bottleneck and you need to fit in tight resource constraints. Mostly historical at this point.

**Key concept**: Spark's in-memory model is 10-100x faster for typical workloads. MapReduce is largely a teaching tool now — understanding it helps explain *why* Spark was built.

---

## Batch vs Stream

**Batch**: process bounded data at scheduled intervals (hourly, daily).
**Stream**: process unbounded data continuously as it arrives.

**Pick batch when**: latency tolerance is hours/days, large historical recomputations, simpler to reason about and debug, cost matters (batch is cheaper per unit of data).

**Pick streaming when**: business needs sub-minute freshness (fraud detection, real-time dashboards, alerting), or event-driven downstream systems.

**Key concepts**:
- Streaming is *harder*: late-arriving data, out-of-order events, exactly-once semantics, state management.
- "Micro-batch" (Spark Structured Streaming) sits in between — small frequent batches that feel like streaming.
- Most orgs need both. Don't stream just because it sounds modern; latency requirements should drive the choice.

---

## Data Lake vs Data Warehouse vs Lakehouse

**Data Warehouse**: structured, schema-on-write, optimized for SQL analytics. Snowflake, Redshift, BigQuery.
**Data Lake**: raw files (Parquet, JSON, etc.) in object storage, schema-on-read, holds any data type. S3, ADLS, GCS.
**Lakehouse**: lake storage + warehouse features (ACID transactions, schema enforcement, time travel) via table formats like Delta or Iceberg. Databricks, modern Snowflake.

**Pick warehouse when**: BI/SQL analytics is the primary workload, data is structured, governance and performance matter most.

**Pick lake when**: storing raw/semi-structured data (logs, images, JSON), ML/data science workloads, cost-sensitive long-term storage.

**Pick lakehouse when**: you want both — SQL analytics *and* ML on the same data without copying between systems. This is where most new architectures are landing.

**Key concept**: the lakehouse exists because the lake-vs-warehouse split forced teams to maintain two copies of data and two pipelines. Table formats (Delta, Iceberg) brought warehouse-grade reliability to lake storage.