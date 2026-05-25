# Activities

An **activity** is a single processing step within a pipeline. It represents one action — copy a file, run a query, evaluate a condition, iterate over a list. Pipelines are composed entirely of activities wired together by dependencies.

Activities fall into three categories: **data movement**, **data transformation**, and **control flow**.

---

## Data Movement Activities

There is exactly one data movement activity: the **Copy Activity**. It moves data from a source to a sink (destination). Despite being a single activity type, it supports 90+ connectors and handles format conversion, column mapping, and fault tolerance. Copy Activity is covered in depth in its own notes.

```json
{
    "name": "CopySalesFiles",
    "type": "Copy",
    "inputs": [{ "referenceName": "BlobCSVDataset", "type": "DatasetReference" }],
    "outputs": [{ "referenceName": "ADLSParquetDataset", "type": "DatasetReference" }],
    "typeProperties": {
        "source": { "type": "DelimitedTextSource" },
        "sink": { "type": "ParquetSink" }
    }
}
```

---

## Data Transformation Activities

These activities transform data using external compute resources. ADF dispatches the work — it doesn't run transformations itself.

| Activity | Compute Target | Use Case |
|----------|---------------|----------|
| **Data Flow** | ADF-managed Spark cluster | Visual transformations designed in ADF Studio |
| **Databricks Notebook** | Databricks cluster | Run a notebook with Spark/Python/Scala/R |
| **Databricks Jar / Python** | Databricks cluster | Run a packaged jar or Python script |
| **HDInsight Hive / Pig / Spark** | HDInsight cluster | Run Hive queries, Pig scripts, or Spark jobs |
| **Stored Procedure** | Azure SQL, Synapse, SQL Server | Execute a SQL stored procedure |
| **U-SQL** | Azure Data Lake Analytics | Run U-SQL scripts (legacy) |
| **Azure Function** | Azure Functions | Run serverless custom code |
| **Azure Batch (Custom)** | Azure Batch pool | Run arbitrary executables or scripts at scale |
| **Azure ML Execute Pipeline** | Azure ML | Trigger a machine learning pipeline |
| **Synapse Notebook** | Synapse Spark pool | Run a Synapse notebook |

Example — Databricks Notebook activity:

```json
{
    "name": "RunTransformNotebook",
    "type": "DatabricksNotebook",
    "linkedServiceName": {
        "referenceName": "DatabricksLinkedService",
        "type": "LinkedServiceReference"
    },
    "typeProperties": {
        "notebookPath": "/Shared/Transforms/clean_orders",
        "baseParameters": {
            "inputPath": "@pipeline().parameters.rawPath",
            "outputPath": "@pipeline().parameters.cleanPath"
        }
    },
    "dependsOn": [
        { "activity": "CopyRawOrders", "dependencyConditions": ["Succeeded"] }
    ]
}
```

Notice that `baseParameters` lets us pass pipeline parameters into the notebook, keeping the Databricks code generic and reusable.

---

## Control Flow Activities

Control flow activities manage the execution logic of the pipeline — branching, looping, waiting, and error handling. They don't move or transform data.

### If Condition

Evaluates a boolean expression and branches into **If True** or **If False** activity sets.

```json
{
    "name": "CheckIfFileExists",
    "type": "IfCondition",
    "typeProperties": {
        "expression": {
            "value": "@equals(activity('GetMetadata').output.exists, true)",
            "type": "Expression"
        },
        "ifTrueActivities": [
            { "name": "ProcessFile", "type": "Copy" }
        ],
        "ifFalseActivities": [
            { "name": "LogMissingFile", "type": "WebActivity" }
        ]
    }
}
```

### ForEach

Iterates over a collection and executes a set of inner activities for each item. Supports parallel execution (up to 50 concurrent iterations by default, configurable down to 1 for sequential).

```json
{
    "name": "ProcessEachFile",
    "type": "ForEach",
    "typeProperties": {
        "items": {
            "value": "@activity('GetFileList').output.childItems",
            "type": "Expression"
        },
        "isSequential": false,
        "batchCount": 20,
        "activities": [
            {
                "name": "CopyOneFile",
                "type": "Copy",
                "typeProperties": {
                    "source": {
                        "type": "BlobSource",
                        "recursive": false
                    },
                    "sink": { "type": "ParquetSink" }
                }
            }
        ]
    }
}
```

