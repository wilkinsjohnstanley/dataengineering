# Hive Data Types

## Numeric Types

| Type | Size | Range / Notes |
|------|------|---------------|
| TINYINT | 1 byte | -128 to 127 |
| SMALLINT | 2 bytes | -32,768 to 32,767 |
| INT | 4 bytes | -2.1B to 2.1B |
| BIGINT | 8 bytes | -9.2 quintillion to 9.2 quintillion |
| FLOAT | 4 bytes | Single precision floating point |
| DOUBLE | 8 bytes | Double precision floating point |
| DECIMAL(p, s) | Variable | Exact numeric. p = total digits, s = decimal places. Use for money. |

In practice, INT, BIGINT, DOUBLE, and DECIMAL cover most use cases.

### A Note on DECIMAL vs DOUBLE

DOUBLE is a floating point type, which means it trades precision for range. This is fine for measurements, percentages, and most analytical work, but it produces rounding errors with exact values. `0.1 + 0.2` in floating point is not exactly `0.3`. For most purposes this doesn't matter — but for financial data, it does. Dollar amounts, prices, tax calculations, and anything where rounding errors compound across millions of rows should use DECIMAL.

DECIMAL(10, 2) means 10 total digits with 2 after the decimal point — sufficient for values up to 99,999,999.99. In the retail store example from our dimensional modeling section, columns like `unit_price` and `total_amount` would be DECIMAL, not DOUBLE.

## String Types

| Type | Notes |
|------|-------|
| STRING | Variable length, no max. The default choice for text in Hive. |
| VARCHAR(n) | Variable length, max n characters (1–65535). |
| CHAR(n) | Fixed length, padded with spaces. Rarely used. |

STRING is the most common. Unlike traditional databases, there's little reason to use VARCHAR or CHAR in Hive — there's no storage optimization from constraining length.

## Date and Time Types

| Type | Format | Example |
|------|--------|---------|
| DATE | YYYY-MM-DD | 2025-03-15 |
| TIMESTAMP | YYYY-MM-DD HH:MM:SS.fffffffff | 2025-03-15 14:30:00.000 |

TIMESTAMP has nanosecond precision. There is no separate TIME type.

## Other Primitive Types

| Type | Notes |
|------|-------|
| BOOLEAN | TRUE or FALSE |
| BINARY | Raw bytes. Uncommon in practice. |

## Complex Types

| Type | Description | Literal Syntax |
|------|-------------|----------------|
| ARRAY\<T\> | Ordered list of elements, all the same type | `ARRAY(1, 2, 3)` |
| MAP\<K, V\> | Key-value pairs. Keys must be primitives. | `MAP('a', 1, 'b', 2)` |
| STRUCT\<name:T, ...\> | Named fields, each with its own type | `NAMED_STRUCT('name', 'Alice', 'age', 30)` |

Access patterns:
- ARRAY: `my_array[0]` (zero-indexed)
- MAP: `my_map['key']`
- STRUCT: `my_struct.field_name`

### When You'll See Complex Types

In a traditional relational database, you'd normalize nested data into separate tables. In Hive and other big data systems, that's not always practical or desirable — joins are expensive at scale, and data often arrives in nested formats.

**ARRAY** shows up when a single record has a repeating element. A product with multiple tags, a customer with multiple phone numbers, a log entry with a list of event codes. Rather than a separate junction table, the list lives inside the row.

**MAP** is common with semi-structured or schema-flexible data. Application event logs often carry a bag of key-value properties that vary from event to event. Rather than defining a column for every possible property, you store them in a MAP.

**STRUCT** is essentially an embedded object — a group of named fields inside a single column. An address with street, city, state, and zip as one column rather than four. You'll see this frequently when working with JSON data or Parquet/ORC files generated from nested sources.

These types become important in Spark as well. Spark DataFrames support the same ARRAY, MAP, and STRUCT concepts, with similar syntax for accessing nested fields. Getting comfortable with them here carries over directly.

## Implicit Casting

Hive will automatically widen numeric types when needed: TINYINT → SMALLINT → INT → BIGINT → FLOAT → DOUBLE. It will also cast STRING to DOUBLE or DECIMAL in numeric contexts, which can silently produce NULLs if the string isn't actually a number.

When in doubt, cast explicitly: `CAST(column AS INT)`.