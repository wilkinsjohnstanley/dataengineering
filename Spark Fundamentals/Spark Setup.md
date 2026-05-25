# Spark Setup

Getting Spark running locally is the first step. A local installation lets us develop and test without a cluster — same APIs, same code, just running on a single machine.

## Prerequisites

Spark requires **Java**. Specifically:

- **Java 8, 11, or 17** (Java 17 is recommended for Spark 3.4+)
- The `JAVA_HOME` environment variable must be set

Verify Java is installed:

```bash
java -version
```

If you see a version number (1.8.x, 11.x, or 17.x), you're good.

For PySpark, you also need **Python 3.8+**:

```bash
python --version
```

## Installing Spark

### Option 1: PySpark via pip (Recommended for This Training)

The simplest approach — install PySpark as a Python package:

```bash
pip install pyspark
```

This installs Spark along with the Python API. No separate Spark download needed. Verify it works:

```bash
pyspark
```

This launches the PySpark interactive shell. You should see the Spark banner and a `>>>` prompt. Type `spark.version` to confirm the version, then `exit()` to quit.

### Option 2: Full Spark Download

For the full distribution (includes `spark-submit`, `spark-shell` for Scala, configuration files):

1. Download from [spark.apache.org/downloads.html](https://spark.apache.org/downloads.html)
2. Choose a pre-built package for Hadoop (e.g., "Pre-built for Apache Hadoop 3.3")
3. Extract to a directory (e.g., `C:\spark` on Windows or `/opt/spark` on Linux/Mac)
4. Set environment variables:

```bash
# Linux/Mac — add to ~/.bashrc or ~/.zshrc
export SPARK_HOME=/opt/spark
export PATH=$SPARK_HOME/bin:$PATH

# Windows — set via System Properties > Environment Variables
# SPARK_HOME = C:\spark
# Add %SPARK_HOME%\bin to PATH
```

### Windows-Specific: Hadoop winutils

On Windows, Spark needs the Hadoop `winutils.exe` binary even for local mode:

1. Download `winutils.exe` for your Hadoop version from the winutils GitHub repository
2. Place it in a directory (e.g., `C:\hadoop\bin\winutils.exe`)
3. Set the environment variable:

```
HADOOP_HOME = C:\hadoop
```

Without this, you'll see errors about `null\bin\winutils.exe` when Spark tries to access the local filesystem.

## Verifying the Installation

### Quick Test in Python

```python
from pyspark.sql import SparkSession

spark = SparkSession.builder \
    .appName("setup-test") \
    .master("local[*]") \
    .getOrCreate()

# Create a simple DataFrame
data = [("Alice", 30), ("Bob", 25), ("Carol", 35)]
df = spark.createDataFrame(data, ["name", "age"])
df.show()

spark.stop()
```

If this prints a table with three rows, Spark is working.

### Using spark-submit (Full Distribution Only)

```bash
spark-submit --master local[*] my_script.py
```

This runs a PySpark script using the `spark-submit` launcher, which is how you'll submit jobs in production environments.

## Key Configuration for Local Development

When running locally, a few settings make life easier:

```python
spark = SparkSession.builder \
    .appName("local-dev") \
    .master("local[*]") \
    .config("spark.sql.shuffle.partitions", "8") \
    .config("spark.driver.memory", "4g") \
    .getOrCreate()
```

- **`master("local[*]")`** — Use all available CPU cores. `local[4]` would use exactly 4 cores.
- **`spark.sql.shuffle.partitions`** — Default is 200, which is too many for local work on small data. Set it to something like 8 for development.
- **`spark.driver.memory`** — Default is 1GB. Increase for larger local datasets.

## The Spark UI

When Spark is running, it launches a web UI at **http://localhost:4040**. This shows:

- Active and completed jobs
- Stages within each job
- Tasks, their duration, and where they ran
- Storage (cached RDDs/DataFrames)
- Environment configuration

We'll use the Spark UI extensively for debugging and performance tuning later. For now, just know it exists and that it launches automatically.
