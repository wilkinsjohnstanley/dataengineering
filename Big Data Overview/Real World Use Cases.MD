# Big Data Components — Real-World Use Cases

These walkthroughs trace a real-world scenario through each layer of a big data system: ingestion → storage → processing → analysis → visualization → governance.

---

## Use Case 1: E-Commerce Order Pipeline

**The event:** A customer searches for headphones, browses a few options, adds one to their cart, and checks out.

### Ingestion

Multiple data streams are firing off at once. The clickstream data (every page view, search, click) is streaming in real-time through something like Kafka. The order transaction itself hits the backend application database. Meanwhile, inventory systems, payment processors, and shipping APIs are all generating their own events.

Some of this is real-time (order placed, payment confirmed). Some is batched (a nightly sync of updated product catalog data from suppliers via Sqoop).

### Storage

The raw clickstream logs and event data get dumped into a data lake (HDFS or S3) — stored as-is, probably in JSON or Avro format. The structured order and payment data also lands in the lake but may additionally live in a transactional database.

Over time, processed and cleaned versions get written out in Parquet or ORC format for efficient querying downstream.

### Processing

Spark or Hive jobs clean and join the data — connecting the clickstream to the order, enriching it with product details, calculating metrics like time-to-purchase, flagging returns or suspicious transactions.

A streaming job might run in parallel to update inventory counts in near-real-time as orders come in.

### Analysis

Analysts query the processed data: What's our conversion rate this week? Which product categories are trending? What's the average time between first visit and purchase?

Data scientists build recommendation models — "customers who bought X also bought Y" — trained on historical purchase and browsing data.

### Visualization / Consumption

Dashboards in Tableau or Power BI show daily revenue, conversion funnels, and inventory levels. The recommendation model feeds back into the website — that "You might also like" section. Automated alerts fire if inventory drops below a threshold. Finance gets a scheduled report on daily sales.

### Governance / Security

Payment data (credit cards, addresses) is encrypted and access-restricted under PCI-DSS compliance. Data lineage tracks how the raw clickstream was transformed into the conversion rate metric. A data catalog lets analysts discover what datasets are available without having to ask around.

---

## Use Case 2: Rideshare App (Uber/Lyft)

**The event:** A rider opens the app, requests a ride from downtown to the airport, gets matched with a driver, completes the trip, and rates the driver.

### Ingestion

This scenario is streaming-heavy. From the moment the app opens, data is flowing. GPS pings come in from both rider and driver devices every few seconds. The ride request itself generates an event with pickup and dropoff locations, timestamps, and rider preferences. Driver availability and location updates are streaming continuously across the entire fleet. When a rider is paired with a driver, that's another event. Surge pricing is being computed in real-time based on supply and demand in the area. And throughout the trip — ride started, route changes, ride completed, payment processed, rating submitted — events keep firing.

All of this streams through Kafka or a similar platform. Some supplementary data is batch-ingested — things like map and road network updates, driver background check results, and historical trip data from partner cities.

### Storage

The raw event streams land in a data lake (S3, HDFS). GPS traces alone generate enormous volume — millions of drivers pinging every few seconds, 24/7.

Real-time state like driver locations and active trips lives in a fast-access store like Redis or HBase for low-latency lookups. Historical trip data gets written to the lake in Parquet format for batch analysis. Map and geospatial reference data is stored separately and joined during processing.

### Processing

Multiple processing jobs run simultaneously.

On the real-time side, a streaming job continuously updates driver supply and rider demand by geographic zone, feeding the surge pricing model. Another matches riders to drivers based on proximity, estimated arrival time, and driver ratings.

On the batch side, nightly Spark jobs aggregate trip data — total rides by city, average trip duration, driver earnings, rider wait times. ETL jobs clean and join trip records with payment data, ratings, and route information.

ML pipelines train models on historical data to predict demand by area and time of day, optimize routing, and estimate arrival times (ETAs).

### Analysis

Analysts and operations teams query the processed data: Where are our highest-demand zones? What's the average wait time by city and time of day? Which drivers are consistently rated below threshold? How accurate are our ETA predictions?

Data scientists refine pricing models, test new matching algorithms, and analyze rider retention and churn patterns.

### Visualization / Consumption

Internal dashboards show real-time ride volume, surge zones, and driver utilization. The driver app consumes data directly — navigation, earnings summaries, performance scores. The rider app shows ETA, fare estimates, and driver info, all pulled from processed data in real-time. Automated city and regulatory reports export ride volume, safety incidents, and accessibility compliance by jurisdiction. Executive reports summarize revenue, growth, and operational efficiency on a weekly or monthly basis.

### Governance / Security

