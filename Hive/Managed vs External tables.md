# Managed vs External Tables

## The Core Distinction

When you create a table in Hive, you're making a decision about who owns the underlying data. This is a concept that doesn't exist in a traditional RDBMS — in a regular database, the database always owns the data. In Hive, because tables are just metadata layered on top of files, you have a choice.

**Managed tables** (also called internal tables) — Hive owns both the metadata and the data files. When you drop a managed table, Hive deletes the files. This is the default behavior when you run `CREATE TABLE`.

**External tables** — Hive owns only the metadata. The data files exist independently, and Hive just points at them. When you drop an external table, Hive removes the table definition from the metastore but leaves the files untouched.

## Creating Each Type

Managed (this is the default — no keyword needed):

```sql
CREATE TABLE managed_demo (id INT, name STRING);
```

External:

```sql
CREATE EXTERNAL TABLE external_demo (id INT, name STRING)
LOCATION '/user/hive/external/external_demo';
```

The `EXTERNAL` keyword and `LOCATION` clause are the differences. The LOCATION tells Hive where the data lives. For managed tables, Hive decides the location automatically (inside the warehouse directory).

## When to Use Which

**Use managed tables when** Hive is the sole owner of the data. The data was created by Hive, lives inside Hive's warehouse directory, and nothing outside of Hive needs to touch it. Temporary tables, intermediate ETL results, and tables that are fully managed by your Hive pipelines are good candidates.

**Use external tables when** the data has a life outside of Hive. Common scenarios:

- Data lands in a directory via some external process (a Kafka consumer writing Parquet files, an upstream system dropping CSVs, etc.) and you want Hive to query it without taking ownership.
- Multiple tools need to read the same data — Hive, Spark, Presto. The data stays in a shared location and each tool defines its own metadata on top of it.
- You want to protect against accidental data loss. Dropping an external table is safe — you lose the table definition, not the data.

In production, external tables are far more common than managed tables. The safety aspect alone makes them the default choice for most teams.

## What Happens on DROP

This is where the distinction becomes concrete.

Drop a managed table → metadata is removed from the metastore **and** the data files are deleted from storage.

Drop an external table → metadata is removed from the metastore. The data files remain exactly where they were.

This is the single most important thing to understand about managed vs external tables. Everything else follows from it.

## Checking What You Have

You can tell whether a table is managed or external with:

```sql
DESCRIBE FORMATTED my_table;
```

Look for the `Table Type` field in the output. It will say either `MANAGED_TABLE` or `EXTERNAL_TABLE`.

## Converting Between Types

You can change a table from managed to external (or vice versa) without recreating it:

```sql
ALTER TABLE my_table SET TBLPROPERTIES ('EXTERNAL' = 'TRUE');
ALTER TABLE my_table SET TBLPROPERTIES ('EXTERNAL' = 'FALSE');
```

This changes the ownership behavior going forward. It doesn't move any data.