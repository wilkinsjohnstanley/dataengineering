## Unit

# Hadoop Hive

## Links

* [Required Questions](#required-questions)
* [Preferred Questions](#preferred-questions)
* [Stretch Questions](#stretch-questions)

## Required Questions

* **What is Big Data? What are the 5 V's of Big Data?**
    * Big Data refers to extremely large datasets that cannot be managed, processed, or analyzed using traditional data processing tools. 
    * These datasets are characterized by their volume, velocity, variety, veracity, and value.  
        * **Volume**: Refers to the amount of data generated and stored. It is the most obvious aspect of big data. 
        * **Velocity**: Refers to the speed at which data is generated and processed to meet the demands. 
        * **Variety**: Refers to the different types of data (structured, semi-structured, and unstructured) from various sources. 
        * **Veracity**: Refers to the quality and accuracy of the data. 
        * **Value**: Refers to the ability to turn data into actionable insights and derive economic value from it.  

* **What are some common HDFS commands?**
    * **`ls`**: Lists files in a directory. 
        * **`hdfs dfs -ls /path/to/directory`** 
    * **`put`** or **`copyFromLocal`**: Uploads a file from the local file system to HDFS. 
        * **`hdfs dfs -put localfile /path/to/hdfs/directory`**
        * **`hdfs dfs -copyFromLocal <local_source> <hdfs_destination>`**
    * **`get`** or **`copyToLocal`**: Downloads a file from HDFS to the local file system. 
        * **`hdfs dfs -get /path/to/hdfs/file localpath`** 
        * **`hdfs dfs -copyToLocal <hdfs_source> <local_destination>`** 
    * **`rm`**: Deletes a file or directory in HDFS. 
        * **`hdfs dfs -rm /path/to/hdfs/file`** 
    * **`mkdir`**: Creates a new directory in HDFS. 
        * **`hdfs dfs -mkdir /path/to/hdfs/directory`**

* **What are some commonly used InputFormats?**
    * **TextInputFormat**: The default InputFormat, each record is a line of input. 
    * **KeyValueTextInputFormat**: Each line is divided into key and value parts based on a configurable delimiter. 
    * **SequenceFileInputFormat**: Used for reading sequence files, which are binary key-value pairs. 
    * **CombinedFileInputFormat**: Splits input files into larger chunks to reduce the number of mappers. 

* **Name and Explain some file formats that are supported in Hadoop.**
    * 
    | Format    | Type     | Advantages                                         | Disadvantages                              | Use Cases                                    |
    |----------|-----------|---ue pairs | Efficient serialization, compression        | Not human-readable                   | Intermediate data processing                 |
    | Avro     | Binary with schema     | Self-describing, efficient, schema evolution | Not human-readable                  | Data serialization and schema evolution      |
    | Parquet  | Columnar               | Efficient for large-scale processing, high compression | Not human-readable        | Big data processing, analytics               |
    | ORC      | Columnar               | High compression, efficient read performance | Not human-readable                  | Hive, high read performance                  |
    | RCFile   | Hybrid (row-column)    | Balanced storage, optimized for Hive        | Less popular than Parquet/ORC        | Hive, intermediate processing                |
    | JSON     | Text-based             | Human-readable, supports nested structures   | Less efficient for large-scale data | Configurations, simple data exchange         |

* What is Hive?
  * Data Warehouse tool which runs as an abstraction of MapReduce. It utilizes SQL engines to execute SQL queries, which translate into actual MapReduce job which queries data in HDFS. Data can be mapped through a schema directly in HDFS or it can be copied locally into the warehouse.

* Does Hive support all CRUD operations?
  * Yes but no. Hive works with a Schema on Read. Tables in Hive are directories, and loads put the data in the warehouse directory. Everytime a query runs, data gets loaded into the actual schema (MetaStore). This means that data get's loaded once, then read. So Hive supports SELECT, and partially supports INSERT, UPDATE, AND DELETE (but they work only for specific use cases, are not recommended, and do not fully support ACID properties).
  * Hive is meant to be used as LOAD once, SELECT many times.-------------------------------------------------|--------------------------------------------|----------------------------------------------|
    | Text     | Plain text             | Simple, human-readable                      | Not efficient for large-scale data   | Basic text storage                           |
    | Sequence | Binary key-val

* Which are the Hive data types?
  * Numbers: tinyint (byte), smallint (short), int, bigint (long), double, float, decimal (higher precision). String: varchar, string. Special: boolean, binary. Complex: Struct, Map, Array
  * All datatypes in Hive are "SerDe", which means they can be Serialized and Deserialized.

* How do you create a table with data in Hive?
  * First you need to create the schema:

    ```sql
    CREATE TABLE EMP (id int, name String, age int)
    ROW FORMAT DELIMITED
    FIELDS TERMINATED BY ','
    LINES TERMINATED BY '\n'
    STORED AS TEXTFILE;
    ```

* How do you load data into Hive?
  * `LOAD DATA INPATH "<HDFS_DIRECTORY>" INTO TABLE EMP;`
  * This commands moves files from HDFS to: `HDFS:/user/hive/warehouse/dbname.db/data.csv`

* What if I have the data locally and want to load the data into the table and copy the data to HDFS?
  * (Copy into HDFS) Add: `LOAD DATA LOCAL INPATH "<HDFS_DIRECTORY>" INTO TABLE EMP;`
  * This commands copies files from local to HDFS

* Which are the different INSERT and LOAD into Hive procedures?
    1. Appending (default)
    2. Overwrite
    3. Local

* What happens if the table already has data in Hive?
  * Data gets appended, however, there is a way to overwrite it:
  * Add: LOAD DATA OVERWRITE INPATH ""<HDFS_DIRECTORY>"" INTO TABLE EMP;"

* How do you specify within the create command that a table is external?
  * add -> `location "<HDFS_DIRECTORY>"` to the `CREATE` command

* When loading, what happens if Hive finds an discrepancy between the data and the defined schema?
  * It adds `NULL` to those fields were there is a mismatch.

* How do you export a SELECT statement into a file?
  * `CREATE TABLE ... AS SELECT .... [LOCATION ...]`

* What are partitions in Hive? How do they improve queries?
  * When a column is partitioned, that particular column is stored in a separate folder. This means that if the partitioned column appears in a where clause, only the column file gets read, and a full table scan can be avoided.

* What is a Hive bucket?
  * Bucketing is similar to partition except that a bucket isn’t based on a logical division. The data is simply split by the user-defined number of buckets and hashed. Can be created on one column or on a partitioned table to further split data for query performance improvement. Buckets are stored as file within the table’s directory whereas a partition creates a directory. Partitions can be on more than one column. Help speed up queries by reducing shuffling during joins/aggregations. Bucketing is mostly good for data with high unique values like prices/age/date/time etc

* How do you specify a partition in the CREATE command and then load data?

  ```sql
  CREATE TABLE EMP (id int, name String)
  PARITIONED BY (age int) [LOCATION ...]

  This will create a logical column age now and data will be stored like: age=16/emp16.txt....

  LOAD ... INTO TABLE EMP
  PARTITION(age=21),
  PARTITION(age=23),
  PARTITION(age=25),
  ...
  ```
  
  * We can also add sub directories in the partition with: PARTITION(year=2016,'type=samsung') -> Samsung products that were sold in the year 2016 (needs different table)
  * It's good to use partitions with low cardinality columns: year, date, race, etc.

* How do you specify a bucket in the `CREATE` command?

  ```sql
  PARTITIONED BY ...
  CLUSTERED BY (column) [SORTED BY (column2)] INTO N BUCKETS
  ```

* How do you insert into a bucket or partition?
  * `INSERT OVERWRITE <TABLE> .... PARTITION (age=value) SELECT ...`

* How to create a table?

  ```sql
  create table tablename (field type, filed type, filed type) row format delimited fields delimited by ‘,’
  ````

* Do we have views in hive?

  ```sql
  CREATE VIEW [IF NOT EXISTS] view_name [(column_name [COMMENT column_comment], …) ]
  [COMMENT table_comment]
  AS SELECT …
  ```

* However, to drop a Hive view, use the following syntax:

  ```sql
  DROP VIEW view_name
  The following query drops a view named as emp_35000:
  hive> DROP VIEW emp_35000;
  CREATE INDEX index_name
  ON TABLE base_table_name (col_name, ...)
  AS 'index.handler.class.name'
  ```

* How to load data into a table?
  * `Load data <local> inpath ‘user/jesse/file.txt’ INTO tableName`

* How to query data in a table?
  * SQL select statement

* How to filter the records from a query?
  * Use a where clause

* How to group records and find the count in each group?
  * `Count(\*) GROUP BY <column>` write the output of a query to HDFS? You can save to a file by creating a new table and inserting your select statement with insert overwrite table. The table can be created prior to the query or in the same query.

* How to specify we're reading from a csv file?
  * HIVE=>There is no requirement. Create the table as a comma delimited file and load it. SPARK->To read CSV into datafrom use spark.read.csv(“filepath”)

## Preferred Questions

* **What is Hadoop and its core components?/What are the core components of Hadoop architecture?**
    * Hadoop is an open-source framework that allows for the distributed processing of large datasets across clusters of computers using simple programming models. 
    * The core components of Hadoop are: 
        * **Hadoop Distributed File System (HDFS)**: A distributed file system that stores data across multiple machines. 
        * **Yet Another Resource Negotiator (YARN)**: A resource management layer that schedules jobs and manages resources. 
        * **MapReduce**: A programming model for processing large datasets in parallel across a Hadoop cluster. 

* **Explain the architecture of HDFS.**
    * HDFS architecture consists of: 
        * **NameNode**: The master server that manages the file system namespace and regulates access to files by clients. 
        * **DataNode**: The worker nodes that store and retrieve data blocks as instructed by the NameNode. 
        * **Secondary NameNode**: A helper node that periodically takes snapshots of the NameNode's metadata, which can be used to restore the NameNode in case of failure. 

* **How does HDFS ensure fault tolerance?**
    * HDFS ensures fault tolerance by replicating each data block multiple times (default is three) across different DataNodes. 
    * If a DataNode fails, the system can still retrieve the data from other replicas. 

* **What is YARN in Hadoop? What are the key components of Yarn?** 
    * Yarn (Yet Another Resource Negotiator) is the cluster resource management layer that handles resource allocation and job scheduling. 
    * It was introduced in Hadoop 2.0 to overcome the limitations of the traditional MapReduce framework, mainly to decouple resource management from job scheduling and monitoring.
        * **ResourceManager**: The master daemon that manages all resources in the cluster. 
        * **NodeManager**: Manages resources on a single node, monitors containers, and reporting to the ResourceManager. 
        * **ApplicationMaster**: Manages the lifecycle of an application and negotiates resources from the ResourceManager. 
        * **Container**: A collection of physical resources (CPU, memory) allocated to a specific application on a node. 

* **What is MapReduce, and how does it work in Hadoop?**
    * MapReduce is a programming model and processing technique for large datasets. 
    * It divides the processing into two phases: 
        * **Map Phase**: Processes input data and generates key-value pairs. 
        * **Reduce Phase**: Aggregates the key-value pairs generated by the Map phase and produces the final output. 
    * The process typically involves: Splitting, Mapping, Shuffling, Reducing, and Writing the output.

* **Describe the basic workflow/stages of a MapReduce job.** 
    * **Input Splits**: The input data is split into chunks. 
    * **Map Tasks**: Each input split is processed by a Mapper which transforms input records into intermediate key-value pairs. 
    * **Shuffle and Sort**: The framework groups all intermediate values associated with the same key. 
    * **Reduce Tasks**: The Reducer processes each group of intermediate key-value pairs to generate the final output. 
    * **Output**: The final output is written to the HDFS. 

* What is the Hive Metastore and where is it located?
  * It contains metadata (schema) of the column names, types, partition information, bucketing information, SerDe (Serialize-Desirialize) information about the tables. It also contains the actual data in HDFS.
  * It is located in: HDFS -> `/user/hive/warehouse`

* What is the difference between a Managed and an External table?
  * If a managed table gets deleted, both the schema and the files get deleted. If an external table gets deleted, the files don't.

* Provide an example of a good column or set of columns to partition on:
  * State Abbreviation might be an appropriate partition. Possibly city according to the size and number of cities, perhaps breaking up city into alphabetical chunks A-Z. Columns which do not have a wide range of values involved

* What's the benefit of partitioning?:
  * Partitioning can speed up queries since only the subdirectory specific to that partition must be scanned. Effective for low volume but group by and some other queries can end up taking a massive amount of time on huge data sets. Reduces query latency by scanning only partitioned data instead of the whole data set

* What does a partitioned table look like in HDFS?
  * The database will a subfolders housing the separate table branches. Ex. City.db/city_name_part and the naming convention of branches will be branch=los_angeles

* What does it mean to have data skew and why does this matter when bucketing?
  * When one column has what is considered a large amount of data compared to the other columns. Can cause lag. If you know it’s skewed you can call skewed by (key) on

* What does a bucketed table look like in HDFS?
  * It looks like a series of files in the table directory with 000001_0 – 00000#\_0 names

* Can you use bucketing without partitioning?
  * Bucketing was created with the principle of fixing the issue of "over partitioning" to create more manageable pieces of data. However, bucketing is possible without partitioning.

* What is beeline?
  * Beeline is a Hive client Command Line Interface for HiveServer2. Connects directly to HDFS and Hive Metastore and can only be use on a host with access to those services. So JDBC is automatically created. Just uses one jar. Must set library and connection string and is generally faster than regular

## Stretch Questions

* **How can you change the replication factor of a file in HDFS?** 
    * Use the **`-setrep`** command to change the replication factor. 
        * **`hdfs dfs -setrep -w 5 /path/to/file`** 
        * The **`-w`** option waits for the replication to complete before returning. 

* What is dynamic partitioning in Hive and how do we enable it?
  * We can let Hive dynamically decide the partitions based on the partitioned column. For this we need to: SET hive.exec.dynamic.partition=true;

* How do you enable Bucketing in Hive?
  * `SET hive.enforce.bucketing=true`

* What does strict mode not allow you to do in Hive?
  1. Inserting into a partition without specifying at least one constant partition key (this is why we usually disable strict mode when we want dynamic partitioning)
  2. Selecting from a table that has partitions without a WHERE clause
  3. Performing an ORDER BY without LIMIT
  4. Performing a CROSS JOIN

* What is Pig?
  * It's a Scripting tool part of the Hadoop ecosystem which can ingest any kind of data without a particular schema. You can achieve in Pig what you can in Hive, however, Pig is more suitable for unstructured data.