# Pipelines

A **pipeline** is the fundamental unit of orchestration in ADF. It's a logical grouping of **activities** that together perform a complete unit of work — for example, ingesting a set of files, transforming them, and loading results into a data warehouse.

Pipelines don't process data themselves. They define *what* should happen, *in what order*, and *under what conditions*.

---

## Pipeline Structure

Every pipeline is a JSON document with a name and a collection of activities. At its simplest:

```json
{
    "name": "IngestCustomerData",
    "properties": {
        "activities": [
            {
                "name": "CopyFromBlob",
                "type": "Copy",
                "dependsOn": [],
                "typeProperties": { }
            },
            {
                "name": "RunCleanupNotebook",
                "type": "DatabricksNotebook",
                "dependsOn": [
                    {
                        "activity": "CopyFromBlob",
                        "dependencyConditions": ["Succeeded"]
                    }
                ],
                "typeProperties": {
                    "notebookPath": "/Shared/cleanup_customers"
                }
            }
        ],
        "parameters": {},
        "variables": {},
        "annotations": []
    }
}
```

Key structural elements:

- **activities** — The ordered list of steps. Execution order is governed by `dependsOn`, not by array position.
- **dependsOn** — Declares dependencies between activities. Supports conditions: `Succeeded`, `Failed`, `Completed`, `Skipped`.
- **parameters** — Inputs passed to the pipeline at runtime (immutable within the run).
- **variables** — Mutable values that can be set and modified during execution.
- **annotations** — Tags for organization and filtering in the ADF UI.

---

## Activity Dependencies and Execution Flow

Activities within a pipeline form a **directed acyclic graph (DAG)** based on their `dependsOn` declarations. ADF evaluates the graph and runs independent branches in parallel automatically.

```
CopyFileA ──┐
             ├──► TransformAll ──► LoadToWarehouse
CopyFileB ──┘
```

In this example, `CopyFileA` and `CopyFileB` run in parallel. `TransformAll` waits for both to succeed before starting. This is expressed via:

```json
{
    "name": "TransformAll",
    "dependsOn": [
        { "activity": "CopyFileA", "dependencyConditions": ["Succeeded"] },
        { "activity": "CopyFileB", "dependencyConditions": ["Succeeded"] }
    ]
}
```

**Dependency conditions** give us control over error handling paths:

| Condition | Meaning |
|-----------|---------|
| `Succeeded` | Previous activity completed without error |
| `Failed` | Previous activity threw an error |
| `Completed` | Previous activity finished (success or failure) |
| `Skipped` | Previous activity was skipped due to an unmet condition |

This lets us build patterns like "on failure, send an alert email" by chaining a notification activity with a `Failed` dependency.

---

## Parameters

**Parameters** make pipelines reusable. They are defined on the pipeline and supplied at runtime — by a trigger, a manual run, or a parent pipeline.

Definition:

```json
{
    "name": "IngestByDate",
    "properties": {
        "parameters": {
            "ingestionDate": {
                "type": "String",
                "defaultValue": "2025-01-01"
            },
            "sourceContainer": {
                "type": "String"
            }
        },
        "activities": [ ]
    }
}
```

Supported parameter types: `String`, `Int`, `Float`, `Bool`, `Array`, `Object`.

Parameters are referenced inside activities using ADF's expression language:

```
@pipeline().parameters.ingestionDate
```

We can use these expressions in dataset properties, activity settings, and control flow conditions — anywhere ADF accepts dynamic content.

---

## Variables

**Variables** differ from parameters in that they are mutable. We can set a variable's value during pipeline execution using the **Set Variable** activity, then read it downstream.

```json
"variables": {
    "currentFileName": {
        "type": "String",
        "defaultValue": ""
    },
    "fileCount": {
        "type": "Int",
        "defaultValue": 0
    }
}
```

Variables are scoped to the pipeline run. They're useful for accumulating state across loop iterations or passing intermediate results between activities.

---

## Nested Pipelines (Execute Pipeline Activity)

Pipelines can invoke other pipelines using the **Execute Pipeline** activity. This enables modular, reusable designs.

```json
{
    "name": "CallIngestionPipeline",
    "type": "ExecutePipeline",
    "typeProperties": {
        "pipeline": {
            "referenceName": "GenericIngestPipeline",
            "type": "PipelineReference"
        },
        "parameters": {
            "sourceContainer": "sales",
            "ingestionDate": "@pipeline().parameters.runDate"
        },
        "waitOnCompletion": true
    }
}
```

- **waitOnCompletion: true** — The parent pipeline blocks until the child finishes. The child's success/failure propagates to the parent.
- **waitOnCompletion: false** — Fire-and-forget. The parent continues immediately. Use this for independent workloads we don't need to wait on.

A common pattern is a **master pipeline** that calls multiple child pipelines — one per data source or domain — passing appropriate parameters to each.

---

## Expressions and Dynamic Content

ADF has a built-in expression language for dynamic values. Expressions are enclosed in `@{ }` (inside strings) or prefixed with `@` (standalone).

Common functions:

| Expression | Result |
|------------|--------|
| `@pipeline().RunId` | Unique ID of the current pipeline run |
| `@pipeline().parameters.myParam` | Value of a pipeline parameter |
| `@variables('myVar')` | Value of a pipeline variable |
| `@utcnow()` | Current UTC timestamp |
| `@formatDateTime(utcnow(), 'yyyy/MM/dd')` | Formatted date string |
| `@concat('path/', pipeline().parameters.folder)` | String concatenation |
| `@if(equals(pipeline().parameters.env, 'prod'), 'prodDB', 'devDB')` | Conditional logic |

These expressions are evaluated at runtime and can be used in almost any property field — file paths, query strings, connection parameters, and control flow conditions.

---

## Best Practices

- **Keep pipelines focused.** One pipeline should do one logical job. Use Execute Pipeline for composition.
- **Parameterize everything that changes** between environments (dev/test/prod) or between runs (dates, file paths).
- **Use annotations** to tag pipelines by domain, team, or data source for easier filtering in the Monitor hub.
- **Name activities clearly.** `CopyRawSalesCSV` is better than `Copy1`. Activity names appear in monitoring and logs.
- **Set timeouts.** Every activity has a configurable timeout (default is 7 days). Set realistic values to avoid zombie runs.
