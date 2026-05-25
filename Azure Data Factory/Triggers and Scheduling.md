# Triggers and Scheduling

A **trigger** defines when a pipeline runs. Without a trigger, a pipeline just sits there — it needs to be invoked either manually, on a schedule, or in response to an event.

ADF supports four trigger types, each suited to different scheduling patterns.

---

## Trigger Types Overview

| Trigger Type | Fires When | Use Case |
|-------------|-----------|----------|
| **Schedule** | At recurring time intervals (cron-like) | Daily ingestion jobs, hourly refreshes |
| **Tumbling Window** | At fixed, non-overlapping time intervals with state tracking | Backfillable time-partitioned workloads |
| **Event (Blob Storage)** | A blob is created or deleted in a storage container | File-arrival-driven pipelines |
| **Custom Event** | An event is published to an Event Grid topic | External system events, complex event routing |

---

## Schedule Trigger

The most common trigger type. Fires on a recurring calendar schedule.

```json
{
    "name": "DailyMidnightTrigger",
    "properties": {
        "type": "ScheduleTrigger",
        "typeProperties": {
            "recurrence": {
                "frequency": "Day",
                "interval": 1,
                "startTime": "2025-01-01T00:00:00Z",
                "endTime": "2026-12-31T23:59:59Z",
                "timeZone": "UTC",
                "schedule": {
                    "hours": [0],
                    "minutes": [0]
                }
            }
        },
        "pipelines": [
            {
                "pipelineReference": {
                    "referenceName": "DailyIngestionPipeline",
                    "type": "PipelineReference"
                },
                "parameters": {
                    "runDate": "@trigger().scheduledTime"
                }
            }
        ]
    }
}
```

Key properties:

- **frequency** — `Minute`, `Hour`, `Day`, `Week`, `Month`.
- **interval** — How many frequency units between fires (e.g., every 2 hours).
- **schedule** — Fine-grained control: specific hours, minutes, weekdays, month days.
- **startTime / endTime** — Active window for the trigger.
- **timeZone** — Defaults to UTC. Can be set to any standard timezone.

A schedule trigger can fire multiple pipelines, and a pipeline can be attached to multiple triggers.

### Trigger Runtime Properties

Inside the pipeline, we can reference trigger metadata:

| Expression | Value |
|------------|-------|
| `@trigger().scheduledTime` | The scheduled fire time (may differ from actual if delayed) |
| `@trigger().startTime` | The actual time the trigger fired |
| `@trigger().name` | Name of the trigger |

---

## Tumbling Window Trigger

A **tumbling window trigger** fires at fixed, periodic intervals and tracks state per window. Each window is a discrete, non-overlapping time slice.

```json
{
    "name": "HourlyTumblingWindow",
    "properties": {
        "type": "TumblingWindowTrigger",
        "typeProperties": {
            "frequency": "Hour",
            "interval": 1,
            "startTime": "2025-01-01T00:00:00Z",
            "delay": "00:05:00",
            "maxConcurrency": 5,
            "retryPolicy": {
                "count": 3,
                "intervalInSeconds": 60
            }
        },
        "pipeline": {
            "pipelineReference": {
                "referenceName": "HourlyProcessingPipeline",
                "type": "PipelineReference"
            },
            "parameters": {
                "windowStart": "@trigger().outputs.windowStartTime",
                "windowEnd": "@trigger().outputs.windowEndTime"
            }
        }
    }
}
```

What makes tumbling window triggers different from schedule triggers:

- **Window tracking** — Each window (e.g., 2025-01-15 03:00 to 04:00) is tracked independently. If a window fails, it can be retried without affecting others.
- **Backfill** — If the start time is in the past, ADF creates trigger runs for all missed windows and processes them (subject to `maxConcurrency`).
- **Dependencies** — Tumbling windows can depend on other tumbling window triggers, including self-dependencies (wait for the previous window to complete before starting the next).
- **maxConcurrency** — Controls how many windows can execute in parallel during backfill.
- **delay** — Wait time after the window closes before firing (useful to allow late-arriving data).

### Tumbling Window Properties

