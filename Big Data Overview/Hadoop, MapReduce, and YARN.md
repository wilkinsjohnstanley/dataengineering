# Hadoop: Evolution, MapReduce, and YARN

## The Evolution of Hadoop

### The Problem

By the early 2000s, the internet was generating data at a scale that traditional systems couldn't handle. Companies like Google and Yahoo were indexing billions of web pages — far too much data to store or process on any single machine, no matter how powerful.

Traditional relational databases scaled vertically — you bought a bigger, more expensive server. But there's a ceiling to that approach, both in terms of hardware limits and cost. The data was growing faster than any single machine could keep up with.

### Google's Papers

The intellectual foundation of Hadoop came from two papers published by Google:

The **Google File System (GFS) paper** in 2003 described a distributed file system designed to run on large clusters of commodity hardware. Instead of one expensive machine, data was split into chunks and spread across many cheap machines, with replication to handle failures. This solved the storage problem.

The **MapReduce paper** in 2004 described a programming model for processing large datasets in parallel across those same clusters. The system automatically handled distribution, parallelism, and fault tolerance — the programmer just needed to define the Map and Reduce steps. This solved the processing problem.

Google built these systems internally but didn't release the code. The papers described the concepts, not the implementation.

### Hadoop is Born

Doug Cutting and Mike Cafarella, working on an open-source web search engine called Nutch, read Google's papers and realized this was exactly what they needed. They built open-source implementations of both ideas: HDFS (modeled on GFS) and MapReduce.

The project was eventually donated to the Apache Software Foundation and named Hadoop — after Doug Cutting's son's toy elephant. Yahoo became an early adopter and major contributor, using Hadoop to process massive volumes of web data.

### Hadoop's Growth

Hadoop gained adoption quickly because it offered something that didn't previously exist in the open-source world: a reliable way to store and process petabytes of data on commodity hardware at a fraction of the cost of traditional enterprise solutions.

An ecosystem grew around it. Hive added a SQL interface. Pig offered a scripting language for data flows. HBase provided random-access storage on top of HDFS. Sqoop handled data transfer from relational databases. ZooKeeper managed cluster coordination. What started as two components (HDFS + MapReduce) became a full platform.

### Hadoop 1.x vs. 2.x

Hadoop 1.x had a significant architectural limitation: MapReduce was responsible for both processing data and managing cluster resources. The JobTracker (master) handled scheduling, resource allocation, and monitoring all at once. This meant the cluster could only run MapReduce jobs — no other processing framework could use the same resources.

Hadoop 2.x introduced YARN, which separated resource management from processing. This was the most important architectural change in Hadoop's history, and it's what made Hadoop a general-purpose platform rather than a MapReduce-only system. We'll cover YARN in detail in the third section.

---

## MapReduce

### What It Is

MapReduce is a programming model for processing large datasets in parallel across a distributed cluster. The programmer defines two functions — Map and Reduce — and the framework handles everything else: splitting the input, distributing work across nodes, managing failures, and assembling the final output.

It was designed for batch processing of very large datasets. It's not interactive, it's not real-time — it's built for jobs that churn through terabytes or petabytes of data and produce a result.

### How It Works

A MapReduce job has three phases:

**Map phase.** The input data is split into chunks. Each chunk is assigned to a mapper running on a node in the cluster. The mapper reads the input, applies a transformation or filter, and outputs key-value pairs. For example, if you're counting words in a document, the mapper reads each line, and for every word it sees, it emits (word, 1).

**Shuffle and sort phase.** The framework collects all the key-value pairs from every mapper, groups them by key, and sorts them. All values for the same key are sent to the same reducer. This is the most network-intensive phase — data is being moved between nodes across the cluster.

**Reduce phase.** Each reducer receives all the values for a given key and combines them into a final result. In the word count example, the reducer receives (word, [1, 1, 1, 1]) and sums the values to produce (word, 4).

### A Concrete Example: Word Count

Suppose you have a massive text file distributed across the cluster.

Input: "the cat sat on the mat the cat"

The mappers process their portions of the input and emit: (the, 1), (cat, 1), (sat, 1), (on, 1), (the, 1), (mat, 1), (the, 1), (cat, 1).

The shuffle phase groups by key: (the, [1, 1, 1]), (cat, [1, 1]), (sat, [1]), (on, [1]), (mat, [1]).

The reducers sum each group: (the, 3), (cat, 2), (sat, 1), (on, 1), (mat, 1).

Word count is the "hello world" of MapReduce. Real jobs are more complex, but the pattern is the same: distribute, transform, shuffle, aggregate.

### Why MapReduce Was Revolutionary

Before MapReduce, processing data at this scale required expensive custom-built systems or supercomputers. MapReduce made it possible for ordinary developers to write programs that automatically scaled across thousands of commodity machines. The framework handled parallelism, fault tolerance (if a node dies mid-job, the framework re-runs that task on another node), and data locality (it tries to run the computation on the node where the data already lives, minimizing network transfers).

