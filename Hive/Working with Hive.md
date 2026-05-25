# Working with HiveQL

## What's Happening Under the Hood

When you type SQL into Beeline, you're not talking to a database. HiveServer2 receives your query, parses it, and generates an execution plan that runs against files in a distributed file system (HDFS in a traditional Hadoop setup, or local storage in our Docker container). The Hive Metastore keeps track of where those files are and what structure they have. Your SQL is the interface — underneath, Hive is reading and writing files.

Hive's query language is called HiveQL. It's close enough to standard SQL that most of what you already know carries over directly. This document focuses on where HiveQL diverges from standard SQL and where Hive introduces concepts that don't exist in a traditional RDBMS.

## Familiar SQL That Works As Expected

The following commands and clauses work the way you'd expect from standard SQL:

- CREATE TABLE, DROP TABLE, ALTER TABLE
- CREATE DATABASE, DROP DATABASE, USE
- SELECT, WHERE, GROUP BY, HAVING
- INSERT INTO ... VALUES
- INSERT INTO ... SELECT
- INSERT OVERWRITE
- TRUNCATE TABLE
- INNER, LEFT, RIGHT, and FULL OUTER joins
- Subqueries in FROM and WHERE clauses
- CTEs (`WITH ... AS`)

The syntax is close enough that you can rely on your existing knowledge. Everything below covers what's different.

## Inspecting Tables and Metadata

Hive has a richer set of inspection commands than most databases because there's more to inspect — storage formats, file locations, partition schemes, and metadata that don't exist in a traditional RDBMS.

```sql
SHOW DATABASES;
SHOW TABLES;
SHOW CREATE TABLE product_sample;
```

`SHOW CREATE TABLE` is the most useful of these. It gives you the full CREATE statement including storage format, SerDe (serializer/deserializer), and HDFS location — details that are Hive-specific.

```sql
DESCRIBE product_sample;
DESCRIBE FORMATTED product_sample;
```

`DESCRIBE` gives you columns and types. `DESCRIBE FORMATTED` gives you everything: storage information, table properties, location, creation time, and more. This is your go-to command for understanding what a table actually is.

## Table Properties

Hive tables can carry arbitrary key-value metadata. This has no direct SQL equivalent.

```sql
CREATE TABLE example (id INT, name STRING)
TBLPROPERTIES ('owner' = 'data-engineering', 'purpose' = 'demo');
```

View them with:

```sql
DESCRIBE FORMATTED example;
```

Or set them after creation:

```sql
ALTER TABLE example SET TBLPROPERTIES ('retention_days' = '90');
```

These are just metadata — they don't change how the data is stored or queried. They're used for documentation, governance, and tooling integration. Some properties are reserved by Hive itself (like `transactional` for ACID tables), but most are user-defined.

## Storage Formats

In a traditional database, you don't choose how data is physically stored. In Hive, you do.

```sql
CREATE TABLE stored_as_text (id INT, name STRING)
STORED AS TEXTFILE;

CREATE TABLE stored_as_orc (id INT, name STRING)
STORED AS ORC;

CREATE TABLE stored_as_parquet (id INT, name STRING)
STORED AS PARQUET;
```

TEXTFILE is the default — plain delimited text. ORC and Parquet are columnar binary formats that offer compression and faster analytical queries. In production, you almost always want ORC or Parquet. We won't go deep on file formats today, but know that this choice exists at table creation time and it affects performance significantly.

## Loading Data

### LOAD DATA

This is how you bulk-load files into a Hive table. There's no SQL equivalent because there are no files in a traditional database — just rows.

```sql
LOAD DATA LOCAL INPATH '/path/to/file.csv' INTO TABLE my_table;
```

What this actually does is move (or copy, with LOCAL) the file into the table's storage directory. Hive doesn't parse or validate the data on load — remember, schema on read. If the file doesn't match the table's schema, you won't find out until you query it.

`INTO TABLE` appends. `OVERWRITE INTO TABLE` replaces.

### INSERT Behavior

`INSERT INTO ... VALUES` works, but every insert kicks off an execution plan. Inserting rows one at a time is extremely slow compared to an RDBMS. This is fine for demos and small test data. In practice, data gets into Hive tables via LOAD DATA, INSERT INTO ... SELECT from other tables, or external tools writing files directly to the table's storage location.

## Query Behavior

SELECT, WHERE, GROUP BY, HAVING, and LIMIT all work the way you'd expect. A few things to be aware of:

### ORDER BY vs SORT BY