`@item()` references the current iteration element inside the ForEach body.

### Until

Repeats a set of activities until a condition evaluates to true. Requires a timeout to prevent infinite loops.

```json
{
    "name": "WaitForCompletion",
    "type": "Until",
    "typeProperties": {
        "expression": {
            "value": "@equals(variables('jobStatus'), 'Complete')",
            "type": "Expression"
        },
        "timeout": "01:00:00",
        "activities": [
            { "name": "CheckJobStatus", "type": "WebActivity" },
            { "name": "SetStatus", "type": "SetVariable" }
        ]
    }
}
```

### Switch

Routes execution based on a string expression — similar to a switch/case statement. Each case contains its own activity set, plus an optional default.

### Wait

Pauses execution for a specified duration (in seconds). Useful for rate-limiting or waiting for eventual consistency.

### Lookup

Queries a dataset and returns the result set (or first row) as output. The output can be used by downstream activities. Common for reading configuration tables or fetching parameters dynamically.

```json
{
    "name": "GetConfig",
    "type": "Lookup",
    "typeProperties": {
        "source": {
            "type": "AzureSqlSource",
            "sqlReaderQuery": "SELECT * FROM pipeline_config WHERE active = 1"
        },
        "dataset": {
            "referenceName": "ConfigTableDataset",
            "type": "DatasetReference"
        },
        "firstRowOnly": false
    }
}
```

When `firstRowOnly` is false, the output is an array accessible via `@activity('GetConfig').output.value`. This is commonly fed into a ForEach to drive dynamic pipeline behavior.

### Get Metadata

Returns metadata about a dataset — file existence, size, last modified date, child items in a folder, column structure. Essential for building dynamic, file-driven pipelines.

### Set Variable / Append Variable

**Set Variable** assigns a value to a pipeline variable. **Append Variable** adds an element to an array variable. Both are used to pass state between activities.

### Web Activity

Makes an HTTP call to a REST endpoint. Useful for triggering external systems, calling Azure Functions, or interacting with APIs. Supports GET, POST, PUT, DELETE with headers and body.

### Fail

Explicitly fails the pipeline with a custom error message and error code. Useful in validation branches — if data doesn't meet expectations, force a failure rather than silently proceeding.

```json
{
    "name": "RejectBadData",
    "type": "Fail",
    "typeProperties": {
        "message": "Input file had zero rows — aborting pipeline.",
        "errorCode": "EMPTY_INPUT"
    }
}
```

---

## Common Activity Properties

Every activity shares these properties regardless of type:

| Property | Description |
|----------|-------------|
| `name` | Unique name within the pipeline |
| `type` | Activity type identifier |
| `dependsOn` | Array of upstream dependencies with conditions |
| `policy.timeout` | Maximum run duration (default: 7 days) |
| `policy.retry` | Number of retry attempts on failure (default: 0) |
| `policy.retryIntervalInSeconds` | Wait time between retries (default: 30) |
| `userProperties` | Custom key-value pairs visible in monitoring |

```json
"policy": {
    "timeout": "00:30:00",
    "retry": 3,
    "retryIntervalInSeconds": 60,
    "secureOutput": false,
    "secureInput": false
}
```

Setting `secureInput` or `secureOutput` to true masks the activity's input/output in logs and monitoring — important when handling credentials or sensitive data.

---

## Activity Outputs

Most activities produce output that downstream activities can reference. The general pattern:

```
@activity('ActivityName').output.propertyName
```

Examples:

- `@activity('CopySalesFiles').output.rowsCopied` — number of rows the Copy Activity moved.
- `@activity('GetMetadata').output.exists` — whether a file exists.
- `@activity('GetConfig').output.value` — result set from a Lookup activity.
- `@activity('RunNotebook').output.runOutput` — return value from a Databricks notebook.

This output chaining is what turns a collection of isolated activities into a cohesive data workflow.
