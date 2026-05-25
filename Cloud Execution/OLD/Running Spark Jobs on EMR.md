# Running Spark Jobs on EMR

## Two Ways to Run Jobs

Once we have an EMR cluster, there are two main patterns for submitting Spark work:

1. **Step Execution** — Submit a job as an EMR "step" via the CLI or API. The cluster runs it and optionally auto-terminates when done.
2. **Interactive / SSH** — SSH into the master node and run `spark-submit` directly, just like we would locally.

Step execution is the production standard. SSH is useful for debugging and ad-hoc exploration.

---

## Deploy Modes: Client vs. Cluster

Before submitting anything, we need to understand where the **Spark driver** runs. This is controlled by the `--deploy-mode` flag.

| Mode | Driver Location | Use Case |
|------|----------------|----------|
| **client** | On the master node (or the machine running `spark-submit`) | Interactive sessions, debugging, `spark-shell` |
| **cluster** | On a core/task node, managed by YARN | Production jobs submitted as EMR steps |

**Cluster mode is the default and recommended mode for EMR steps.** The driver runs inside the YARN cluster, so if our SSH session drops, the job keeps running. In client mode, losing the SSH connection kills the driver and the entire job.

---

## Submitting Jobs as EMR Steps

An **EMR step** is a unit of work submitted to the cluster. Steps run sequentially by default, and we can configure the cluster to auto-terminate after all steps complete.

### Adding a Step at Cluster Creation

```bash
aws emr create-cluster \
  --name "etl-pipeline" \
  --release-label emr-7.0.0 \
  --applications Name=Spark \
  --auto-terminate \
  --steps '[
    {
      "Type": "Spark",
      "Name": "Daily ETL",
      "ActionOnFailure": "TERMINATE_CLUSTER",
      "Args": [
        "--deploy-mode", "cluster",
        "--conf", "spark.executor.memory=10g",
        "--conf", "spark.executor.cores=4",
        "--conf", "spark.sql.shuffle.partitions=400",
        "s3://my-bucket/scripts/daily_etl.py",
        "--date", "2025-01-15"
      ]
    }
  ]' \
  --instance-groups \
    InstanceGroupType=MASTER,InstanceType=m5.xlarge,InstanceCount=1 \
    InstanceGroupType=CORE,InstanceType=r5.2xlarge,InstanceCount=4 \
  --use-default-roles \
  --ec2-attributes SubnetId=subnet-0abc1234,KeyName=my-keypair \
  --log-uri s3://my-bucket/emr-logs/ \
  --region us-east-1
```

Key details:

- The `Args` array mirrors what we'd pass to `spark-submit`. The script path (`s3://...`) and its arguments go after the Spark configuration flags.
- **`ActionOnFailure`** controls what happens if the step fails:
  - `TERMINATE_CLUSTER` — Tear everything down (good for transient clusters).
  - `CANCEL_AND_WAIT` — Cancel remaining steps, keep the cluster alive for debugging.
  - `CONTINUE` — Move to the next step regardless.
- **`--auto-terminate`** tells the cluster to shut down after the last step completes (or fails, depending on `ActionOnFailure`).

### Adding a Step to a Running Cluster

If we have a long-running cluster, we can add steps on the fly:

```bash
aws emr add-steps \
  --cluster-id j-1ABC2DEF3GHI \
  --steps '[
    {
      "Type": "Spark",
      "Name": "Backfill Job",
      "ActionOnFailure": "CANCEL_AND_WAIT",
      "Args": [
        "--deploy-mode", "cluster",
        "--py-files", "s3://my-bucket/libs/utils.zip",
        "s3://my-bucket/scripts/backfill.py",
        "--start-date", "2025-01-01",
        "--end-date", "2025-01-31"
      ]
    }
  ]'
```

The command returns a step ID we can use to track progress:

```json
{
    "StepIds": ["s-3ABC4DEF5GHI"]
}
```

---

## Submitting Jobs via SSH + spark-submit

For interactive work or quick debugging, SSH to the master and use `spark-submit` directly.

```bash
# SSH to the master node
ssh -i ~/my-keypair.pem hadoop@ec2-12-34-56-78.compute-1.amazonaws.com

# Submit a PySpark job
spark-submit \
  --deploy-mode client \
  --executor-memory 10g \
  --executor-cores 4 \
  --num-executors 20 \
  s3://my-bucket/scripts/daily_etl.py \
  --date 2025-01-15
```

We can also launch an interactive PySpark shell:

```bash
pyspark \
  --executor-memory 8g \
  --executor-cores 4 \
  --num-executors 10
```

This gives us a live `spark` session connected to the full YARN cluster — useful for prototyping against real data at scale.

---

## Packaging Python Dependencies

On a local machine, we `pip install` into our environment. On EMR, every executor node needs the same packages. There are several strategies.

### Strategy 1: Bootstrap Action (Recommended for Stable Dependencies)

Install packages on all nodes at cluster start:

```bash
#!/bin/bash
# bootstrap_install.sh — uploaded to S3
sudo pip3 install pandas==2.1.0 pyarrow==14.0.1 requests==2.31.0
```

### Strategy 2: --py-files (For Custom Modules)

Package our own code into a zip and pass it at submit time:

```bash
# Locally: zip up our modules
cd /path/to/project
zip -r utils.zip mypackage/

# Upload to S3
aws s3 cp utils.zip s3://my-bucket/libs/utils.zip

# Reference at submit time
spark-submit \
  --deploy-mode cluster \
  --py-files s3://my-bucket/libs/utils.zip \
  s3://my-bucket/scripts/main.py
```

Inside `main.py`, we import from `mypackage` as usual — Spark distributes the zip to all executors.

### Strategy 3: Virtual Environment Archive

For complex dependency trees, create a full virtual environment, archive it, and ship it:

```bash
# Build the environment
python3 -m venv pyspark_env
source pyspark_env/bin/activate
pip install pandas pyarrow scikit-learn
venv-pack -o pyspark_env.tar.gz

# Upload
aws s3 cp pyspark_env.tar.gz s3://my-bucket/envs/pyspark_env.tar.gz
```

```bash
spark-submit \
  --deploy-mode cluster \
  --archives s3://my-bucket/envs/pyspark_env.tar.gz#environment \
  --conf spark.yarn.appMasterEnv.PYSPARK_PYTHON=./environment/bin/python \
  s3://my-bucket/scripts/main.py
```

---

## Monitoring Running Jobs

### EMR Console

The AWS Console shows cluster status, step status (Pending, Running, Completed, Failed), and links to the Spark UI and YARN ResourceManager.

### CLI: Check Step Status

```bash
# List steps for a cluster
aws emr list-steps --cluster-id j-1ABC2DEF3GHI

# Describe a specific step
aws emr describe-step \
  --cluster-id j-1ABC2DEF3GHI \
  --step-id s-3ABC4DEF5GHI
```

Output includes the step state and a timeline:

```json
{
    "Step": {
        "Id": "s-3ABC4DEF5GHI",
        "Name": "Daily ETL",
        "Status": {
            "State": "RUNNING",
            "Timeline": {
                "CreationDateTime": "2025-01-15T10:00:00.000Z",
                "StartDateTime": "2025-01-15T10:01:30.000Z"
            }
        }
    }
}
```

### Spark UI

While a job is running, access the Spark UI through an SSH tunnel:

```bash
# Set up a SOCKS proxy
ssh -i ~/my-keypair.pem -ND 8157 hadoop@ec2-12-34-56-78.compute-1.amazonaws.com
```

Then configure our browser to use `localhost:8157` as a SOCKS proxy and navigate to:

- **Spark UI**: `http://<master-private-dns>:18080` (History Server) or port `4040` (live application)
- **YARN ResourceManager**: `http://<master-private-dns>:8088`

The Spark UI is the single most useful debugging tool. It shows:

- **Jobs tab**: Overall job progress and stage breakdown.
- **Stages tab**: Task-level metrics — time spent in shuffle, GC, serialization.
- **Storage tab**: Cached RDDs/DataFrames and memory usage.
- **Executors tab**: Per-executor resource usage, failures, and GC time.
- **SQL tab**: Physical query plans for DataFrame/SQL operations.

---

## Logs: Where to Find Them

Spark on EMR generates logs at multiple levels. Knowing where to look saves significant debugging time.

### Log Locations

| Log Type | Location | Contains |
|----------|----------|----------|
| **Step logs** | S3: `s3://<log-uri>/<cluster-id>/steps/<step-id>/` | stdout, stderr, controller log |
| **Application logs** | S3: `s3://<log-uri>/<cluster-id>/containers/` | Per-executor and driver output |
| **On-cluster logs** | Master node: `/var/log/spark/`, `/var/log/hadoop-yarn/` | Live logs (lost at termination unless pushed to S3) |
| **Spark History Server** | `http://<master>:18080` | Event logs for completed applications |

### Reading Step Logs from S3

```bash
# List log files for a step
aws s3 ls s3://my-bucket/emr-logs/j-1ABC2DEF3GHI/steps/s-3ABC4DEF5GHI/

# Read stderr (most useful — contains Spark logging output)
aws s3 cp s3://my-bucket/emr-logs/j-1ABC2DEF3GHI/steps/s-3ABC4DEF5GHI/stderr.gz - | gunzip
```

### Reading YARN Container Logs

