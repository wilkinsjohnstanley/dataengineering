# What is Azure Data Factory?

**Azure Data Factory (ADF)** is Microsoft's cloud-based ETL/ELT and data integration service. It lets us author, schedule, and orchestrate data workflows — moving and transforming data across a wide variety of sources and destinations at scale, all without managing infrastructure.

ADF is *not* a processing engine. It is an **orchestration service**. It tells other systems what to do and when to do it. The actual compute — copying bytes, running transformations, executing queries — happens on dedicated runtimes or external services that ADF coordinates.

---

## Where ADF Fits in the Data Engineering Stack

We've already worked with tools that *process* data (Spark, Python) and tools that *stream* data (Kafka). ADF occupies a different layer: it **orchestrates and integrates**.

| Tool | Role | Relationship to ADF |
|------|------|---------------------|
| **Apache Spark** | Distributed data processing engine | ADF can trigger Spark jobs (Databricks, HDInsight, Synapse) as a pipeline activity |
| **Apache Kafka** | Real-time event streaming platform | ADF can consume from Kafka as a source or write to it as a sink; Kafka handles streaming, ADF handles batch/scheduled orchestration |
| **Azure Blob / ADLS** | Cloud storage | ADF reads from and writes to these stores — they are sources and sinks, not competitors |
| **Azure SQL / Synapse** | Relational analytics engines | ADF orchestrates data movement into these systems and can trigger stored procedures within them |
| **Python scripts** | Custom transformation logic | ADF can execute Python via Azure Batch, Databricks, or Azure Functions activities |

Think of it this way: Spark is the engine, Kafka is the firehose, storage is the lake, and **ADF is the plumber** — it connects everything and controls the flow.

---

## Core Concepts at a Glance

ADF is built around a small set of interrelated concepts. Each gets its own dedicated set of notes, but here's the map:

- **Pipeline** — A logical grouping of activities that together perform a task (e.g., "ingest daily sales data").
- **Activity** — A single step within a pipeline (e.g., copy data, run a Spark job, execute a stored procedure).
- **Dataset** — A named reference to data within a data store (e.g., a specific CSV in Blob Storage, a SQL table).
- **Linked Service** — A connection string on steroids — defines how ADF connects to an external resource.
- **Integration Runtime (IR)** — The compute environment where activities actually execute.
- **Trigger** — Defines *when* a pipeline runs (schedule, event, manual).

---

## ETL vs. ELT

ADF supports both patterns:

- **ETL (Extract, Transform, Load)** — Data is transformed in flight before landing in the target. ADF's **Mapping Data Flows** support this pattern by running Spark-based transformations as part of the pipeline.
- **ELT (Extract, Load, Transform)** — Data is copied raw into the target first, then transformed in place (e.g., using SQL in Synapse or Databricks notebooks). ADF's **Copy Activity** handles the extract-and-load step, then downstream activities handle transformation.

ELT is the more common pattern in modern cloud architectures because storage is cheap and compute engines at the destination are powerful. ADF is well suited to both, but it particularly shines at ELT orchestration.

---

## ADF vs. Other Orchestration Tools

| Feature | ADF | Apache Airflow | SSIS |
|---------|-----|----------------|------|
| Deployment model | Fully managed PaaS | Self-hosted or managed (e.g., MWAA, Astronomer) | On-prem or Azure-SSIS IR |
| Pipeline authoring | GUI + JSON/ARM templates | Python DAGs | GUI + DTSX packages |
| Native Azure integration | Deep (first-party) | Via providers/plugins | Limited cloud support |
| Spark integration | Databricks, HDInsight, Synapse | Via operators | Not native |
| Cost model | Pay per activity run + DIU-hours | Compute cost of hosting | License + VM cost |
| Version control | Git integration (Azure Repos, GitHub) | Git-native (DAGs are code) | Limited |

ADF's biggest advantage is **zero-infrastructure orchestration with deep Azure-native integration**. Its biggest limitation is that complex branching logic and custom code are harder to express than in a code-first tool like Airflow.

---

## How ADF Definitions Are Stored

Everything in ADF is represented as **JSON**. When we author a pipeline in the ADF Studio UI, we're generating JSON under the hood. Here's a minimal example of what a pipeline definition looks like:

```json
{
    "name": "IngestDailySales",
    "properties": {
        "activities": [
            {
                "name": "CopySalesData",
                "type": "Copy",
                "inputs": [
                    {
                        "referenceName": "SalesCSV_Source",
                        "type": "DatasetReference"
                    }
                ],
                "outputs": [
                    {
                        "referenceName": "SalesParquet_Sink",
                        "type": "DatasetReference"
                    }
                ],
                "typeProperties": {
                    "source": {
                        "type": "DelimitedTextSource"
                    },
                    "sink": {
                        "type": "ParquetSink"
                    }
                }
            }
        ]
    }
}
```

This JSON-as-infrastructure approach means ADF pipelines can be version-controlled in Git and deployed through CI/CD — something we'll leverage heavily in real-world workflows.
