# Schema Evolution and Enforcement

Schemas change. Business requirements shift, new data sources appear, columns get deprecated. The question isn't whether your schema will change — it's whether your table format handles it gracefully or breaks your pipelines.

**Schema enforcement** rejects writes that don't conform to the table's current schema. **Schema evolution** allows the schema to change over time as new writes introduce structural changes. These are complementary mechanisms, and modern table formats (Delta Lake, Apache Iceberg) support both.

## Schema Enforcement

Schema enforcement (also called **schema validation** or **schema on write**) checks incoming data against the table's defined schema at write time. If there's a mismatch, the write fails — before any data lands.

### What Gets Checked

| Check | Behavior |
|---|---|
| Extra columns in the write | Rejected (unless evolution is enabled) |
| Missing columns | Filled with `null` (if column is nullable) or rejected |
| Data type mismatch | Rejected — no implicit casting |
| Column name case | Depends on configuration (case-sensitive vs. insensitive) |
| NOT NULL violation | Rejected |

### Delta Lake Enforcement in Action

```python
# Table has schema: (order_id INT, customer_id INT, order_date DATE, amount DECIMAL(10,2))

# This write has an extra column "region" and wrong type for "amount"
bad_df = spark.createDataFrame(
    [(1, 100, "2025-06-01", "fifty dollars", "US")],
    ["order_id", "customer_id", "order_date", "amount", "region"]
)

# This will FAIL — schema mismatch
bad_df.write.format("delta").mode("append").save("/data/warehouse/orders/")
# AnalysisException: A schema mismatch detected when writing to the Delta table.
```

Enforcement is **on by default** in Delta Lake for append operations. We don't need to configure anything — it just works. This is a safety net that prevents silent data corruption.

### Iceberg Enforcement

Iceberg enforces schemas similarly, with type checking at write time. Iceberg also supports **type promotion** rules — certain safe widenings (e.g., `INT` to `LONG`, `FLOAT` to `DOUBLE`) are allowed, while unsafe changes are rejected.

## Schema Evolution

Schema evolution allows the table schema to change over time without rewriting existing data. The table format tracks the schema in metadata, and older data files are read using the schema that was active when they were written — with appropriate defaults for columns that didn't exist yet.

### Common Evolution Operations

| Operation | Description | Delta | Iceberg |
|---|---|---|---|
| Add column | New column with null/default for existing rows | Yes | Yes |
| Drop column | Remove a column from the schema | Yes (with column mapping) | Yes |
| Rename column | Change a column's name | Yes (with column mapping) | Yes |
| Reorder columns | Change the position of columns | Yes | Yes |
| Widen type | e.g., `INT` to `LONG` | Yes | Yes |
| Narrow type | e.g., `LONG` to `INT` | No | No |

### Delta Lake Schema Evolution

Delta Lake requires explicitly opting in to schema evolution with the `mergeSchema` option.

**Adding columns via append:**

```python
# Original table schema: (order_id INT, amount DECIMAL(10,2))
# New data includes an additional "region" column

new_df = spark.createDataFrame(
    [(101, 49.99, "EMEA"), (102, 120.00, "NA")],
    ["order_id", "amount", "region"]
)

# Without mergeSchema, this fails (enforcement catches the extra column)
# With mergeSchema, the table schema expands to include "region"
(new_df.write
    .format("delta")
    .mode("append")
    .option("mergeSchema", "true")
    .save("/data/warehouse/orders/")
)
```

After this write, the table schema includes `region`. Existing rows that were written before this column existed return `null` for `region` — no data rewrite needed.

**Adding columns via SQL:**

```sql
ALTER TABLE orders ADD COLUMNS (
    region STRING COMMENT 'Geographic sales region',
    is_priority BOOLEAN DEFAULT false COMMENT 'Priority order flag'
);
```

**Dropping and renaming columns (requires column mapping):**