| Expression | Value |
|------------|-------|
| `@trigger().outputs.windowStartTime` | Start of the current window (inclusive) |
| `@trigger().outputs.windowEndTime` | End of the current window (exclusive) |

These are the primary way to build time-partitioned processing — pass the window boundaries into the pipeline to scope the data being processed.

---

## Event-Based Trigger (Blob Storage)

Fires when a blob is created or deleted in Azure Blob Storage or ADLS Gen2. This enables **file-arrival-driven** pipelines — process data as soon as it lands.

```json
{
    "name": "NewSalesFileTrigger",
    "properties": {
        "type": "BlobEventsTrigger",
        "typeProperties": {
            "scope": "/subscriptions/.../resourceGroups/.../providers/Microsoft.Storage/storageAccounts/mystorage",
            "events": ["Microsoft.Storage.BlobCreated"],
            "blobPathBeginsWith": "/raw-data/blobs/sales/",
            "blobPathEndsWith": ".csv",
            "ignoreEmptyBlobs": true
        },
        "pipelines": [
            {
                "pipelineReference": {
                    "referenceName": "ProcessNewSalesFile",
                    "type": "PipelineReference"
                },
                "parameters": {
                    "fileName": "@triggerBody().fileName",
                    "folderPath": "@triggerBody().folderPath"
                }
            }
        ]
    }
}
```

- **events** — `BlobCreated`, `BlobDeleted`, or both.
- **blobPathBeginsWith / blobPathEndsWith** — Filters which blobs trigger the pipeline. The "begins with" value must start with `/container-name/blobs/`.
- **ignoreEmptyBlobs** — Skip zero-byte files.

The trigger passes the blob's file name and folder path to the pipeline via `@triggerBody()`.

Under the hood, blob event triggers use **Azure Event Grid** — the storage account must have Event Grid resource provider registered.

---

## Custom Event Trigger

Fires when a matching event arrives on an **Azure Event Grid topic**. This is the most flexible trigger — any system that can publish to Event Grid can trigger an ADF pipeline.

```json
{
    "name": "OrderCompleteTrigger",
    "properties": {
        "type": "CustomEventsTrigger",
        "typeProperties": {
            "scope": "/subscriptions/.../resourceGroups/.../providers/Microsoft.EventGrid/topics/order-events",
            "events": ["OrderCompleted", "OrderCancelled"],
            "subjectBeginsWith": "orders/region-us",
            "subjectEndsWith": ""
        },
        "pipelines": [ ]
    }
}
```

Use this when pipeline execution depends on events from external applications, microservices, or other Azure services that aren't blob storage.

---

## Manual Execution

Pipelines can always be triggered manually:

- **ADF Studio UI** — Click "Add Trigger" > "Trigger Now" on any pipeline. Supply parameter values in the dialog.
- **REST API** — `POST` to the `createRun` endpoint.
- **PowerShell** — `Invoke-AzDataFactoryV2Pipeline`.
- **Azure CLI** — `az datafactory pipeline create-run`.
- **SDKs** — .NET, Python, Java, JavaScript SDKs all support `create_run`.

Manual execution is essential for testing, one-off runs, and integration from external orchestrators.

---

## Trigger States and Management

Triggers have two states:

- **Started** — Actively monitoring and firing when conditions are met.
- **Stopped** — Defined but inactive. No runs are created.

A trigger must be **published** (deployed) and **started** to become active. When editing a trigger in ADF Studio, changes don't take effect until published.

Important operational details:

- A trigger run that fails to start a pipeline (e.g., due to parameter validation errors) is recorded as a failed trigger run, separate from pipeline run failures.
- Stopping a trigger does not cancel already-running pipeline instances.
- Tumbling window triggers remember their state — stopping and restarting one doesn't lose track of which windows have been processed.

---

## Choosing the Right Trigger

| Requirement | Trigger Type |
|------------|-------------|
| Run every day at 2 AM | Schedule |
| Run every hour with backfill support | Tumbling Window |
| Run when a file arrives in blob storage | Blob Event |
| Run when an external system publishes an event | Custom Event |
| Run on demand during development | Manual |
| Run every hour, but only after the previous hour's run completes | Tumbling Window with self-dependency |
