# Big Data Fundamentals

## What is Big Data?

Data that is too large, fast, or complex to be processed by traditional databases and tools. It's not just about volume — it's the combination of characteristics that makes it require specialized systems.

## The 5 V's of Big Data

- **Volume** — The sheer amount of data generated. We're talking terabytes to petabytes. Example: Facebook ingests hundreds of terabytes daily.
- **Velocity** — The speed at which data is generated and needs to be processed. Example: stock market transactions, IoT sensor streams, social media feeds.
- **Variety** — Data comes in many formats: structured (databases), semi-structured (JSON, XML), and unstructured (images, logs, emails).
- **Veracity** — The trustworthiness and quality of the data. Messy, incomplete, or inconsistent data is common at scale.
- **Value** — The end goal. Raw data is useless unless you can extract meaningful insights from it.

## Why Does Big Data Matter?

Traditional relational databases (RDBMS) work fine for structured, moderate-sized datasets. Big data emerged because:

- Data volumes exploded (internet, mobile, IoT)
- Businesses needed to process unstructured data, not just rows and columns
- Real-time or near-real-time processing became a requirement
- Storing everything in a single scaled-up machine became impractical — the shift to **scaling out** (distributed systems) over **scaling up** (bigger hardware)

## Types of Data

- **Structured** — Organized in rows and columns with a defined schema. Examples: relational database tables, spreadsheets, CSV files.
- **Semi-structured** — Has some organizational properties but no rigid schema. Examples: JSON, XML, log files, emails with headers.
- **Unstructured** — No predefined format. Examples: images, video, audio, free-text documents, social media posts.

Most of the world's data is unstructured. A major driver of big data tooling is the need to store and process all three types together.

## Common Sources of Big Data

- Web and clickstream data (user behavior on websites/apps)
- IoT devices and sensors (smart devices, industrial equipment, wearables)
- Social media (posts, likes, shares, comments)
- Transaction and financial data (purchases, trades, banking)
- Machine-generated logs (server logs, application logs, network traffic)
- Scientific and research data (genomics, climate, astronomy)

## Big Data Use Cases by Industry

- **Retail** — recommendation engines, demand forecasting, supply chain optimization
- **Finance** — fraud detection, risk modeling, algorithmic trading
- **Healthcare** — patient outcome prediction, drug discovery, medical imaging analysis
- **Telecom** — network optimization, churn prediction
- **Manufacturing** — predictive maintenance, quality control via sensor data

## Distributed Computing Basics

The core idea behind big data systems: instead of moving data to one powerful machine, you distribute the data across many commodity machines and bring the computation to where the data lives.

- Data is split into chunks and stored across a cluster of nodes
- Processing runs in parallel across those nodes
- If a node fails, the system can recover because data is replicated
- This is the foundation of Hadoop (HDFS + MapReduce) and Spark

## Batch vs. Real-Time (Stream) Processing

- **Batch processing** — Collect data over a period, then process it all at once. Higher latency, but efficient for large volumes. Example: nightly ETL jobs, monthly reports. MapReduce and Hive are batch-oriented.
- **Stream processing** — Process data as it arrives, in near-real-time. Lower latency, suited for time-sensitive use cases. Example: fraud alerts, live dashboards. Tools like Kafka Streams, Flink, Spark Streaming.

Most real-world architectures use a combination of both.

## Data Lakes vs. Data Warehouses

- **Data Warehouse** — Stores structured, cleaned, transformed data organized for querying and reporting. Schema-on-write (you define the structure before loading). Examples: Snowflake, Redshift, BigQuery.
- **Data Lake** — Stores raw data in any format (structured, semi-structured, unstructured) at massive scale. Schema-on-read (you apply structure when you query it). Examples: HDFS, S3-based lakes.
- **Data Lakehouse** — A newer hybrid approach combining the flexibility of a lake with the query performance and governance of a warehouse. Examples: Databricks, Delta Lake.

Data lakes are where big data tooling like Hadoop and Hive typically operate.