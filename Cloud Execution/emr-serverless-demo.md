# EMR Serverless Spark Quick Demo

No cluster to manage. Submit a job, pay per second of actual execution, done.

## 1. Create an EMR Serverless application

An "application" is a logical container for jobs. It costs nothing when idle — you're only billed when jobs run.

### CLI

```bash
aws emr-serverless create-application \
  --name spark-demo \
  --release-label emr-7.1.0 \
  --type SPARK
```

Returns an `applicationId` (e.g., `00f1abc23defghij`).

### Console

AWS Console → search "EMR" → **EMR Serverless** in the left nav → **Create application**.

- **Name**: anything.
- **Type**: Spark.
- **Release version**: a recent emr-7.x.
- **Architecture**: x86_64 (default).
- **Pre-initialized capacity**: leave at zero — costs money to keep workers warm. Cold start is fine for a demo.
- **Application limits**: defaults are fine.

Create. Application is ready in a few seconds.

## 2. IAM execution role

The job needs an IAM role that can read your script from S3 and write output back. One-time setup:

- IAM → Create role → trusted entity is **EMR Serverless**.
- Attach a policy granting `s3:GetObject` / `s3:PutObject` on your bucket.
- Note the role ARN — you'll pass it on every job submission.

## 3. A simple Spark job

`wordcount.py`:

```python
from pyspark.sql import SparkSession

spark = SparkSession.builder.appName("wordcount").getOrCreate()

df = spark.read.text("s3://my-bucket/input/shakespeare.txt")
counts = (
    df.selectExpr("explode(split(value, ' ')) as word")
      .groupBy("word")
      .count()
      .orderBy("count", ascending=False)
)

counts.write.mode("overwrite").parquet("s3://my-bucket/output/wordcount/")
spark.stop()
```

Upload to S3:

```bash
aws s3 cp wordcount.py s3://my-bucket/scripts/
```

## 4. Submit the job

### CLI

```bash
aws emr-serverless start-job-run \
  --application-id 00f1abc23defghij \
  --execution-role-arn arn:aws:iam::123456789012:role/EMRServerlessRole \
  --job-driver '{
    "sparkSubmit": {
      "entryPoint": "s3://my-bucket/scripts/wordcount.py"
    }
  }' \
  --configuration-overrides '{
    "monitoringConfiguration": {
      "s3MonitoringConfiguration": {
        "logUri": "s3://my-bucket/emr-logs/"
      }
    }
  }'
```

Returns a `jobRunId`. Check status:

```bash
aws emr-serverless get-job-run \
  --application-id 00f1abc23defghij \
  --job-run-id <jobRunId>
```

States: `SCHEDULED` → `RUNNING` → `SUCCESS` (or `FAILED`).

### Console

EMR Serverless → click your application → **Submit job run**.

- **Name**: anything.
- **Runtime role**: the IAM role ARN from step 2.
- **Script location**: S3 path to your `wordcount.py`.
- **Script arguments**: none for this demo.
- **Spark properties**: leave defaults (driver/executor sizes are fine for a wordcount).
- **Logs**: point at an S3 bucket for stdout/stderr.

Submit. Watch the status on the **Job runs** tab.

## 5. View results and logs

Output Parquet:
```bash
aws s3 ls s3://my-bucket/output/wordcount/
```

Logs land in the S3 path you configured. Console also gives you a **Spark UI / Spark History Server** link from the job run details — useful for seeing the DAG, stages, and per-task metrics.

## 6. Cleanup

The application costs nothing idle, so cleanup is optional. To remove it:

```bash
aws emr-serverless delete-application --application-id 00f1abc23defghij
```

Console: EMR Serverless → select application → **Stop** (if running) → **Delete**.

## Why Serverless instead of EMR-on-EC2

- No cluster lifecycle: no `STARTING` / `WAITING` states, no 5–10 min spin-up per iteration.
- No instance type selection or sizing decisions.
- Per-second billing on actual job execution — wordcount runs in ~30 seconds and you pay for ~30 seconds.
- No "did I forget to terminate the cluster" risk.

Tradeoff: you lose visibility into the underlying nodes (no SSH, no YARN UI, no master/core/task distinction). For most Spark jobs, you don't need that.