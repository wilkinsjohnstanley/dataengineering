# File Formats

You've already worked with CSV, JSON, and Parquet. You've read data from each one, written data back out, and if you were paying attention, you noticed that Parquet files were smaller and some operations felt faster. This session is about understanding *why*. What's actually happening when you choose a file format? What trade-offs are you making, whether you realize it or not?

By the end of this session you should be able to look at a data problem and say, with justification, "this data should be stored as _____ because _____."

---

## Why File Format Matters

When you store data, you're making a decision that affects everything downstream. The format you choose determines how much disk space the data consumes, how fast it can be read back, what kinds of queries perform well against it, and what tools can work with it. These concerns are often in tension with each other. A format that's easy for humans to read is usually wasteful for machines to process. A format that's fast to query analytically is usually slower to write. There is no universally best format. There are trade-offs, and the right choice depends on what you're doing with the data.

Think about the Ridgeline Supply pipeline you built. You started with CSV because that's what the source system gave you. You wrote the cleaned output as Parquet because that's what the exercise told you to do. But why Parquet? Why not write cleaned CSV back out? The answer has everything to do with how data is physically laid out on disk.

---

## Row-Oriented vs Columnar Storage

This is the most important concept in this session. Every file format falls into one of two categories based on how it organizes data physically, and that physical organization determines what the format is good at.

### Row-Oriented Storage

In a row-oriented format, all the values for a single record are stored together. If you have a table with columns `order_id`, `product`, `quantity`, and `price`, a row-oriented format stores them like this on disk:

```
[1001, "Stapler", 5, 12.99] [1002, "Desk Lamp", 1, 45.00] [1003, "Paper", 10, 8.50] ...
```

Every record is a contiguous block. To read one complete record, you go to one place on disk and read it straight through.

This layout is ideal when you need entire records. Inserting a new row is fast — you just append it. Looking up a specific record is straightforward. Transactional databases (the kind you know from SQL Server or PostgreSQL) use row-oriented storage because their workloads are dominated by operations on individual records: insert this order, update that customer, look up this account.

The problem shows up when you want to do analytics. Say you want the average price across all 1,500 transactions in the Ridgeline Supply data. You only need the `price` column, but in a row-oriented format, the price is embedded inside each record alongside every other column. To read prices, you have to read entire records and throw away everything except the one field you care about. For a table with 5 columns, you're reading 5x more data than you need. For a table with 50 columns, you're reading 50x more.

### Columnar Storage

In a columnar format, all the values for a single column are stored together:

```
order_id: [1001, 1002, 1003, ...]
product:  ["Stapler", "Desk Lamp", "Paper", ...]
quantity: [5, 1, 10, ...]
price:    [12.99, 45.00, 8.50, ...]
```

Now if you want the average price, you read just the price column. Nothing else gets touched. On a wide table with many columns, this difference is enormous.

Columnar storage has a second advantage: compression. Values in the same column tend to be similar — a `region` column might contain only four distinct values repeated hundreds of times. When similar values are packed together, compression algorithms can shrink them dramatically. Row-oriented formats mix different types and values together, which compresses poorly.

The trade-off is that writing full records is more complex (each column value goes to a different location), and reading a complete record requires gathering values from multiple places. For transactional workloads, columnar storage is a poor fit. For analytical workloads, it's almost always better.

This is the dividing line. When you hear "columnar," think "built for analytics." When you hear "row-oriented," think "built for transactions and record-level operations."

---

## The Formats

### CSV

CSV is the simplest possible data format. It's plain text, values separated by commas (or tabs, or pipes), one record per line. There's no embedded schema, no type information, no metadata. A CSV file doesn't know that `price` is a decimal and `quantity` is an integer — it's all just text.

You already know CSV's advantages. Everything can produce it and everything can read it. You can open it in a text editor or a spreadsheet. When a vendor sends you data, when you export from a legacy system, when a non-technical colleague hands you a file, it's almost certainly CSV. It's the lingua franca of data exchange.

You've also already experienced its problems. In the Spark exercises, you dealt with type inference issues, malformed rows, and quoting edge cases. Those are symptoms of a deeper issue: CSV has no structure. There's no guarantee that row 500 has the same number of fields as row 1. There's no way to read just one column without scanning the entire file. There's no compression. At scale — millions of rows, dozens of columns — CSV files are bloated and slow.

CSV's role in professional data engineering is the **landing zone**. Data arrives as CSV, and one of the first things your pipeline does is convert it to something better. You almost never want CSV as your final storage format.

### JSON

JSON is self-describing and flexible. Each record carries its own field names, and fields can contain nested structures — objects within objects, arrays within fields. This makes JSON a natural fit for semi-structured data where records don't all have the same shape, or where the data is inherently hierarchical.

