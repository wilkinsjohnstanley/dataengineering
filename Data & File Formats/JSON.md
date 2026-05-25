# JSON

**JSON (JavaScript Object Notation)** is a text-based, semi-structured data format. It's the lingua franca of web APIs and configuration files, and it shows up constantly in data engineering — as source data, log output, API responses, and interchange between systems.

## Structure

JSON represents data as key-value pairs and ordered lists using a small set of types:

```json
{
  "customer_id": 12345,
  "name": "Acme Corp",
  "active": true,
  "tags": ["enterprise", "priority"],
  "address": {
    "city": "Chicago",
    "state": "IL"
  }
}
```

**Supported types:** strings, numbers, booleans, null, arrays, and nested objects. That's it — no dates, no decimals with defined precision, no binary data. Dates are typically represented as strings (`"2024-01-15"` or `"2024-01-15T10:30:00Z"`), and the consumer is responsible for parsing them.

## Strengths

- **Human-readable.** You can open a JSON file in any text editor and understand what's in it immediately.
- **Schema-flexible.** Records in the same file don't need identical structures. One record can have fields that another doesn't. This makes JSON a natural fit for data that evolves over time or comes from sources you don't control.
- **Universal support.** Every programming language, every database, and every cloud service can read and write JSON. It's the default format for REST APIs.
- **Nested data.** JSON natively supports hierarchical structures — objects within objects, arrays of objects. This is a significant advantage over flat formats like CSV.

## Weaknesses at Scale

JSON is a poor choice for large-scale analytical workloads, and understanding why is important:

- **Verbose.** Every record repeats every key name. In a file with a million rows and 20 columns, you're storing the same 20 key names a million times. This bloats file sizes significantly compared to columnar formats.
- **Row-oriented.** To read a single column from a JSON file, you have to parse every row and extract that field. There's no way to jump directly to a column. Columnar formats like Parquet can read only the columns you need.
- **No column pruning or predicate pushdown.** Query engines can't skip irrelevant data in JSON files. Every byte has to be read and parsed, even if the query only needs two columns out of fifty.
- **Weak compression.** Because data is interleaved (all fields for row 1, then all fields for row 2), similar values aren't stored near each other. Columnar formats store all values for a column together, which compresses dramatically better.
- **Parse overhead.** JSON is text. Numbers, booleans, and dates all need to be parsed from strings at read time. Binary formats store data in its native representation, eliminating this cost.

## When JSON Is Appropriate

- **API responses and data exchange** — JSON is the standard. Use it here.
- **Configuration files** — Readable, editable, well-supported.
- **Small datasets** — If the data fits comfortably in memory and performance isn't a concern, JSON works fine.
- **Landing zone / raw ingestion** — It's common to land JSON data from APIs into a data lake as-is, then convert it to Parquet for downstream processing.
- **Log data** — Many systems emit structured logs as JSON lines (one JSON object per line).

## When JSON Is Not Appropriate

- **Analytical queries over large datasets** — Convert to Parquet. The performance difference is dramatic.
- **Columnar access patterns** — If queries typically select a few columns from wide tables, JSON forces a full parse of every row.
- **Storage-sensitive workloads** — JSON files can be 5–10x larger than the equivalent data in Parquet with compression.

## JSON in Spark

Spark reads JSON files natively:

```python
df = spark.read.json("data/events.json")
df.printSchema()
df.show(5)
```

Spark infers the schema automatically, but with large or messy JSON files, schema inference can be slow and inconsistent. Providing an explicit schema is more reliable:

```python
from pyspark.sql.types import StructType, StructField, StringType, IntegerType

schema = StructType([
    StructField("customer_id", IntegerType()),
    StructField("name", StringType()),
    StructField("active", StringType())
])

df = spark.read.schema(schema).json("data/events.json")
```

## JSON Lines (JSONL)

A common variant is **JSON Lines** — one JSON object per line, no wrapping array. This is the preferred format for large JSON datasets because each line can be parsed independently, enabling parallel processing:

```
{"customer_id": 1, "name": "Acme Corp"}
{"customer_id": 2, "name": "Globex Inc"}
{"customer_id": 3, "name": "Initech"}
```

Spark's `spark.read.json()` expects JSON Lines format by default. If your file is a single JSON array, you'll need the `multiLine` option:

```python
df = spark.read.option("multiLine", "true").json("data/single_array.json")
```

## The Typical Pattern

In most data pipelines, JSON is a **source format**, not a **storage format**. The standard workflow is:

1. Ingest raw JSON from APIs, logs, or external systems
2. Parse and validate the data
3. Write it out as Parquet (or into a Delta/Iceberg table) for efficient downstream querying

This gives you the flexibility of JSON at the ingestion boundary and the performance of columnar storage for everything after.
