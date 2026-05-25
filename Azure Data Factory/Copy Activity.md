# Copy Activity

The **Copy Activity** is ADF's built-in data movement engine. It reads from a source, optionally transforms the data in flight, and writes to a sink (destination). It supports 90+ connectors and handles format conversion, schema mapping, and fault tolerance — all without writing code.

Copy Activity runs on the Integration Runtime and is the workhorse of most ADF pipelines.

---

## Basic Structure

```json
{
    "name": "CopyOrdersToDataLake",
    "type": "Copy",
    "inputs": [
        {
            "referenceName": "SQLOrdersDataset",
            "type": "DatasetReference"
        }
    ],
    "outputs": [
        {
            "referenceName": "ADLSParquetOrdersDataset",
            "type": "DatasetReference"
        }
    ],
    "typeProperties": {
        "source": {
            "type": "AzureSqlSource",
            "sqlReaderQuery": "SELECT * FROM orders WHERE order_date = '@{pipeline().parameters.runDate}'"
        },
        "sink": {
            "type": "ParquetSink",
            "storeSettings": {
                "type": "AzureBlobFSWriteSettings"
            },
            "formatSettings": {
                "type": "ParquetWriteSettings"
            }
        },
        "enableStaging": false
    }
}
```

Every Copy Activity has three main sections: **source**, **sink**, and optional settings that control behavior.

---

## Source Configuration

The source defines where data comes from and how to read it. Configuration varies by connector type.

### Database Sources

```json
"source": {
    "type": "AzureSqlSource",
    "sqlReaderQuery": "SELECT order_id, customer_id, amount FROM orders WHERE order_date >= '2025-01-01'",
    "queryTimeout": "00:10:00",
    "isolationLevel": "ReadCommitted"
}
```

- **sqlReaderQuery** — Custom SQL query. If omitted, ADF reads the entire table defined in the dataset.
- **sqlReaderStoredProcedureName** — Alternative: call a stored procedure that returns a result set.
- **queryTimeout** — Maximum wait time for the query to execute.
- **partitionOption** — Enable parallel reads by partitioning the source query (e.g., by hash, range, or dynamic range on a column).

### File Sources

```json
"source": {
    "type": "DelimitedTextSource",
    "storeSettings": {
        "type": "AzureBlobStorageReadSettings",
        "recursive": true,
        "wildcardFolderPath": "sales/2025/*",
        "wildcardFileName": "*.csv",
        "enablePartitionDiscovery": false
    },
    "formatSettings": {
        "type": "DelimitedTextReadSettings",
        "skipLineCount": 0
    }
}
```

- **recursive** — Read files in subdirectories.
- **wildcardFolderPath / wildcardFileName** — Pattern matching across folders and files.
- **fileListPath** — Point to a text file containing a list of file paths to copy (useful for selective ingestion).
- **enablePartitionDiscovery** — Automatically detect Hive-style partition columns from folder paths (e.g., `/year=2025/month=01/`).

---

## Sink Configuration

The sink defines the destination and write behavior.

### File Sinks

```json
"sink": {
    "type": "ParquetSink",
    "storeSettings": {
        "type": "AzureBlobFSWriteSettings",
        "copyBehavior": "PreserveHierarchy"
    },
    "formatSettings": {
        "type": "ParquetWriteSettings",
        "maxRowsPerFile": 1000000,
        "fileNamePrefix": "orders_"
    }
}
```

- **copyBehavior** — `PreserveHierarchy` (keep folder structure), `FlattenHierarchy` (all files into one folder), `MergeFiles` (combine into one file).
- **maxRowsPerFile** — Split output into multiple files by row count. Useful for downstream parallel processing.

### Database Sinks

```json
"sink": {
    "type": "AzureSqlSink",
    "writeBehavior": "upsert",
    "upsertSettings": {
        "useTempDB": true,
        "keys": ["order_id"]
    },
    "preCopyScript": "TRUNCATE TABLE staging.orders",
    "tableOption": "autoCreate",
    "sqlWriterStoredProcedureName": null
}
```

- **writeBehavior** — `insert` (default) or `upsert` (merge based on key columns).
- **preCopyScript** — SQL executed before data is written. Common for truncate-and-reload patterns.
- **tableOption** — `autoCreate` creates the target table if it doesn't exist, inferring schema from the source.
- **sqlWriterStoredProcedureName** — Route each batch through a stored procedure for custom write logic.