`ORDER BY` produces a total ordering of the result set — all data goes through a single reducer (recall the reduce phase from the MapReduce discussion — same concept, though modern Hive typically runs on Tez or Spark rather than MapReduce itself). On large datasets this is slow because it can't be parallelized. It's fine for small results or when you're using LIMIT.

`SORT BY` orders data *within each reducer*. The overall result is not globally sorted, but it's much faster on large datasets. If you need a global order on a big result, use `ORDER BY` with `LIMIT`. If you just need sorted output within partitions or for downstream processing, `SORT BY` is usually what you want.

### DISTRIBUTE BY and CLUSTER BY

`DISTRIBUTE BY` controls which reducer a row goes to (by hash of the specified column), without sorting. `CLUSTER BY` is shorthand for `DISTRIBUTE BY` + `SORT BY` on the same column.

These don't have standard SQL equivalents. You won't need them in demos, but you'll see them in production ETL queries that need to control how data is distributed across reducers.

### Subqueries

Hive supports subqueries in FROM clauses and WHERE clauses (IN, EXISTS, scalar subqueries). CTEs (`WITH ... AS`) also work. Correlated subqueries have limited support — if something doesn't work, rewrite it as a join.

### LIMIT

Works like standard SQL. One thing to note: in Hive, `LIMIT` doesn't make the full query faster the way it might in an RDBMS. Hive still processes the full dataset and then truncates the result. It saves transfer time, not compute time.

## Joins

INNER, LEFT, RIGHT, and FULL OUTER joins all work with standard SQL syntax. The join types themselves aren't new — what's different is how Hive executes them and a few syntax restrictions.

### How Hive Executes Joins

In a traditional database, the query optimizer picks a join strategy (nested loop, hash join, merge join) and you generally don't think about it. In Hive, the strategy matters more because data is distributed across nodes, and joins require getting matching keys onto the same machine.

**Shuffle join (reduce-side join)** — the default. Both tables are redistributed across the network by join key so that all rows with the same key end up on the same reducer. This works on any size data but is expensive because of the network shuffle.

**Map join (broadcast join)** — when one table is small enough to fit in memory, Hive loads it into every mapper and performs the join locally. No shuffle needed. This is significantly faster. Hive can do this automatically when it detects a small table, or you can hint it:

```sql
SELECT /*+ MAPJOIN(small_table) */ *
FROM large_table
JOIN small_table ON large_table.id = small_table.id;
```

The auto-detection threshold is controlled by `hive.auto.convert.join` (on by default in modern Hive) and `hive.mapjoin.smalltable.filesize` (default 25MB). In practice, you'll mostly let Hive decide, but knowing the mechanism helps when troubleshooting slow joins.

### Syntax Restrictions

**Equi-joins only (mostly).** Hive is optimized for equi-joins (`ON a.id = b.id`). Non-equi joins (`ON a.date > b.date`) have limited support and may force a Cartesian product internally. If you need range-based logic, it's often better to do an equi-join first and filter afterward.

**No implicit comma joins by default.** This will error:

```sql
SELECT * FROM table_a, table_b WHERE table_a.id = table_b.id;
```

Use explicit JOIN syntax instead. Hive blocks comma joins and Cartesian products unless you set `hive.strict.checks.cartesian.product=false`, which you generally shouldn't.

**Multiple join keys** work fine:

```sql
SELECT *
FROM orders o
JOIN returns r ON o.order_id = r.order_id AND o.line_num = r.line_num;
```

### Join Order

In older Hive versions, the last table in the join was streamed while the others were buffered — so you'd put the largest table last. Modern Hive with Tez largely handles this automatically, but you may still see this advice in older documentation or codebases.

## Views

Views in Hive work the same way as in standard SQL — a view is a saved SELECT statement, not a copy of data. Every time you query a view, Hive runs the underlying query.

```sql
CREATE VIEW high_value_orders AS
SELECT order_id, customer_id, total_amount
FROM orders
WHERE total_amount > 500;
```

Query it like a table:

```sql
SELECT * FROM high_value_orders;
```

Drop it:

```sql
DROP VIEW high_value_orders;
```

Views are read-only — you can't INSERT into them. They're useful for simplifying complex queries, providing a consistent interface over tables whose structure might change, or restricting which columns are visible to certain users.

Hive 3.0+ also supports materialized views, which do store data and can be automatically rewritten into queries by the optimizer. That's a more advanced topic and not something we'll cover here.

## Topics Covered Separately

A few important CREATE TABLE clauses have their own dedicated sections:

- `EXTERNAL` — see Managed vs External Tables
- `PARTITIONED BY` — see Partitions and Buckets
- `CLUSTERED BY ... INTO n BUCKETS` — see Partitions and Buckets