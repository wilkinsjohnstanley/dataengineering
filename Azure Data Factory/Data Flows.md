# Data Flows

**Data Flows** bring visual, code-free data transformation to ADF. Instead of dispatching work to an external compute (Databricks, Synapse), we design transformations directly in ADF Studio using a drag-and-drop canvas. Under the hood, ADF compiles the visual logic into **Spark code** and runs it on a managed Spark cluster via the Azure Integration Runtime.

---

## Two Flavors

### Mapping Data Flows

The primary data flow type. Designed for production ETL/ELT workloads:

- Full transformation capabilities: joins, aggregations, pivots, window functions, derived columns, conditional splits, and more.
- Runs on auto-scaled Spark clusters managed by ADF.
- Supports schema drift — handles evolving source schemas without breaking.
- Can process data at scale (terabytes).

### Wrangling Data Flows (Power Query)

A lighter-weight option based on the **Power Query** engine (same engine as Excel and Power BI):

- Designed for data preparation and exploration.
- Familiar M language under the hood.
- More limited transformation set compared to mapping data flows.
- Better suited for smaller datasets and ad-hoc prep.

Mapping data flows are what we'll focus on — they're the standard choice for engineered data pipelines.

---

## Data Flow Structure

A mapping data flow is a directed graph of **transformations** connected by data streams. Every flow starts with at least one **source** and ends with at least one **sink**.

```
Source (CSV in ADLS)
    │
    ▼
Filter (amount > 0)
    │
    ▼
Derived Column (total = quantity * price)
    │
    ▼
Aggregate (SUM(total) GROUP BY region)
    │
    ▼
Sink (Parquet in ADLS)
```

### Source Transformation

Defines where data enters the flow. Supports the same connectors as Copy Activity — ADLS, Blob, SQL, Cosmos DB, etc. Each source reads from a dataset (standalone or inline).

```
Source settings:
- Dataset: ADLSSalesCSV
- Sampling: None (process all rows) or debug sampling
- Schema drift: Allow (accept columns not in the schema)
```

### Sink Transformation

Defines where data exits. A single data flow can write to multiple sinks (e.g., write clean data to a lake and rejected rows to an error table).

Sink options:

- **Update method** — Insert, update, delete, upsert. For database sinks, controls how rows are applied.
- **Pre/Post SQL scripts** — Run SQL before or after writing (e.g., truncate staging table).
- **Optimize** — Control output file partitioning: single partition, round robin, hash, key-based, or dynamic expression.

---

## Transformation Types

### Row Modifier Transformations

| Transformation | Purpose |
|---------------|---------|
| **Filter** | Keep rows matching a boolean condition |
| **Sort** | Order rows by one or more columns |
| **Alter Row** | Mark rows for insert, update, delete, or upsert (used with database sinks) |
| **Assert** | Validate data quality rules; flag or fail on violations |

### Schema Modifier Transformations

| Transformation | Purpose |
|---------------|---------|
| **Derived Column** | Create new columns or modify existing ones using expressions |
| **Select** | Rename, reorder, or drop columns |
| **Aggregate** | Group by + aggregate functions (SUM, COUNT, AVG, MIN, MAX, etc.) |
| **Pivot** | Row values → column headers |
| **Unpivot** | Column headers → row values |
| **Flatten** | Expand nested arrays/structs into rows |
| **Window** | Window functions (ROW_NUMBER, RANK, LAG, LEAD, running totals) |
| **Surrogate Key** | Generate auto-incrementing integer keys |
| **Rank** | Assign rank based on sort criteria |
| **Stringify** | Convert complex types (arrays, structs) to strings |
| **Parse** | Parse JSON, XML, or delimited text from a string column |

### Multiple Input/Output Transformations

| Transformation | Purpose |
|---------------|---------|
| **Join** | Inner, outer, cross, and custom join of two streams |
| **Union** | Combine two or more streams with the same schema (UNION ALL) |
| **Lookup** | Left outer join with broadcast optimization for small reference datasets |
| **Exists** | Semi-join — keep rows where a match exists in another stream |
| **Conditional Split** | Route rows to different output streams based on conditions (like a CASE statement for streams) |

---

## Expression Language

Data flow expressions are written in a Spark-derived syntax available in the expression builder. They look similar to SQL functions but with some differences.

Examples:

```
// Derived column: calculate total
quantity * unitPrice

// Conditional logic
iif(region == 'US', amount * 1.0, amount * exchangeRate)

// String manipulation
lower(trim(customerName))

// Date functions
addMonths(orderDate, 3)
dayOfWeek(orderDate)

// Null handling
coalesce(middleName, '')
isNull(email)

// Regex
regexReplace(phone, '[^0-9]', '')

// Type conversion
toInteger(stringColumn)
toTimestamp(dateString, 'yyyy-MM-dd')
```

The expression builder in ADF Studio provides autocomplete, inline documentation, and a data preview — helpful for iterating on logic.

---

## Debug Mode

Data Flows support **debug mode** — an interactive Spark cluster that lets us preview data at each transformation step without running the full pipeline.

- Click **Data Flow Debug** toggle to start a debug cluster (takes 5-7 minutes for cold start, or instant with TTL).
- Each transformation shows a **Data Preview** tab with sample data flowing through.
- Modify transformation logic and preview results immediately.
- Debug cluster is billed per minute, so turn it off when not actively developing.

This is the primary development workflow for data flows — build iteratively, preview at each step, then run the full pipeline.

---

## Execution in Pipelines

Data Flows run within pipelines as the **Data Flow Activity**:

```json
{
    "name": "TransformSalesData",
    "type": "ExecuteDataFlow",
    "typeProperties": {
        "dataflow": {
            "referenceName": "CleanAndAggregateSales",
            "type": "DataFlowReference"
        },
        "compute": {
            "coreCount": 16,
            "computeType": "General"
        },
        "traceLevel": "Fine",
        "staging": {
            "linkedService": {
                "referenceName": "StagingBlobLS",
                "type": "LinkedServiceReference"
            },
            "folderPath": "staging"
        }
    }
}
```

- **compute** — Override the IR's default compute size for this specific data flow run.
- **traceLevel** — `None`, `Fine`, `Coarse`. Fine generates detailed Spark execution metrics and data previews for each transformation (useful for debugging, heavier on logging).
- **staging** — Required when sources or sinks need staged access (e.g., Synapse PolyBase).

Data flow parameters can be mapped from pipeline parameters, making flows reusable across different contexts.

---

## Performance Optimization

### Partitioning

Spark distributes data across partitions for parallel processing. Data flows let us control partitioning at each transformation:

- **Default** — Let Spark decide (usually fine).
- **Round Robin** — Distribute evenly across N partitions.
- **Hash** — Partition by hash of specified columns (good before joins or aggregations on those columns).
- **Key** — One partition per distinct value of the specified column(s). Watch out for data skew.
- **Single Partition** — Force all data into one partition. Use only for small datasets or when output must be a single file.

### Broadcast Joins

For joins where one side is small (< 200 MB), data flows automatically **broadcast** the small side to all Spark nodes. We can also force or disable broadcasting:

- **Auto** — Spark decides based on size estimates.
- **Fixed: broadcast left/right** — Force one side to be broadcast.
- **Off** — Always use shuffle join.

### Sink Optimization

When writing to files, control the number of output files:

- Use **Single partition** to produce one file (slower write but convenient for consumers).
- Use **Hash or Key partitioning** by a column like `date` to produce one file per partition value.
- Use **Optimize > Set Partitioning** on the sink to override upstream partitioning.

---

## Data Flows vs. Databricks

Both run Spark under the hood. When do we choose which?

| Consideration | Data Flows | Databricks |
|--------------|-----------|------------|
| Development style | Visual / no-code | Code (Python, Scala, SQL) |
| Complexity ceiling | Moderate — most standard ETL patterns | High — arbitrary code, ML, streaming |
| Debugging | Built-in data preview | Notebook cells with full Spark UI |
| Unit testing | Limited | Full testing frameworks |
| Version control | JSON definitions in Git | Notebooks or repos in Git |
| Cost | Managed Spark (can't tune cluster config deeply) | Full cluster control, spot instances, autoscaling |
| Startup time | 5-7 min cold start (mitigated by TTL) | Depends on cluster config |

Data flows are a good fit for teams that want visual ETL within ADF without managing a separate Spark environment. For complex transformations, custom libraries, or workloads that justify a dedicated Spark platform, Databricks is the stronger choice. Many organizations use both — data flows for simpler transformations, Databricks for heavy-duty processing.