---

## Column Mapping

By default, Copy Activity maps columns by name (source column "order_id" maps to sink column "order_id"). We can define explicit mappings for renaming, reordering, or type conversion.

```json
"translator": {
    "type": "TabularTranslator",
    "mappings": [
        {
            "source": { "name": "OrderID", "type": "Int32" },
            "sink": { "name": "order_id", "type": "Int64" }
        },
        {
            "source": { "name": "CustID", "type": "String" },
            "sink": { "name": "customer_id", "type": "String" }
        },
        {
            "source": { "name": "TotalAmt", "type": "Decimal" },
            "sink": { "name": "amount", "type": "Decimal" }
        }
    ],
    "typeConversion": true,
    "typeConversionSettings": {
        "allowDataTruncation": false,
        "treatBooleanAsNumber": false
    }
}
```

For file-to-file copies without explicit mapping, we can use **schema drift** support — Copy Activity passes through all columns dynamically, even if the schema isn't predefined.

---

## Performance Tuning

### Data Integration Units (DIUs)

**DIUs** control the compute power allocated to a Copy Activity. More DIUs = more parallel read/write threads. The range is 2 to 256, with a default of `Auto` (ADF scales based on source/sink pair).

```json
"typeProperties": {
    "source": { },
    "sink": { },
    "dataIntegrationUnits": 32
}
```

ADF bills per DIU-hour, so there's a cost/speed tradeoff. Auto mode is a reasonable starting point; tune manually for large-scale or latency-sensitive copies.

### Parallel Copies

Controls the number of concurrent threads within the Copy Activity:

```json
"parallelCopies": 16
```

This is distinct from DIUs. DIUs are the total compute envelope; parallel copies control thread concurrency within that envelope.

### Staged Copy

For certain source-sink combinations (especially when crossing networks or when the source doesn't natively support the sink format), we can enable **staging** through an intermediate Blob Storage or ADLS account:

```json
"enableStaging": true,
"stagingSettings": {
    "linkedServiceName": {
        "referenceName": "StagingBlobLS",
        "type": "LinkedServiceReference"
    },
    "path": "staging-container/copy-staging"
}
```

Staging is required when using **PolyBase** or **COPY statement** to load into Azure Synapse — the data lands in staging storage first, then bulk-loads into the warehouse.

---

## Fault Tolerance

Copy Activity can handle bad rows gracefully instead of failing the entire operation.

```json
"typeProperties": {
    "source": { },
    "sink": { },
    "enableSkipIncompatibleRow": true,
    "redirectIncompatibleRowSettings": {
        "linkedServiceName": {
            "referenceName": "ErrorLogBlobLS",
            "type": "LinkedServiceReference"
        },
        "path": "error-logs/incompatible-rows"
    }
}
```

- **enableSkipIncompatibleRow** — Skip rows that can't be written to the sink (type mismatches, constraint violations).
- **redirectIncompatibleRowSettings** — Write skipped rows to a separate location for later review.

We can also set thresholds:

```json
"validateDataConsistency": true,
"logSettings": {
    "enableCopyActivityLog": true,
    "copyActivityLogSettings": {
        "logLevel": "Warning",
        "enableReliableLogging": true
    },
    "logLocationSettings": {
        "linkedServiceName": { "referenceName": "LogBlobLS", "type": "LinkedServiceReference" },
        "path": "copy-logs"
    }
}
```

**Data consistency validation** compares source and sink after the copy to verify row counts and, for file copies, file sizes and checksums.

---

## Copy Activity Output

After execution, the Copy Activity produces structured output accessible to downstream activities:

| Property | Description |
|----------|-------------|
| `rowsRead` | Total rows read from source |
| `rowsCopied` | Total rows written to sink |
| `rowsSkipped` | Rows skipped due to incompatibility |
| `throughput` | Copy throughput in KBps |
| `dataRead` | Bytes read from source |
| `dataWritten` | Bytes written to sink |
| `copyDuration` | Duration of the copy in seconds |

Access via: `@activity('CopyOrdersToDataLake').output.rowsCopied`

This output is invaluable for logging, validation, and conditional branching — e.g., skip downstream processing if zero rows were copied.