### Why MapReduce Fell Out of Favor

Despite its importance, MapReduce has significant limitations that led to its replacement for most workloads:

**Disk I/O overhead.** MapReduce writes intermediate results to disk between the Map and Reduce phases. For multi-step jobs (which most real-world jobs are), this means repeated reads and writes to disk at every stage. This makes it slow.

**Only two operations.** Every problem has to be expressed as a sequence of Map and Reduce steps. Some operations that are straightforward in SQL (joins, for example) become awkward chains of multiple MapReduce jobs.

**High latency.** Even simple jobs have significant startup overhead. MapReduce was designed for large batch jobs, not interactive queries. Running a quick count over a table might take minutes just in framework overhead.

**No native iteration.** Machine learning algorithms that need to iterate over data many times (gradient descent, for example) are painfully slow because each iteration is a separate MapReduce job with full disk I/O.

**Verbose to write.** A word count in MapReduce requires dozens of lines of Java boilerplate. The same logic is a one-liner in Spark or a simple SQL query in Hive.

Apache Spark addressed all of these issues — processing data in-memory, supporting a much richer set of operations, and running orders of magnitude faster for most workloads. MapReduce is still available in Hadoop, but new development has largely moved to Spark.

---

## YARN (Yet Another Resource Negotiator)

### The Problem YARN Solved

In Hadoop 1.x, the MapReduce framework did double duty: it was both the processing engine and the resource manager. The JobTracker managed which tasks ran on which nodes, how much memory and CPU each task got, and what to do when tasks failed — all while also being responsible for the MapReduce execution logic.

This created two problems. First, the JobTracker was a single point of failure and a scalability bottleneck — every job in the cluster depended on it. Second, and more importantly, because resource management was baked into MapReduce, the cluster could only run MapReduce jobs. If you wanted to run a different processing framework, you needed a separate cluster.

### What YARN Is

YARN is the resource management layer introduced in Hadoop 2.x. It separated resource management from processing, turning Hadoop from a MapReduce-only system into a general-purpose platform that could run any processing framework.

Think of YARN as the operating system of the cluster. Just like your laptop's OS manages CPU and memory across multiple applications, YARN manages cluster resources across multiple processing frameworks.

### YARN's Architecture

**ResourceManager (RM)** runs on the master node. It has two main components: the Scheduler, which allocates resources to applications based on policies and capacity, and the ApplicationsManager, which accepts job submissions and launches the per-job ApplicationMaster.

**NodeManager (NM)** runs on every worker node. It monitors the resources (CPU, memory) available on that node, reports back to the ResourceManager, and manages the containers (isolated resource allocations) running on its machine.

**ApplicationMaster (AM)** is one per job. When a job is submitted, YARN launches an ApplicationMaster for it. The AM negotiates resources from the ResourceManager, works with NodeManagers to launch and monitor tasks in containers, and handles failures for that specific job. Different frameworks provide their own ApplicationMaster implementations — Spark has one, MapReduce has one, Tez has one.

**Containers** are the actual units of resource allocation. A container is a bundle of CPU and memory on a specific node. The ApplicationMaster requests containers from the ResourceManager, and tasks run inside those containers on the worker nodes.

### How a Job Runs on YARN

A client submits a job to the ResourceManager. The ResourceManager allocates a container for the ApplicationMaster and launches it. The ApplicationMaster calculates what resources it needs, requests containers from the ResourceManager, and once granted, contacts the NodeManagers on those nodes to launch tasks in the containers. As tasks complete or fail, the ApplicationMaster manages retries and reports progress. When the job finishes, the ApplicationMaster deregisters and its containers are released.

### Why YARN Matters

YARN's real impact was decoupling. Once resource management was separated from processing, Hadoop became a shared platform:

Spark, Tez, Hive, Flink, and other engines could all run on the same cluster, managed by the same resource layer, reading from the same HDFS data. Organizations didn't need separate clusters for batch processing, interactive queries, and machine learning — YARN let them share one cluster efficiently.

This is what made Hadoop 2.x a viable enterprise platform and what allowed the ecosystem to grow beyond MapReduce. Without YARN, Spark might never have gained traction as quickly as it did — YARN gave it a cluster to run on.

### YARN in the Modern World

YARN is still widely used, particularly in on-premises Hadoop deployments. Spark, which is the dominant processing engine today, can run on YARN as one of its cluster managers (the others being Spark Standalone and Kubernetes).

In cloud environments, managed services often abstract YARN away — you submit a Spark job to EMR or Databricks and don't think about the resource layer. But under the hood, YARN (or a similar resource manager) is often still doing the work.

For students heading into Spark and Scala, the key takeaway about YARN is: it's the layer that lets multiple processing frameworks share a cluster's resources. You'll interact with it when configuring and submitting jobs, but you won't write YARN code directly.