```sql
-- Enable column mapping mode first
ALTER TABLE orders SET TBLPROPERTIES (
    'delta.columnMapping.mode' = 'name',
    'delta.minReaderVersion' = '2',
    'delta.minWriterVersion' = '5'
);

-- Now we can rename
ALTER TABLE orders RENAME COLUMN region TO sales_region;

-- And drop
ALTER TABLE orders DROP COLUMN is_priority;
```

**Column mapping** is the key enabler here. Without it, Delta Lake maps columns by ordinal position (the order they appear in the Parquet files). With name-based mapping, columns are matched by name, making renames and drops safe without rewriting data files.

### Iceberg Schema Evolution

Iceberg takes a different approach — it assigns each column a unique **field ID** that is tracked in metadata and embedded in data files. This means Iceberg supports renames and drops natively, without needing a special mapping mode.

```sql
-- Iceberg: add a column
ALTER TABLE orders ADD COLUMNS (region STRING);

-- Iceberg: drop a column
ALTER TABLE orders DROP COLUMN region;

-- Iceberg: rename a column
ALTER TABLE orders RENAME COLUMN amount TO order_amount;

-- Iceberg: widen a type
ALTER TABLE orders ALTER COLUMN order_id TYPE BIGINT;
```

Because Iceberg uses field IDs rather than column names or positions, these operations are safe even for partitioned tables. The metadata knows that field ID 7 is now called `order_amount` instead of `amount` — old Parquet files still have the data under the original name, but the engine maps it correctly.

### Schema Evolution with MERGE

Schema evolution also works with `MERGE` (upsert) operations. If the source has columns that the target doesn't, we can evolve the schema as part of the merge.

```python
# Delta Lake: MERGE with automatic schema evolution
spark.conf.set("spark.databricks.delta.schema.autoMerge.enabled", "true")
```

```sql
MERGE INTO orders AS t
USING incoming_orders AS s
ON t.order_id = s.order_id
WHEN MATCHED THEN
    UPDATE SET *
WHEN NOT MATCHED THEN
    INSERT *;
-- If incoming_orders has new columns, the orders table schema evolves automatically
```

## Enforcement vs. Evolution: When to Use Each

These aren't mutually exclusive — they work together:

- **Enforcement is the default.** It prevents accidental schema changes from corrupting your tables. Leave it on.
- **Evolution is opt-in.** Enable it when you intentionally want to change the schema as part of a write.

A healthy pipeline pattern looks like this:

1. **Bronze / raw tables:** Schema enforcement on, evolution enabled for controlled ingestion where source schemas may change.
2. **Silver / cleaned tables:** Strict enforcement. Schema changes happen through explicit `ALTER TABLE` statements, not through writes.
3. **Gold / aggregated tables:** Strict enforcement. Schema is tightly controlled because downstream dashboards and reports depend on it.

```python
# Bronze: allow schema evolution during ingestion
(raw_df.write
    .format("delta")
    .mode("append")
    .option("mergeSchema", "true")
    .save("/data/bronze/events/")
)

# Silver: strict enforcement, fail fast on schema mismatch
(clean_df.write
    .format("delta")
    .mode("overwrite")
    .save("/data/silver/events/")
)
```

## Handling Breaking Changes

Some schema changes can't be handled by evolution alone:

- **Changing a column's data type to an incompatible type** (e.g., `STRING` to `INT`) — requires rewriting data
- **Splitting one column into multiple** — requires a transformation, not just a metadata change
- **Changing the meaning of a column** — technically possible but dangerous; better to add a new column and deprecate the old one

For these cases, the standard approach is to create a new version of the table, backfill it with transformed data, and migrate consumers over.

```python
# Create a new table with the corrected schema
spark.sql("""
    CREATE TABLE orders_v2
    USING DELTA
    AS SELECT
        order_id,
        customer_id,
        CAST(order_date AS DATE) AS order_date,  -- was STRING, now DATE
        amount,
        region
    FROM orders_v1
""")
```

This is a data migration, not schema evolution — and it should be treated with the same rigor as a database migration in application development.
