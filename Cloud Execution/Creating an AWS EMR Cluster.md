# Creating an AWS EMR Cluster

## Why EMR for Spark?

When we outgrow a single machine, **Amazon EMR (Elastic MapReduce)** gives us a managed Hadoop/Spark cluster without the overhead of installing and configuring everything ourselves. EMR handles provisioning EC2 instances, installing Spark, configuring YARN, and integrating with S3 — we just define what we need and start submitting jobs.

The shift from local development to EMR is straightforward: our Spark code stays almost identical, but instead of `local[*]` as the master, the cluster's resource manager takes over scheduling and distribution.

---

## EMR Node Roles

Every EMR cluster has up to three types of nodes. Understanding their roles is critical for sizing and cost control.

| Node Type | Role | Required? | Count |
|-----------|------|-----------|-------|
| **Master** | Runs the YARN ResourceManager, HDFS NameNode, and Spark's driver (in cluster mode). Hosts the EMR web UIs. | Yes | 1 (HA allows 3) |
| **Core** | Runs YARN NodeManagers and HDFS DataNodes. Executes Spark tasks and stores HDFS data. | Yes (min 1) | 1+ |
| **Task** | Runs YARN NodeManagers only — no HDFS storage. Pure compute capacity that can be added/removed without data loss. | No | 0+ |

Key points:

- **Core nodes** hold HDFS data, so removing them risks data loss. Size conservatively and scale with task nodes instead.
- **Task nodes** are ideal for **Spot Instances** because losing one doesn't lose data.
- For most Spark-on-S3 workloads, we minimize core nodes and lean on task nodes for elastic compute.

---

## Choosing Instance Types

Instance selection depends on whether the workload is CPU-bound, memory-bound, or shuffle-heavy (network I/O).

| Workload Profile | Recommended Family | Examples | Notes |
|------------------|--------------------|----------|-------|
| General purpose | m5, m6g | m5.xlarge, m6g.2xlarge | Good default starting point |
| Memory-intensive (large shuffles, caching) | r5, r6g | r5.2xlarge, r6g.4xlarge | Use when executors spill to disk frequently |
| Compute-intensive (ML, compression) | c5, c6g | c5.4xlarge | Rare for typical ETL |
| Cost-optimized | m5a, r5a, Graviton (g suffix) | m6g.xlarge | ARM-based Graviton instances are ~20% cheaper |

**Master node**: A single `m5.xlarge` is sufficient for most clusters up to ~50 nodes. It does not run heavy computation.

**Core/Task nodes**: Match the instance type to the workload. Start with `m5.xlarge` or `r5.xlarge` and benchmark from there.

---

## Creating a Cluster via the AWS CLI

The `aws emr create-cluster` command is the most reproducible way to provision a cluster.

### Minimal Cluster

```bash
aws emr create-cluster \
  --name "spark-etl-cluster" \
  --release-label emr-7.0.0 \
  --applications Name=Spark \
  --instance-groups \
    InstanceGroupType=MASTER,InstanceType=m5.xlarge,InstanceCount=1 \
    InstanceGroupType=CORE,InstanceType=r5.2xlarge,InstanceCount=4 \
  --use-default-roles \
  --ec2-attributes SubnetId=subnet-0abc1234,KeyName=my-keypair \
  --region us-east-1
```

Breaking this down:

- **`--release-label`**: The EMR version. Each version bundles specific Spark, Hadoop, and Hive versions. Check the [EMR release guide](https://docs.aws.amazon.com/emr/latest/ReleaseGuide/) for the mapping.
- **`--applications`**: Which frameworks to install. We only need `Name=Spark` for pure Spark workloads. Add `Name=Hive` if we need the Hive metastore.
- **`--use-default-roles`**: Uses `EMR_DefaultRole` (service role) and `EMR_EC2_DefaultRole` (instance profile). These must exist — run `aws emr create-default-roles` once per account if they don't.
- **`--ec2-attributes`**: The subnet determines VPC placement. The key pair enables SSH access to the master node.

### Adding Task Nodes with Spot Instances

```bash
aws emr create-cluster \
  --name "spark-etl-spot" \
  --release-label emr-7.0.0 \
  --applications Name=Spark \
  --instance-groups \
    InstanceGroupType=MASTER,InstanceType=m5.xlarge,InstanceCount=1 \
    InstanceGroupType=CORE,InstanceType=r5.2xlarge,InstanceCount=2 \
    InstanceGroupType=TASK,InstanceType=r5.2xlarge,InstanceCount=8,BidPrice=OnDemandPrice \
  --use-default-roles \
  --ec2-attributes SubnetId=subnet-0abc1234,KeyName=my-keypair \
  --region us-east-1
```

`BidPrice=OnDemandPrice` tells AWS to use Spot pricing up to the on-demand price — we get Spot savings without setting an arbitrary cap.

---

## Spark Configuration on EMR

EMR applies sensible Spark defaults based on instance types, but we almost always need to tune further. There are two main approaches.

### Option 1: Configuration at Cluster Creation

Pass a JSON configuration file with `--configurations`:

```json
[
  {
    "Classification": "spark-defaults",
    "Properties": {
      "spark.executor.memory": "10g",
      "spark.executor.cores": "4",
      "spark.executor.instances": "20",
      "spark.driver.memory": "8g",
      "spark.sql.shuffle.partitions": "400",
      "spark.serializer": "org.apache.spark.serializer.KryoSerializer",
      "spark.sql.adaptive.enabled": "true"
    }
  },
  {
    "Classification": "spark-hive-site",
    "Properties": {
      "hive.metastore.client.factory.class": "com.amazonaws.glue.catalog.metastore.AWSGlueDataCatalogHiveClientFactory"
    }
  }
]
```

```bash
aws emr create-cluster \
  --name "spark-tuned" \
  --release-label emr-7.0.0 \
  --applications Name=Spark \
  --configurations file://spark-config.json \
  --instance-groups \
    InstanceGroupType=MASTER,InstanceType=m5.xlarge,InstanceCount=1 \
    InstanceGroupType=CORE,InstanceType=r5.2xlarge,InstanceCount=4 \
  --use-default-roles \
  --ec2-attributes SubnetId=subnet-0abc1234,KeyName=my-keypair \
  --region us-east-1
```

The `spark-hive-site` classification above points the Hive metastore at **AWS Glue Data Catalog**, which is the standard approach for shared table metadata on AWS.

### Option 2: Configuration at Submit Time

We can also pass Spark properties when submitting a job (covered in the next module). Submit-time settings override cluster defaults, which is useful for per-job tuning.

---

## EMR and S3: Replacing HDFS

On EMR, we typically use **S3** as our primary data store rather than HDFS. This is a fundamental difference from on-premises Hadoop.

| Concern | HDFS | S3 |
|---------|------|----|
| Persistence | Dies with the cluster | Persists independently |
| Cost | Tied to running instances | Pay per GB stored |
| Performance | Lower latency | Higher latency, but high throughput |
| Scalability | Limited by cluster size | Practically unlimited |

We reference S3 paths directly in our Spark code:

```python
df = spark.read.parquet("s3://my-bucket/data/events/")
df.write.parquet("s3://my-bucket/output/events_processed/")
```

**EMRFS** (EMR's S3 connector) handles the translation. No code changes are needed compared to reading from a local filesystem — we just swap the path prefix.

### S3 Performance Tips

- **Use s3:// prefix** on EMR (not `s3a://`). EMR's native `s3://` scheme uses EMRFS with consistent view support.
- **Partition output by date or key columns** to enable partition pruning on reads.
- **Avoid small files**: Each S3 GET request has overhead. Aim for files in the 128 MB to 1 GB range.
- **Enable S3 multipart upload** for large writes (enabled by default on EMR).

---

## Transitioning Code from Local to EMR

Most Spark code requires zero changes. The main differences are environmental.

### What Changes

| Aspect | Local | EMR |
|--------|-------|-----|
| SparkSession master | `local[*]` | Omit — YARN is the default on EMR |
| File paths | Local filesystem (`/data/...`) | S3 (`s3://bucket/...`) |
| Dependencies | Local `pip install` or jars | Bootstrap actions or `--py-files` |
| Driver location | Always local | Client mode (on master) or cluster mode (on a core node) |

### SparkSession Pattern for Portability

```python
from pyspark.sql import SparkSession

spark = (
    SparkSession.builder
    .appName("my-etl-job")
    # Don't hardcode .master() — let the environment decide
    .getOrCreate()
)
```

When we run this locally, we set the master in `spark-defaults.conf` or pass `--master local[*]` on the command line. On EMR, YARN is the default — no change needed.

---

## Bootstrap Actions

**Bootstrap actions** are shell scripts that run on every node before Spark starts. We use them to install Python packages, download files, or configure the OS.

```bash
aws emr create-cluster \
  --name "spark-with-bootstrap" \
  --release-label emr-7.0.0 \
  --applications Name=Spark \
  --bootstrap-actions \
    Path=s3://my-bucket/scripts/install_deps.sh,Name="Install Python Deps" \
  --instance-groups \
    InstanceGroupType=MASTER,InstanceType=m5.xlarge,InstanceCount=1 \
    InstanceGroupType=CORE,InstanceType=r5.2xlarge,InstanceCount=4 \
  --use-default-roles \
  --ec2-attributes SubnetId=subnet-0abc1234,KeyName=my-keypair \
  --region us-east-1
```

Example bootstrap script (`install_deps.sh`):

```bash
#!/bin/bash
sudo pip3 install pandas==2.1.0 pyarrow==14.0.1 boto3
```

---

## Security Essentials

A few security settings we should always configure:

- **Subnet**: Place the cluster in a private subnet with NAT gateway access for S3 and AWS API calls.
- **Security groups**: EMR creates default security groups, but in production we should use custom groups that restrict SSH to a bastion host.
- **Encryption**: Enable at-rest encryption for S3 (SSE-S3 or SSE-KMS) and in-transit encryption for inter-node communication.
- **Logging**: Always set `--log-uri s3://my-bucket/emr-logs/` to persist cluster logs beyond the cluster's lifetime.

```bash
aws emr create-cluster \
  --name "spark-secure" \
  --release-label emr-7.0.0 \
  --applications Name=Spark \
  --log-uri s3://my-bucket/emr-logs/ \
  --instance-groups \
    InstanceGroupType=MASTER,InstanceType=m5.xlarge,InstanceCount=1 \
    InstanceGroupType=CORE,InstanceType=r5.2xlarge,InstanceCount=4 \
  --use-default-roles \
  --ec2-attributes SubnetId=subnet-0abc1234,KeyName=my-keypair \
  --security-configuration my-security-config \
  --region us-east-1
```

---

## Cost Control Strategies

EMR clusters can get expensive fast. A few practices that keep costs manageable:

1. **Use transient clusters**: Spin up a cluster, run the job, terminate. Don't leave clusters running idle.
2. **Spot Instances for task nodes**: 60-90% savings on compute-only nodes with no data loss risk.
3. **Right-size instances**: Start small, monitor utilization via CloudWatch and the Spark UI, then adjust.
4. **Auto-termination**: Set `--auto-terminate` for step-execution clusters (covered in the next module), or configure an idle timeout.
5. **Reserved Instances for core nodes**: If we run clusters regularly, RIs on core nodes reduce baseline cost.

```bash
# Cluster that auto-terminates after completing its steps
aws emr create-cluster \
  --name "transient-etl" \
  --release-label emr-7.0.0 \
  --applications Name=Spark \
  --auto-terminate \
  --steps Type=Spark,Name="ETL Job",Args=[--class,com.example.ETL,s3://my-bucket/jars/etl.jar] \
  --instance-groups \
    InstanceGroupType=MASTER,InstanceType=m5.xlarge,InstanceCount=1 \
    InstanceGroupType=CORE,InstanceType=r5.xlarge,InstanceCount=2 \
  --use-default-roles \
  --ec2-attributes SubnetId=subnet-0abc1234,KeyName=my-keypair \
  --region us-east-1
```

---

## Quick Reference: Key CLI Flags

| Flag | Purpose |
|------|---------|
| `--release-label` | EMR version (determines Spark version) |
| `--applications` | Frameworks to install |
| `--instance-groups` | Node types, sizes, and counts |
| `--configurations` | Spark/Hadoop/Hive config overrides |
| `--bootstrap-actions` | Scripts to run on all nodes at startup |
| `--log-uri` | S3 path for persistent log storage |
| `--auto-terminate` | Terminate after all steps complete |
| `--use-default-roles` | Use default IAM roles |
| `--ec2-attributes` | Subnet, key pair, security groups |
| `--security-configuration` | Encryption and auth settings |
