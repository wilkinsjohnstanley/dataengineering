# Data Lifecycle Stages

The data lifecycle describes the journey data takes from the moment it's created to the point where it's either archived or destroyed. This is a conceptual framework — not every organization implements every stage formally, but understanding the full lifecycle helps you design better pipelines and make informed decisions about how data is managed.

---

## 1. Generation

This is where data originates. Data is being generated constantly from a wide variety of sources — human activity, machines, sensors, business operations, and external systems.

Examples include user interactions on a website (clicks, searches, page views), IoT devices reporting temperature or pressure readings, financial transactions at a point of sale, application and server logs, social media posts and engagement, and manual data entry into business systems.

At this stage, the data doesn't yet live in your system — it exists at the source. The key considerations here are understanding what data is being generated, where it's coming from, what format it's in, and how frequently it's produced. These decisions directly shape how you design the ingestion layer.

Not all generated data is worth capturing. Part of designing a data system is deciding what to collect and what to ignore.

---

## 2. Collection / Ingestion

This is the process of bringing data from its source into your system. We covered this in depth in the Components notes — this is the ingestion layer.

The critical decisions at this stage are: batch or streaming? What tool handles the transport (Kafka, Sqoop, NiFi, custom scripts)? What guarantees do you need around delivery — can you tolerate duplicates, or do you need exactly-once semantics? How do you handle schema changes or malformed records from the source?

Collection also includes capturing metadata — when was this data received, where did it come from, what format is it in? This metadata becomes essential later for lineage tracking and debugging.

---

## 3. Storage

Once collected, data needs a place to live. The storage strategy depends on how the data will be used.

Raw data typically lands first in a staging area or raw zone — stored as-is, in its original format, preserving a complete record of what was received. This is your "source of truth" layer. From there, data moves through transformations into cleansed and structured zones optimized for querying and analysis.

Storage decisions include choosing between a data lake (schema-on-read, flexible, handles all formats) and a data warehouse (schema-on-write, optimized for structured analytical queries), selecting file formats (Parquet, ORC, Avro, JSON), defining partitioning strategies to make queries efficient, and setting replication and durability requirements.

Cost is a real factor at this stage. Storage is relatively cheap, but at petabyte scale it adds up — especially if you're keeping multiple copies, retaining historical snapshots, and storing data across availability zones for durability.

---

## 4. Processing / Transformation

Raw data is rarely usable as-is. This stage is about cleaning, transforming, enriching, and structuring data so it's ready for analysis.

Common processing tasks include data cleansing (handling nulls, fixing formats, removing duplicates), validation (does this record meet expected rules and constraints?), enrichment (joining with reference data — adding product names to transaction IDs, geolocating IP addresses), aggregation (rolling up granular data into summaries — daily totals, averages, counts), normalization (standardizing units, date formats, currency codes across different sources), and conforming to a target schema (mapping source fields to a dimensional model, for example).

Processing can happen in batch (scheduled jobs that process accumulated data) or in real-time (streaming jobs that transform data as it arrives). In practice, most pipelines have both — streaming for time-sensitive transformations and batch for heavier, more complex work.

This is where tools like Spark, Hive, and Tez do their work, and where orchestration tools like Airflow manage dependencies and scheduling.

---

## 5. Analysis

Once data is processed, it's ready to be queried, explored, and modeled. This stage is about extracting meaning — answering questions and generating insights.

Analysis can be ad-hoc (an analyst running exploratory SQL queries to investigate a trend), scheduled (automated reports generated daily or weekly), or model-driven (data scientists training ML models on historical data to make predictions).

The quality of analysis depends entirely on the quality of the preceding stages. If generation was incomplete, collection dropped records, storage is disorganized, or processing introduced errors, the analysis will be flawed — and those flaws may not be obvious.

---

## 6. Visualization / Consumption

Data reaches its audience. This is where insights are delivered in a form that people or systems can act on — dashboards, reports, APIs, alerts, or embedded analytics.

This stage is less about technology and more about communication. A perfectly processed dataset is worthless if the dashboard is confusing, the report is sent to the wrong people, or the API response is too slow to be useful. Understanding who consumes the data and how they use it is just as important as getting the pipeline right.

---

## 7. Archival / Retention

Not all data stays active forever. Over time, data moves from hot storage (fast, expensive, frequently accessed) to cold storage (slow, cheap, rarely accessed) or is deleted entirely.

Retention policies are driven by a combination of business need (how far back do analysts need to query?), regulatory requirements (financial data may need to be kept 7+ years, healthcare records even longer), and cost (keeping petabytes of data in hot storage indefinitely is expensive and usually unnecessary).

Archival strategies include moving older data to cheaper storage tiers (S3 Glacier, Azure Cool Storage), compressing and compacting historical partitions, and eventually purging data that's past its retention window.

Even archived data needs governance — you need to know what you're keeping, where it is, and how to retrieve it if needed.

---

## The Lifecycle is Not Always Linear

In practice, data doesn't always flow neatly from stage 1 to stage 7. Feedback loops are common: analysis reveals data quality issues that send you back to processing; new business requirements change what needs to be collected; reprocessing historical data means pulling from archival storage back into the processing layer.

The lifecycle is a useful mental model, but real pipelines are messier. Designing for that messiness — making pipelines rerunnable, keeping raw data intact, tracking lineage — is what separates a fragile pipeline from a resilient one.