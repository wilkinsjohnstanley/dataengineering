# Monitoring and Troubleshooting

ADF provides built-in monitoring through the **Monitor hub** in ADF Studio, plus integration with Azure Monitor for alerting and diagnostics. Effective monitoring is essential — orchestration pipelines fail in ways that are often subtle (wrong data, partial loads, silent skips) rather than loud.

---

## Monitor Hub

The Monitor hub is the primary interface for observing ADF execution. It's accessible from the left navigation in ADF Studio.

### Pipeline Runs

The main view shows all pipeline runs with:

- **Pipeline name** and **run ID**.
- **Status** — `Succeeded`, `Failed`, `Cancelled`, `InProgress`, `Queued`.
- **Start time**, **end time**, and **duration**.
- **Trigger type** — which trigger (or manual) initiated the run.
- **Parameters** — the parameter values passed to this run.

Clicking a pipeline run drills into the **activity runs** within it — every activity's status, duration, input, and output.

### Activity Runs

For each activity in a pipeline run, we can inspect:

- **Input** — The resolved JSON input (datasets, parameters, expressions after evaluation).
- **Output** — The activity's output JSON (rows copied, errors, metadata).
- **Error** — Detailed error message and error code on failure.
- **Duration** — How long the activity took, broken down by queue time vs. execution time.

For Copy Activities specifically, the output includes detailed metrics: rows read, rows written, throughput, data volume, and duration breakdown (time to first byte, transfer time).

### Trigger Runs

A separate view shows trigger run history:

- Which triggers fired and when.
- Whether the trigger successfully started a pipeline run.
- Trigger-level errors (e.g., the triggered pipeline doesn't exist or parameters are invalid).

This is important for diagnosing "the pipeline didn't run" issues — the problem may be in the trigger, not the pipeline.

---

## Filtering and Search

The Monitor hub supports filtering by:

- Time range (last 24 hours, last 7 days, custom range).
- Pipeline name.
- Status (succeeded, failed, in progress, etc.).
- Trigger name.
- Annotations (custom tags on pipelines).

For large data factories with hundreds of pipelines, annotations and naming conventions are critical for navigating the Monitor hub efficiently.

---

## Pipeline-Level Debugging

ADF Studio provides a **Debug** button on the pipeline canvas that runs the pipeline immediately without publishing or triggering. This is the primary development workflow.

Debug features:

- **Breakpoints** — Set a breakpoint on an activity. The pipeline runs up to that activity and pauses, letting us inspect intermediate outputs.
- **Parameter override** — Supply test parameter values for the debug run.
- **Activity-level output** — Inspect the output of each completed activity in real time as the debug run progresses.
- **Data preview (Data Flows)** — When debugging a pipeline containing a Data Flow activity, use Data Flow debug mode to preview data at each transformation step.

Debug runs appear in the Monitor hub with a debug icon, separate from production trigger runs.

---

## Common Failure Patterns and Diagnosis

### Connection Failures

**Symptoms:** Activity fails immediately with a connectivity error.

**Diagnosis:**
- Check the linked service — use **Test Connection** in the linked service editor.
- Verify the Integration Runtime is running (especially self-hosted IR).
- Check network rules — firewall, private endpoints, NSGs.
- Verify credentials haven't expired (Key Vault secrets, service principal certificates).

### Timeout Errors

**Symptoms:** Activity runs for the full timeout period, then fails.

**Diagnosis:**
- Check the activity's `policy.timeout` setting (default is 7 days, which is almost never appropriate).
- For database sources, check if the query is running long on the database side (missing indexes, large scans).
- For Copy Activities, check if the source system is throttling.

### Data Type Mismatches

**Symptoms:** Copy Activity fails mid-transfer with a type conversion error, or rows are skipped.

**Diagnosis:**
- Check the activity's error output for the specific column and row causing the issue.
- Review column mappings — source and sink types may be incompatible.
- Enable `enableSkipIncompatibleRow` and redirect bad rows for inspection.

### Partial Loads

**Symptoms:** Pipeline succeeds but data is incomplete.

**Diagnosis:**
- Check `rowsRead` vs. `rowsCopied` in Copy Activity output.
- If rows were skipped, check the incompatible row redirect location.
- Verify source query — parameterized date ranges are a common source of off-by-one errors.
- Enable data consistency validation to compare source and sink after copy.

### Data Flow Spark Failures

**Symptoms:** Data Flow activity fails with a Spark exception.

**Diagnosis:**
- Check the error details — ADF surfaces the Spark exception message.
- Common issues: out-of-memory (increase core count), data skew (repartition before joins), expression errors.
- Use debug mode with fine tracing to identify which transformation fails.
- Check the Spark UI (accessible from the Data Flow monitoring view for completed runs) for detailed stage-level metrics.

---

## Alerts and Azure Monitor Integration

### Diagnostic Settings

ADF can send operational logs to:

- **Azure Monitor Logs (Log Analytics)** — For querying with KQL.
- **Azure Storage** — For archival.
- **Azure Event Hubs** — For streaming to external SIEM/monitoring tools.

Log categories:

| Category | Contains |
|----------|----------|
| `PipelineRuns` | Pipeline run start, end, status, duration, parameters |
| `ActivityRuns` | Activity-level execution details |
| `TriggerRuns` | Trigger fire events and outcomes |
| `DataFlowDebugSessions` | Debug session activity (development) |
| `SandboxPipelineRuns` | Debug pipeline runs |
| `SandboxActivityRuns` | Debug activity runs |

### KQL Queries in Log Analytics

With diagnostic logs flowing to Log Analytics, we can write queries:

```kql
// Failed pipeline runs in the last 24 hours
ADFPipelineRun
| where Status == "Failed"
| where TimeGenerated > ago(24h)
| project PipelineName, Start, End, Status, FailureType, ErrorMessage
| order by Start desc

// Average Copy Activity duration by pipeline
ADFActivityRun
| where ActivityType == "Copy"
| where Status == "Succeeded"
| summarize AvgDuration = avg(Duration) by PipelineName
| order by AvgDuration desc

// Rows copied per day
ADFActivityRun
| where ActivityType == "Copy"
| where Status == "Succeeded"
| extend RowsCopied = toint(parse_json(Output).rowsCopied)
| summarize TotalRows = sum(RowsCopied) by bin(TimeGenerated, 1d)
```

### Metric Alerts

ADF publishes metrics to Azure Monitor that we can alert on:

| Metric | Alert Example |
|--------|--------------|
| `PipelineFailedRuns` | Alert when any pipeline fails |
| `ActivityFailedRuns` | Alert when a specific activity type fails |
| `TriggerFailedRuns` | Alert when triggers fail to fire |
| `IntegrationRuntimeCpuPercentage` | Alert when self-hosted IR is overloaded |
| `IntegrationRuntimeAvailableMemory` | Alert when self-hosted IR is low on memory |

Set up action groups to route alerts to email, SMS, Azure Functions, Logic Apps, or webhook endpoints.

---

## Rerun and Recovery

### Rerun from Failed Activity

When a pipeline fails, we can **rerun from the failed activity** rather than from the beginning. ADF skips all upstream activities that succeeded and resumes from the point of failure. This saves time and avoids redundant data movement.

Available from the Monitor hub: click the failed pipeline run, then **Rerun > From failed activity**.

### Tumbling Window Rerun

For tumbling window triggers, we can rerun specific time windows:

- Select the trigger in the Monitor hub.
- Choose the failed window(s).
- Click **Rerun** — ADF re-executes only those windows.

This is one of tumbling window triggers' key advantages over schedule triggers.

### Cancel Running Pipelines

Running pipelines can be cancelled from the Monitor hub. Cancellation is **best-effort** — ADF signals the activity to stop, but activities already in progress on external compute (e.g., a Databricks notebook halfway through) may not stop immediately.

---

## Best Practices

- **Set realistic timeouts** on every activity. The 7-day default masks hung processes.
- **Enable diagnostic logging** to Log Analytics from day one. Retroactive analysis requires logs to already be flowing.
- **Create alerts for pipeline failures** before they happen in production. Don't rely on manually checking the Monitor hub.
- **Use annotations and naming conventions** to make the Monitor hub navigable. Prefixes like `Ingest_`, `Transform_`, `Export_` help filter quickly.
- **Check trigger runs separately** from pipeline runs. A pipeline that "didn't run" might have a trigger problem, not a pipeline problem.
- **Log Copy Activity output** (rowsCopied, rowsSkipped) to an audit table. This creates an operational data lineage independent of ADF's built-in monitoring.
- **Review self-hosted IR health** proactively — CPU, memory, and network metrics tell us when the IR node is becoming a bottleneck.