When we need executor-level detail (e.g., a specific task's stack trace):

```bash
# From the master node via SSH
yarn logs -applicationId application_1234567890123_0001

# For a specific container
yarn logs -applicationId application_1234567890123_0001 \
  -containerId container_1234567890123_0001_01_000002
```

---

## Differences from Running Locally

This table summarizes the practical differences we encounter when moving from `local[*]` to EMR.

| Aspect | Local | EMR |
|--------|-------|-----|
| **Data access** | Local filesystem | S3 (primary), HDFS (temporary/shuffle) |
| **Driver** | Always runs in our process | Cluster mode: runs on a YARN container |
| **Executor count** | Limited by local cores/memory | Scales to hundreds of nodes |
| **Failures** | Job crashes, we see the stack trace immediately | Must check YARN logs or S3 log archives |
| **Debugging** | Attach a debugger, print to console | SSH tunnel to Spark UI, read S3 logs |
| **Dependencies** | Local pip/conda environment | Bootstrap actions, --py-files, or archives |
| **Shuffle storage** | Local disk | EBS volumes on core/task nodes, or local NVMe |
| **Cost** | Electricity | Per-second EC2 + EMR billing |
| **Startup time** | Seconds | 5-10 minutes for cluster provisioning |

### Common Gotchas

1. **S3 eventual consistency for overwrites**: While S3 now provides strong read-after-write consistency for new objects, overwriting an existing key and immediately reading it can occasionally return stale data in high-throughput scenarios. Use unique output paths (e.g., timestamp-partitioned) instead of overwriting.

2. **Serialization errors**: Objects that worked locally might fail to serialize across the network. Avoid closing over non-serializable objects (database connections, file handles) in transformations. Use `broadcast` variables or create connections inside `foreachPartition`.

3. **Small file problem**: Writing to S3 without coalescing can create thousands of tiny files, degrading downstream read performance. Always `coalesce()` or `repartition()` before writing:

    ```python
    df.coalesce(100).write.parquet("s3://my-bucket/output/")
    ```

4. **Driver memory in cluster mode**: In cluster mode, the driver runs on a YARN container with a default memory limit. For jobs that collect large results to the driver (e.g., `collect()`, `toPandas()`), increase `spark.driver.memory`.

5. **Time zones**: EMR instances default to UTC. If our local machine uses a different timezone, timestamp-dependent logic may produce different results. Always be explicit about timezones in our code.

---

## Putting It All Together: A Typical Production Workflow

Here is a typical end-to-end pattern for a scheduled ETL job:

```bash
aws emr create-cluster \
  --name "nightly-etl-$(date +%Y%m%d)" \
  --release-label emr-7.0.0 \
  --applications Name=Spark \
  --auto-terminate \
  --log-uri s3://my-bucket/emr-logs/ \
  --configurations file://spark-config.json \
  --bootstrap-actions \
    Path=s3://my-bucket/scripts/install_deps.sh,Name="Install Deps" \
  --steps '[
    {
      "Type": "Spark",
      "Name": "Extract",
      "ActionOnFailure": "TERMINATE_CLUSTER",
      "Args": [
        "--deploy-mode", "cluster",
        "--py-files", "s3://my-bucket/libs/etl_utils.zip",
        "s3://my-bucket/scripts/extract.py",
        "--date", "2025-01-15"
      ]
    },
    {
      "Type": "Spark",
      "Name": "Transform and Load",
      "ActionOnFailure": "TERMINATE_CLUSTER",
      "Args": [
        "--deploy-mode", "cluster",
        "--py-files", "s3://my-bucket/libs/etl_utils.zip",
        "s3://my-bucket/scripts/transform_load.py",
        "--date", "2025-01-15"
      ]
    }
  ]' \
  --instance-groups \
    InstanceGroupType=MASTER,InstanceType=m5.xlarge,InstanceCount=1 \
    InstanceGroupType=CORE,InstanceType=r5.2xlarge,InstanceCount=2 \
    InstanceGroupType=TASK,InstanceType=r5.2xlarge,InstanceCount=8,BidPrice=OnDemandPrice \
  --use-default-roles \
  --ec2-attributes SubnetId=subnet-0abc1234,KeyName=my-keypair \
  --region us-east-1
```

This cluster:

1. Provisions with 1 master, 2 core, and 8 task (Spot) nodes.
2. Runs a bootstrap script to install Python dependencies.
3. Executes two Spark steps sequentially — Extract, then Transform and Load.
4. Terminates automatically after both steps complete.
5. Writes all logs to S3 for post-mortem analysis.

In practice, this command would be triggered by an orchestrator like **Apache Airflow**, **AWS Step Functions**, or **Amazon MWAA**, which handles scheduling, retries, and alerting.

---

## Quick Reference: Useful Commands

| Task | Command |
|------|---------|
| List active clusters | `aws emr list-clusters --active` |
| Describe a cluster | `aws emr describe-cluster --cluster-id j-XXX` |
| Add a step | `aws emr add-steps --cluster-id j-XXX --steps '[...]'` |
| List steps | `aws emr list-steps --cluster-id j-XXX` |
| Cancel a step | `aws emr cancel-steps --cluster-id j-XXX --step-ids s-XXX` |
| Terminate a cluster | `aws emr terminate-clusters --cluster-ids j-XXX` |
| SSH to master | `ssh -i key.pem hadoop@<master-public-dns>` |
| Read step stderr | `aws s3 cp s3://log-uri/j-XXX/steps/s-XXX/stderr.gz - \| gunzip` |
| YARN app logs | `yarn logs -applicationId application_XXX` |
