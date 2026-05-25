# The Data Lake Problem

You've already worked with CSV, JSON, and Parquet. You know what happens physically when you store data in different formats, why Parquet is the default for analytics, and why CSV sticks around at the edges. Now the question shifts: once that data is sitting on disk as Parquet files, what can go wrong?

The answer is: quite a lot. And the problems aren't obvious until you've been burned by them.

You come from a database background. You're used to a world where transactions are atomic, schemas are enforced, and concurrent users don't corrupt each other's work. A data lake doesn't give you any of that. Understanding what you lose — and why — is the foundation for understanding open table formats.

---

## A Quick ACID Refresher

You know ACID from your database coursework. This isn't a deep review — it's a frame for the conversation that follows.

**Atomicity** means a transaction either completes entirely or has no effect. If you're inserting 1,000 rows and the operation fails at row 600, none of the 1,000 rows are visible. The database rolls back to the state before the transaction started.

**Consistency** means the database moves from one valid state to another. Constraints, foreign keys, data types — the rules you define are enforced on every write. You can't end up in a state that violates those rules.

**Isolation** means concurrent transactions don't interfere with each other. Two users running queries at the same time each see a coherent view of the data, even if writes are happening simultaneously.

**Durability** means that once a transaction is committed, it survives failures. Power goes out, server crashes — the data is still there when the system comes back.

These four properties are so fundamental to databases that you probably take them for granted. You've never had to worry about a half-finished INSERT being visible to other users, or a schema constraint being silently ignored. The database handles it.

Now think about what a data lake actually is.

---

## A Data Lake Is Just Files in a Folder

Strip away the marketing and a data lake is simple: it's files stored in a distributed file system or object store (HDFS, S3, Azure Data Lake Storage), with a metastore (like the Hive metastore) that maps table names to file locations. When you write a DataFrame to a path as Parquet, you're putting files in a directory. When you query that "table," Spark lists the files in the directory and reads them.

There's no database engine managing those files. There's no transaction log. There's no process watching for concurrent access. The files just sit there.

What ACID properties do you get?

**Durability** — yes, assuming the storage system is reliable. S3 and HDFS both replicate data. Your files will survive hardware failures.

**Atomicity** — no. If your Spark job writes 10 Parquet files and crashes after writing 6, those 6 files are on disk and visible to anyone who reads the directory. There's no rollback.

**Consistency** — no. Nothing enforces that the data in file 7 has the same schema as the data in file 1. Nothing prevents you from writing invalid data.

**Isolation** — no. If someone queries the table while you're writing to it, they might read some new files and some old files. They see a state of the data that never actually existed as a coherent whole.

One out of four. That's the starting point.

---

## What Goes Wrong

These aren't hypothetical problems. They're things that happen in production data lakes regularly, and understanding them is essential to understanding why tools like Delta Lake and Apache Iceberg were built.

### Partial Writes

Your pipeline processes a day's worth of Ridgeline Supply sales data and writes the output as partitioned Parquet — one directory per region, multiple files per directory. The job is supposed to write files to all four regions: West, East, Midwest, South.

The job crashes halfway through. West and East have their new files. Midwest has one of three files. South has nothing.

What does the table look like now? It depends on which files a reader happens to pick up. West and East show updated data. Midwest shows a partial update — some transactions are there, others aren't. South still shows yesterday's data. No one querying this table gets a correct answer, and there's nothing in the system that tells them the data is in a bad state.

In a database, this can't happen. The transaction would roll back and the table would still reflect the last successful write. In a data lake, the partial files are just there. You have to notice the problem, figure out which files are bad, and manually clean them up.

### Dirty Reads

An analyst runs a query at 2:15 PM. Your pipeline starts writing new data at 2:14 PM and finishes at 2:18 PM. The analyst's query happens to read some files that were already written and misses some that haven't landed yet.

The analyst gets a result based on a mix of old and new data — a state that never existed as a complete dataset. They might not even realize anything is wrong. The numbers just look slightly off, or they don't, and the inconsistency goes undetected.

This is the isolation problem. In a database, the analyst's query would either see the data as it was before the write started or after the write completed, never a mix. With files in a folder, there's no mechanism to provide that guarantee.

### Concurrent Writers

Two pipelines write to the same table at the same time. Maybe one is doing a daily refresh and another is doing a late-arriving data backfill. Depending on how they're configured, one might overwrite the other's output entirely. Or they might both succeed but produce a directory full of files from two different, incompatible runs.

There's no locking mechanism, no conflict detection, no coordination between writers. The file system accepts whatever gets written. It's the job of whoever built the pipeline to make sure this doesn't happen, usually through scheduling conventions and hoping nothing runs late.

