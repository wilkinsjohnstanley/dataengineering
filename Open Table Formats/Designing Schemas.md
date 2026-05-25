# Designing Schemas for Analytical Workloads

A well-designed schema is the difference between queries that finish in seconds and queries that grind for minutes. We're not designing for OLTP here — analytical workloads have different access patterns, and the schema should reflect that.

## Analytical vs. Transactional Schema Design

In transactional systems, we normalize heavily to avoid write anomalies. In analytical systems, we optimize for *reads*. That means:

- **Wider tables** with more columns — joins are expensive at scale
- **Denormalized or semi-normalized** structures (star schema, flat tables)
- Column ordering and data types chosen for compression and scan speed

## Choosing Data Types

Every byte matters when you're scanning billions of rows. Picking the right data type reduces storage, speeds up queries, and prevents subtle bugs downstream.

| Use Case | Avoid | Prefer | Why |
|---|---|---|---|
| Whole numbers | `LONG` / `BIGINT` everywhere | `INT` when values fit | Half the storage (4 bytes vs. 8) |
| True/false flags | `STRING` ("yes"/"no") | `BOOLEAN` | 1 bit vs. variable-length string |
| Dates without time | `TIMESTAMP` | `DATE` | 4 bytes vs. 8, no timezone headaches |
| Fixed-precision money | `DOUBLE` / `FLOAT` | `DECIMAL(precision, scale)` | Avoids floating-point rounding errors |
| Low-cardinality text | `STRING` | `STRING` (but partition on it) | Spark doesn't have a native enum, but partitioning gives similar benefits |
| High-precision timestamps | `STRING` with ISO format | `TIMESTAMP` | Enables time-based filtering and functions natively |

### Data Type Examples in PySpark

```python
from pyspark.sql.types import StructType, StructField, StringType, IntegerType, DecimalType, DateType, BooleanType

order_schema = StructType([
    StructField("order_id", IntegerType(), nullable=False),
    StructField("customer_id", IntegerType(), nullable=False),
    StructField("order_date", DateType(), nullable=False),
    StructField("total_amount", DecimalType(12, 2), nullable=False),
    StructField("is_returned", BooleanType(), nullable=True),
    StructField("region", StringType(), nullable=False),
])

df = spark.read.schema(order_schema).parquet("/data/raw/orders/")
```

Providing an explicit schema at read time avoids schema inference (which requires an extra pass over the data) and catches structural problems immediately.

## Column Naming Conventions

Pick one convention and enforce it everywhere. Inconsistent naming creates confusion and bugs in downstream joins.

**Recommended conventions:**

- **snake_case** for all column names (`order_date`, not `OrderDate` or `order-date`)
- Prefix columns with the entity when building wide denormalized tables (`customer_name`, `order_total`) to avoid ambiguity after joins
- Use `_id` suffix for keys (`customer_id`, `product_id`)
- Use `_at` suffix for timestamps (`created_at`, `updated_at`)
- Use `_date` suffix for date-only columns (`order_date`, `ship_date`)
- Use `is_` or `has_` prefix for booleans (`is_active`, `has_discount`)

```sql
-- Clear, self-documenting column names
SELECT
    o.order_id,
    o.order_date,
    o.is_returned,
    c.customer_name,
    c.customer_region
FROM orders o
JOIN customers c ON o.customer_id = c.customer_id
```

## Organizing Tables for Query Patterns

### Partitioning

**Partitioning** physically splits data into subdirectories based on column values. When a query filters on the partition column, Spark skips irrelevant directories entirely — this is called **partition pruning**.

```python
# Write partitioned by year and month
(df
    .write
    .format("delta")
    .partitionBy("order_year", "order_month")
    .mode("overwrite")
    .save("/data/warehouse/orders/")
)
```

Good partition columns have:

- **Low-to-moderate cardinality** (tens to low thousands of distinct values)
- **Frequent use in WHERE clauses**
- **Even distribution** of data across values

Bad partition columns: high-cardinality fields like `customer_id` (millions of tiny files) or skewed fields where one value holds 90% of the data.

### Z-Ordering (Delta Lake)

When queries filter on columns that aren't the partition key, **Z-ordering** co-locates related data within files so that data skipping can eliminate entire files.

```sql
OPTIMIZE orders
ZORDER BY (customer_id, product_id);
```

Z-ordering is most useful for columns that appear in `WHERE` and `JOIN` conditions but aren't suitable as partition keys (because their cardinality is too high).

### Bucketing

**Bucketing** hashes rows into a fixed number of files based on a column value. This is particularly useful for optimizing joins — if two tables are bucketed on the same column into the same number of buckets, Spark can perform a **bucket join** without a full shuffle.

```python
(df
    .write
    .format("parquet")
    .bucketBy(64, "customer_id")
    .sortBy("order_date")
    .saveAsTable("orders_bucketed")
)
```

## Nullable Columns

Be deliberate about nullability. Mark columns as `nullable=False` when the business logic guarantees a value will always be present. This:

- Documents intent for anyone reading the schema
- Enables schema enforcement layers (Delta, Iceberg) to reject bad writes
- Helps query optimizers make better decisions

```python
StructField("order_id", IntegerType(), nullable=False)   # Every order has an ID
StructField("discount_code", StringType(), nullable=True) # Not every order has a discount
```

## Putting It Together: A Practical Example

```sql
CREATE TABLE IF NOT EXISTS analytics.fact_orders (
    order_id        INT          NOT NULL,
    customer_id     INT          NOT NULL,
    product_id      INT          NOT NULL,
    order_date      DATE         NOT NULL,
    quantity        INT          NOT NULL,
    unit_price      DECIMAL(10,2) NOT NULL,
    discount_amount DECIMAL(10,2),
    is_returned     BOOLEAN      DEFAULT false,
    region          STRING       NOT NULL,
    order_year      INT          NOT NULL,
    order_month     INT          NOT NULL
)
USING DELTA
PARTITIONED BY (order_year, order_month)
COMMENT 'Fact table for completed orders, partitioned by year/month';
```

Key decisions reflected here:

- `DECIMAL` for monetary values, not `DOUBLE`
- `DATE` for the order date (no time component needed)
- Explicit `NOT NULL` constraints where values are guaranteed
- Partition columns (`order_year`, `order_month`) derived for clean pruning
- `DELTA` format for ACID support and schema enforcement
