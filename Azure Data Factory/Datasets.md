# Datasets

A **dataset** is a named reference to data within a data store. It doesn't contain data itself — it points to data and describes its structure. Think of it as a typed pointer: it knows *where* the data lives (via a linked service), *what format* it's in, and optionally *what schema* it has.

Every Copy Activity requires at least one input dataset (source) and one output dataset (sink). Transformation activities like Lookup and Get Metadata also reference datasets.

---

## Dataset Structure

A dataset definition includes:

- **linkedServiceName** — Which connected data store this dataset points to.
- **type** — The format/connector type (e.g., `DelimitedText`, `Parquet`, `AzureSqlTable`, `Json`).
- **typeProperties** — Format-specific settings like file path, table name, compression, delimiters.
- **schema** — Optional column definitions with names and data types.
- **parameters** — Optional parameters that make the dataset dynamic.

```json
{
    "name": "SalesCSV",
    "properties": {
        "linkedServiceName": {
            "referenceName": "AzureBlobStorageLS",
            "type": "LinkedServiceReference"
        },
        "type": "DelimitedText",
        "typeProperties": {
            "location": {
                "type": "AzureBlobStorageLocation",
                "container": "raw-data",
                "folderPath": "sales/2025",
                "fileName": "daily_sales.csv"
            },
            "columnDelimiter": ",",
            "rowDelimiter": "\n",
            "firstRowAsHeader": true,
            "quoteChar": "\"",
            "escapeChar": "\\"
        },
        "schema": [
            { "name": "order_id", "type": "String" },
            { "name": "customer_id", "type": "String" },
            { "name": "amount", "type": "Decimal" },
            { "name": "order_date", "type": "DateTime" }
        ]
    }
}
```

---

## Common Dataset Types

### File-based datasets

| Type | Format | Typical Store |
|------|--------|---------------|
| `DelimitedText` | CSV, TSV, pipe-delimited | Blob Storage, ADLS, S3, SFTP |
| `Parquet` | Apache Parquet | Blob Storage, ADLS, S3 |
| `Json` | JSON / JSON Lines | Blob Storage, ADLS, HTTP |
| `Avro` | Apache Avro | Blob Storage, ADLS |
| `Orc` | Apache ORC | Blob Storage, ADLS |
| `Excel` | .xlsx | Blob Storage, ADLS |
| `Binary` | Any (opaque bytes) | Blob Storage, ADLS, SFTP |

### Database datasets

| Type | Store |
|------|-------|
| `AzureSqlTable` | Azure SQL Database |
| `AzureSqlDWTable` | Azure Synapse Analytics (dedicated pool) |
| `SqlServerTable` | On-premises SQL Server |
| `AzureTableStorage` | Azure Table Storage |
| `CosmosDbSqlApiCollection` | Cosmos DB (SQL API) |
| `MongoDbV2Collection` | MongoDB / Cosmos DB (Mongo API) |

For database datasets, `typeProperties` typically specifies a table name or a query rather than file paths:

```json
{
    "name": "OrdersTable",
    "properties": {
        "linkedServiceName": {
            "referenceName": "AzureSQLLinkedService",
            "type": "LinkedServiceReference"
        },
        "type": "AzureSqlTable",
        "typeProperties": {
            "schema": "dbo",
            "table": "Orders"
        },
        "schema": [
            { "name": "OrderId", "type": "int" },
            { "name": "CustomerId", "type": "nvarchar" },
            { "name": "Total", "type": "decimal" },
            { "name": "OrderDate", "type": "datetime" }
        ]
    }
}
```

---

## Parameterized Datasets

Hardcoding file paths and table names into datasets creates a new dataset for every source. **Dataset parameters** solve this — we define a single dataset with placeholders and supply values at runtime from the pipeline.

Dataset definition with parameters:

```json
{
    "name": "DynamicParquetDataset",
    "properties": {
        "linkedServiceName": {
            "referenceName": "ADLSLinkedService",
            "type": "LinkedServiceReference"
        },
        "type": "Parquet",
        "typeProperties": {
            "location": {
                "type": "AzureBlobFSLocation",
                "fileSystem": "curated",
                "folderPath": {
                    "value": "@dataset().folderPath",
                    "type": "Expression"
                },
                "fileName": {
                    "value": "@dataset().fileName",
                    "type": "Expression"
                }
            }
        },
        "parameters": {
            "folderPath": { "type": "String" },
            "fileName": { "type": "String" }
        },
        "schema": []
    }
}
```

When this dataset is referenced in a Copy Activity, we pass parameter values:

```json
"inputs": [
    {
        "referenceName": "DynamicParquetDataset",
        "type": "DatasetReference",
        "parameters": {
            "folderPath": "@pipeline().parameters.sourceFolderPath",
            "fileName": "@pipeline().parameters.sourceFileName"
        }
    }
]
```

This one dataset definition can now point to any Parquet file in ADLS, driven entirely by pipeline parameters. This is the standard pattern — avoid creating one dataset per file or table.

---

## Schema Handling

Datasets can define schemas explicitly or leave them empty for **schema drift** scenarios.

**Explicit schema** — Column names and types are declared in the dataset. ADF validates data against this schema and uses it for column mapping in the Copy Activity. Good for well-known, stable sources.

**No schema (schema-on-read)** — The schema array is left empty `[]`. ADF infers structure at runtime. This is the right choice for:

- Sources where the schema changes frequently.
- Generic datasets parameterized across many different files or tables.
- Mapping Data Flows, which handle schema inference internally.

We can import a schema into a dataset from the ADF Studio UI by clicking **Import Schema** — it reads sample data from the linked service and populates the schema definition. This is convenient but optional.

---

## Datasets vs. Inline Datasets

Starting with Mapping Data Flows and some newer activity types, ADF supports **inline datasets** — where the dataset configuration is embedded directly in the activity rather than defined as a separate reusable object.

- **Standalone dataset** — Defined as a top-level resource, reusable across multiple activities and pipelines.
- **Inline dataset** — Defined within the activity itself, not reusable.

Standalone datasets are the standard approach for Copy Activities and most production pipelines. Inline datasets reduce clutter for one-off data flow sources/sinks where reuse isn't needed.

---

## Relationship to Other Concepts

```
Linked Service  ──defines connection──►  Data Store (Blob, SQL, etc.)
      │
      ▼
   Dataset  ──points to specific data──►  File, Table, Collection
      │
      ▼
   Activity  ──reads/writes data──►  Pipeline execution
```

A dataset always references exactly one linked service. Multiple datasets can share the same linked service (e.g., several datasets pointing to different tables in the same SQL database). Activities reference datasets to know what data to act on.