### No Rollback

You deployed a new version of your pipeline. It ran successfully and wrote output. Two hours later you discover a bug in the transformation logic — the revenue calculations are wrong. The previous version of the data was overwritten. It's gone.

In a database, you'd roll back the transaction or restore from a point-in-time backup. In a basic data lake, your options are to re-run the previous pipeline version (if you still have the source data and the old code) or accept the bad data until you can fix it. There's no built-in mechanism to go back to "what this table looked like yesterday."

---

## The Schema Problem

Transactional integrity isn't the only thing you lose. Schema management in a data lake is equally fragile, just in different ways.

### Schema on Write vs Schema on Read

In a traditional database, schema is enforced **on write**. You define a table with typed columns, and any INSERT that doesn't match the schema is rejected. You can't put a string in an integer column. You can't add a field that the table definition doesn't have. This rigidity is the point — it guarantees that any data in the table conforms to the expected structure.

In a data lake, schema is typically applied **on read**. You write files to a directory, and when you read them, Spark infers or applies a schema at that point. Nothing stops you from writing a Parquet file with a completely different set of columns into the same directory as your existing data. The write succeeds. You find out there's a problem when a query fails or returns unexpected results.

### What Parquet Gives You (and What It Doesn't)

Parquet files have their schema embedded in the file metadata. When Spark reads a single Parquet file, it knows exactly what columns exist and what types they are. That's more than CSV gives you.

But the schema is **per file**. There's nothing that enforces consistency across files in the same directory. File one might have columns `[order_id: int, price: double, region: string]`. File two, written three months later after a pipeline change, might have columns `[order_id: long, price: decimal, region: string, discount: double]`. Both are valid Parquet files. Both live in the same "table." When Spark reads them together, it has to reconcile the difference. Sometimes it handles it gracefully. Sometimes it throws an error. Sometimes it silently coerces types and produces wrong results.

### When Schemas Change

Schemas change because the real world changes. A business adds a new product category and the source system gets a new field. A vendor changes their API response format. A data team decides to rename columns for clarity.

These changes propagate downstream. If an upstream team adds a column to their output, every pipeline that reads that output encounters a schema it didn't expect. The question is what happens next.

**Schema enforcement** means rejecting writes that don't match the expected schema. If you define a table as having columns A, B, and C, a write that includes column D gets rejected. This is safe — you'll never have inconsistent schemas in your table — but it's rigid. Every schema change requires an explicit migration step before new data can land.

**Schema evolution** means allowing the schema to change in controlled ways. Not every change is safe, and the rules about what's allowed vary by tool:

Adding a new nullable column is generally safe. Existing data just has `null` for the new field, and new data includes it.

Widening a numeric type — `int` to `long`, for instance — is generally safe because no data is lost.

Removing a column that downstream consumers depend on is dangerous. Their queries break or return nulls where they expected values.

Narrowing a type — `long` to `int` — risks data loss if values exceed the smaller type's range.

Renaming a column is deceptively risky. To the storage layer, a rename looks like one column was removed and a different one was added. Anything that referenced the old name breaks.

The challenge is that plain Parquet files in a data lake give you no mechanism for either enforcement or evolution. You get whatever schema each file happens to have, and you deal with the inconsistencies at read time.

---

## The Setup

By now the picture should be clear. A data lake built on plain files gives you cheap, scalable storage and the flexibility to store anything. But you lose transactional safety, schema integrity, and the ability to recover from mistakes. These aren't minor inconveniences — they're the kind of problems that cause incorrect analytical results, broken pipelines, and late-night debugging sessions.

Traditional databases solve all of these problems but don't scale well for the analytical workloads that data lakes are built for. You wouldn't run a petabyte-scale analytical warehouse on PostgreSQL.

So the question becomes: can you get the scalability and flexibility of a data lake with the transactional guarantees of a database?

That's the exact problem that open table formats — Delta Lake and Apache Iceberg — were built to solve. They add a **transaction log** on top of the same Parquet files you're already writing, giving you atomicity, isolation, schema enforcement, and the ability to roll back. The underlying storage is still files in a folder. The difference is the metadata layer that manages them.

For now, sit with the problems. They'll make the solutions make sense.

---

## Thought Questions

- Your pipeline writes to a data lake every hour. The 3 AM run fails halfway through. What does the 8 AM analyst see when they query the table? What would they see if this were a database?

- A team upstream adds a new column to their output. Your pipeline, which reads their data, doesn't know about the change. What happens with plain Parquet? What *should* happen in a well-managed system?

- Why can't you just use a traditional database for analytical workloads and avoid all of these problems? What specific constraints make that impractical?