You encounter JSON constantly in the real world. REST APIs return JSON. Event logs are often JSON. Configuration files are JSON. When a web application emits clickstream data or a microservice writes to a message queue, the payload is usually JSON.

JSON shares CSV's row-oriented nature — each record is self-contained — but adds the overhead of repeating field names in every single record and the verbosity of its syntax (braces, brackets, colons, quotes). A JSON file is typically larger than an equivalent CSV, and parsing it is slower. Like CSV, there's no way to read a single column without reading every record.

JSON is excellent for data interchange and for representing complex structures. It's poor for analytical storage. Like CSV, it's a format you encounter at the edges of your pipeline, not something you'd choose for the data at rest in your lake.

### Parquet

Parquet is the format you'll use most in analytical data engineering. It's columnar, binary (not human-readable), and stores the schema directly in the file. When you write a DataFrame to Parquet, the column names, types, and nullability are all embedded in the file's metadata.

Parquet organizes data into **row groups** — horizontal slices of the table, typically containing many thousands of rows. Within each row group, data is stored by column in **column chunks**. Each column chunk can be compressed independently. At the end of the file, a **metadata footer** describes the schema, the row groups, and statistics about each column chunk (min/max values, null counts).

This structure enables two features that make Parquet fast for analytics:

**Projection pushdown** means that when you query only a subset of columns, Spark reads only those column chunks and skips the rest entirely. A `SELECT product, price FROM sales` on a 20-column Parquet table reads roughly 2/20ths of the data. On CSV, it reads everything.

**Predicate pushdown** uses the min/max statistics in the metadata footer to skip entire row groups. If you filter `WHERE price > 100` and a row group's max price is 50, Spark skips that row group without reading a single value from it. This only works because the statistics are pre-computed and stored in the metadata.

Parquet is the default analytical storage format across the modern data stack. Spark, Hive, Presto, Trino, Athena, BigQuery — they all read and write Parquet natively and optimize for it. When you're deciding how to store processed data in a data lake, the answer is almost always Parquet unless you have a specific reason to choose something else.

### ORC

ORC (Optimized Row Columnar) is another columnar format that was developed specifically for Apache Hive. It serves the same purpose as Parquet — columnar storage with compression and predicate pushdown — and for most practical purposes the two formats are comparable in capability.

Where you'll encounter ORC is in organizations that built their data infrastructure around Hive. If a company's data warehouse has been running on Hive for years, their tables are likely stored as ORC. Some Presto and Trino deployments use ORC as well.

The modern ecosystem has largely standardized on Parquet. New projects, new tools, and new platforms default to it. You should know that ORC exists and understand that it's a columnar peer to Parquet, but you don't need to invest deeply in its specifics.

### Avro

Avro is the odd one in this list because it's row-oriented in a world that's moving columnar. Its distinguishing feature is that the schema is embedded in the file and designed to evolve — you can add fields, remove fields, and Avro handles the compatibility checking for you.

This makes Avro valuable in a specific context: data serialization and streaming. When you get to Kafka later in this course, you'll see Avro used extensively. A Kafka producer serializes records as Avro, registers the schema in a schema registry, and consumers can deserialize the data even if the schema has changed since the original write. That schema evolution capability is what makes Avro important.

For analytical storage, Avro isn't the right choice — it's row-oriented and doesn't give you the column pruning and compression benefits of Parquet. But for moving data between systems, especially in streaming architectures, it's a standard tool. File it away; you'll see it again.

---

## Choosing a Format

The decision usually isn't "which format is best?" — it's "which format is right for this stage of the pipeline?"

Data enters your system in whatever format the source provides. A flat file extract from an ERP system is CSV. An API response is JSON. A Kafka topic is Avro. You don't get to choose the ingestion format. That's the **landing zone**, and the data sits there only long enough for your pipeline to pick it up.

Your pipeline reads from the landing zone, cleans and transforms the data, and writes it to the **analytical storage layer**. This is where format choice matters, and the answer is almost always Parquet. It's columnar, compressed, widely supported, and every major query engine optimizes for it.

The conceptual model is straightforward: **land in whatever format arrives, store in Parquet for analytics, use Avro for streaming interchange.** There are exceptions, but this covers the vast majority of what you'll encounter.

This is also a useful frame for understanding what your pipeline *is*. At its core, a data pipeline takes data from one format and shape and produces data in another format and shape. The Ridgeline Supply pipeline you built did exactly this — it read CSV, cleaned it, and wrote Parquet. That pattern is the backbone of data engineering.

---

## Thought Questions

- You have a 50-column table but your queries only ever touch 4 columns. What format do you want for storage and why? What changes if your queries regularly need all 50 columns?

- A vendor sends you data as JSON with deeply nested fields. You need to make it queryable for analysts. What steps are involved, and what format does it end up in?

- Why would you ever keep CSV around if Parquet is better in almost every way for analytical workloads? Think about the full lifecycle, not just the query.