Rider and driver personal data — names, phone numbers, payment info, home addresses — is encrypted and access-controlled. Location data is especially sensitive since trip history can reveal where people live, work, and travel; access is tightly restricted and anonymized for analytics where possible. Regulatory compliance varies by city and country, covering data retention policies, driver background check requirements, and accessibility reporting. Audit trails track who accessed what data and when, especially around sensitive rider and driver information. Data lineage tracks how raw GPS pings become the "average wait time" metric that leadership sees on a dashboard.

---

## Use Case 3: Banking — Daily Risk and Regulatory Reporting

**The event:** A bank processes millions of transactions throughout the day — deposits, withdrawals, transfers, loan payments, credit card charges. At end of day, all of this data needs to be consolidated, validated, and transformed into regulatory reports that must be ready before markets open the next morning.

### Ingestion

This is a batch-dominated pipeline. Throughout the day, transactions are recorded in the bank's core operational databases (mainframes, OLTP systems). At a scheduled cutoff time, the day's data is extracted in bulk — typically via Sqoop or custom ETL scripts pulling from Oracle, DB2, or SQL Server into the data lake.

Other batch feeds arrive on their own schedules: loan portfolio snapshots from lending systems, market data and reference rates from external providers, counterparty and credit exposure data from risk systems. Some of these are flat files (CSVs, fixed-width) dropped on SFTP servers and picked up by NiFi or a similar ingestion tool.

There is minimal streaming in this pipeline. Real-time fraud detection exists but is a separate system — this pipeline is about accuracy and completeness, not speed.

### Storage

Raw extracts land in a staging area in the data lake, typically on HDFS or S3. Everything is versioned by business date — yesterday's snapshot is preserved alongside today's so that any report can be reproduced later if questioned by regulators.

Processed data is written in Parquet or ORC format, organized into well-defined layers: raw, cleansed, conformed, and reporting. The reporting layer feeds the final outputs. Reference data like currency codes, counterparty IDs, and regulatory lookup tables is stored separately and versioned carefully since a change in a reference table can alter report outputs.

### Processing

Overnight batch jobs do the heavy lifting. Spark or Hive jobs run in a carefully orchestrated sequence — typically managed by a workflow scheduler like Apache Airflow or Oozie.

The processing chain looks something like: validate incoming data for completeness and quality, cleanse and standardize formats, join transactions with account and customer master data, apply business rules to calculate risk metrics (exposure, capital ratios, loan loss provisions), aggregate to the required reporting granularity, and run reconciliation checks to make sure the numbers balance end to end.

If a job fails or a quality check doesn't pass, the pipeline halts and alerts the operations team. There's no room for silent errors — regulators don't accept "the data was wrong" as an excuse.

### Analysis

Risk analysts review the processed outputs before they're submitted. They're looking for anomalies — unexpected spikes in exposure, positions that don't reconcile, missing counterparty records. Queries run against the reporting tables in Hive or Presto to investigate and explain variances.

On a longer cycle, quantitative analysts use the historical data to back-test risk models, validate assumptions, and refine capital requirement calculations.

### Visualization / Consumption

The primary consumers are regulatory reports — structured filings submitted to bodies like the Federal Reserve, OCC, or ECB in prescribed formats. These aren't dashboards; they're formal documents with specific templates and deadlines.

Internally, risk dashboards summarize the bank's exposure, capital adequacy, and liquidity positions for senior management. Finance teams consume aggregated data for P&L reporting. Audit teams access historical snapshots to verify that past reports were produced correctly.

### Governance / Security

This is where governance is most critical of any of our three use cases. Every transformation must be traceable — regulators can ask "how did you arrive at this number?" and the bank must be able to show the full lineage from raw transaction to final report.

Access controls are strict and role-based. Not everyone can see customer account data, and access to sensitive financial positions is restricted to specific teams. All data access is logged for audit purposes.

Data retention policies are dictated by regulation — some data must be kept for 7+ years. Encryption is mandatory for personally identifiable information and financial records, both at rest and in transit. SOX, Basel III, and BCBS 239 compliance requirements shape how the entire pipeline is designed and operated.

---

## Comparison

These three scenarios highlight different patterns:

| | E-Commerce | Rideshare | Banking |
|---|---|---|---|
| **Dominant ingestion pattern** | Mix of batch and streaming | Heavily streaming | Almost entirely batch |
| **Data variety** | Mostly structured + clickstream | Geospatial + event streams + structured | Structured, with some flat file feeds |
| **Real-time requirements** | Moderate (inventory, fraud) | Critical (matching, pricing, ETA) | Minimal (separate fraud system) |
| **Processing emphasis** | Batch ETL, recommendations | Real-time streaming + batch analytics | Orchestrated overnight batch jobs |
| **Governance focus** | Payment compliance (PCI-DSS) | Location privacy, regulatory variation | Heaviest — full lineage, audit trails, multi-year retention |

Together they show that the same six-layer framework applies regardless of industry, but the weight and complexity shifts depending on the use case.