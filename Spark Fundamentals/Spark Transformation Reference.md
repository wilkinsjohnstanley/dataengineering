# Spark DataFrames: Data Manipulation & Transformation

## 1. Recap & Framing

Yesterday we covered the entry points: creating a `SparkSession`, building DataFrames from in-memory data and from files, and reading/writing in formats like CSV, JSON, and Parquet. Today we focus on what to *do* with a DataFrame once we have one — filtering, reshaping, combining, aggregating, and transforming column values.

Three ideas underpin everything that follows:

- **Every operation returns a new DataFrame.** DataFrames are immutable. We don't modify `df`; we produce `df2 = df.filter(...)`. Reassigning to the same name (`df = df.filter(...)`) is fine, but conceptually we're replacing a reference, not mutating a value.
- **Transformations are lazy.** Calling `select`, `filter`, `withColumn`, `join`, etc. just adds to a query plan. No work happens yet.
- **Actions trigger execution.** Things like `show()`, `count()`, `collect()`, `write...save()` force Spark to actually run the plan. Until then, Spark is just bookkeeping.

This matters in practice: if our last transformation is broken, we won't see the error until an action runs. And Spark optimizes the *whole chain* before executing it, so long, readable chains are not a performance concern — they're an optimization opportunity.

---

## 2. Column References & Expressions

Almost every transformation operates on columns, so the first thing to nail down is how we refer to them. There are four common ways:

```python
from pyspark.sql.functions import col

df.select("price")          # 1. String name
df.select(df.price)         # 2. DataFrame attribute
df.select(df["price"])      # 3. Bracket access — handles spaces/special chars
df.select(col("price"))     # 4. col() — not bound to any DataFrame
```

All four work in `select`. They diverge in chains. Once we transform a DataFrame, references bound to the *original* schema may stop working:

```python
df2 = df.select("line").filter(df.line.contains("error"))   # ok — df.line is still valid
df3 = df.select(col("line").alias("msg"))
df3.filter(df.line.contains("error"))                       # FAILS — df.line isn't in df3
df3.filter(col("msg").contains("error"))                    # works — col() resolves at execution
```

`col()` is the safest default in chains because it's resolved against whatever DataFrame the chain currently produces, not a snapshot of an earlier one.

**Building expressions.** Columns support Python operators that produce new column expressions:

```python
col("price") * 1.1
col("age") > 18
col("name").startswith("A")
```

**Combining conditions.** Use `&`, `|`, `~` — *not* Python's `and`, `or`, `not`. And **parenthesize each comparison**, because `&` binds tighter than `>`:

```python
(col("a") > 5) & (col("b") < 10)        # correct
col("a") > 5 & col("b") < 10            # wrong — parsed as col("a") > (5 & col("b")) < 10
```

**Imports.** The functions namespace is where most expression helpers live:

```python
from pyspark.sql.functions import col, lit, when, upper, sum, avg
```

**`lit()`** wraps a literal Python value as a column expression so it can mix with column operations:

```python
df.withColumn("source", lit("manual"))
df.withColumn("adjusted", col("price") + lit(5))
```

---

## 3. Selecting & Projecting Columns

`select()` is the workhorse for picking which columns we want. It accepts strings, column objects, and expressions, and we can mix them freely:

```python
df.select("a", "b", "c")
df.select(col("a"), col("b") * 2, lit("manual").alias("source"))
```

**Renaming.** Two ways:

- `alias()` on an expression (one column at a time, in a `select` or `withColumn`).
- `withColumnRenamed("old", "new")` on the DataFrame (no expression involved).

```python
df.select(col("price").alias("amount"))
df.withColumnRenamed("price", "amount")
```

**Dropping.** `drop()` takes one or more column names:

```python
df.drop("internal_id")
df.drop("a", "b", "c")
```

There's no SQL-style `select * except (...)`. To select "all except a few," use `drop()`.

**Why projection matters.** Spark's optimizer pushes column pruning down to the scan when possible. Reading Parquet, Spark will skip unread columns at the file level — selecting fewer columns can mean reading dramatically less data. Projecting early in a pipeline is one of the cheapest performance wins available.

---

## 4. Adding & Modifying Columns

`withColumn(name, expression)` adds a new column or replaces an existing one with the same name:

```python
df.withColumn("price_with_tax", col("price") * 1.08)     # add new
df.withColumn("age", col("age").cast("int"))             # replace existing
df.withColumn("name", upper(col("name")))                # transform in place
```

Chained `withColumn` calls are idiomatic for two or three changes:

```python
(df
   .withColumn("price_with_tax", col("price") * 1.08)
   .withColumn("name", upper(col("name")))
   .withColumn("age", col("age").cast("int")))
```

Beyond three or four, a single `select()` listing all expressions is usually clearer and lets us see the full output schema in one place. Newer Spark versions also offer `withColumns({...})` for bulk additions in a single call:

```python
df.withColumns({
    "price_with_tax": col("price") * 1.08,
    "name": upper(col("name")),
})
```

---

## 5. Filtering Rows

`filter()` and `where()` are the same method — pick one and stay consistent. There are three equivalent ways to express a predicate:

```python
df.filter(col("age") > 18)        # column expression (preferred)
df.filter("age > 18")             # SQL string predicate
df.filter(df.age > 18)            # DataFrame attribute (works only on this df)
```

**Compound predicates** use the same `&` / `|` / `~` operators with mandatory parentheses:

```python
df.filter((col("age") >= 18) & (col("country") == "US"))
df.filter(~col("status").isin("cancelled", "refunded"))
```

**Null handling is the most common gotcha.** Comparisons with `null` return `null`, not `False`. So `col("x") != "foo"` silently drops rows where `x` is null. If we want to keep nulls, we have to say so:

```python
df.filter((col("status") != "cancelled") | col("status").isNull())
```

**Useful predicate helpers:**

```python
col("country").isin("US", "CA", "MX")
col("name").like("A%")                  # SQL LIKE
col("name").rlike("^A.*z$")             # regex
col("score").between(0, 100)            # inclusive on both ends
col("x").isNull(); col("x").isNotNull()
```

---

## 6. Handling Missing Data

Nulls are where most DataFrame bugs come from, so they get their own toolkit under `df.na`.

**Detecting:**

```python
df.filter(col("email").isNull())
df.filter(col("email").isNotNull())
```

**Dropping rows with nulls:**

```python
df.na.drop()                            # any null in any column → drop the row
df.na.drop(subset=["email"])            # only consider these columns
df.na.drop(how="all")                   # drop only if ALL columns are null
df.na.drop(how="any")                   # default: drop if ANY column is null
df.na.drop(thresh=3)                    # drop rows with fewer than 3 non-null values
```

**Filling nulls:**

```python
df.na.fill(0)                                       # fill all numeric nulls with 0
df.na.fill("unknown")                               # fill all string nulls
df.na.fill({"age": 0, "name": "unknown"})           # per-column defaults
```

`fill()` is type-aware: passing `0` only touches numeric columns; passing a string only touches string columns.

**Replacing specific values:**

```python
df.na.replace("N/A", None)
df.na.replace(["unknown", "n/a", ""], None, subset=["country"])
```

**`coalesce`** returns the first non-null value across a list of columns — perfect for fallback chains:

```python
from pyspark.sql.functions import coalesce
df.withColumn("contact", coalesce(col("email"), col("phone"), lit("none")))
```

`df.fillna(...)` and `df.dropna(...)` exist as aliases; both styles are common.

---

## 7. Working with Column Types

**Inspecting the schema:**

```python
df.printSchema()        # tree view, human-readable
df.dtypes               # list of (name, type_string) tuples
df.schema               # StructType object — programmatic access
```

**Casting:**

```python
df.withColumn("age", col("age").cast("int"))
df.withColumn("ts", col("ts").cast("timestamp"))

from pyspark.sql.types import IntegerType
df.withColumn("age", col("age").cast(IntegerType()))
```

**The silent-null gotcha.** By default, when a cast fails (e.g., casting `"abc"` to int), Spark produces `null` rather than raising. This is why "all my numbers are null" usually traces back to a cast on data that isn't actually numeric — a stray header row, currency symbols, commas in numbers, etc. When debugging, run a quick filter to see what didn't cast:

```python
df.filter(col("price").rlike("[^0-9.]")).show()
```

**Schema-on-read.** When reading CSV/JSON, supplying an explicit schema is almost always preferable to inference: it's faster (no scan to guess types), more correct (no silent type coercions on edge cases), and self-documenting.

```python
from pyspark.sql.types import StructType, StructField, StringType, IntegerType

schema = StructType([
    StructField("id", IntegerType(), nullable=False),
    StructField("name", StringType()),
])
df = spark.read.schema(schema).csv("path.csv", header=True)
```

---

## 8. String Functions

Most string operations live in `pyspark.sql.functions`. The common ones:

```python
from pyspark.sql.functions import (
    upper, lower, initcap, trim, ltrim, rtrim, length,
    substring, concat, concat_ws, split, explode,
    regexp_extract, regexp_replace,
)
```

**Case:** `upper(col)`, `lower(col)`, `initcap(col)` (title case).

**Trimming:** `trim`, `ltrim`, `rtrim` — strip whitespace.

**Length:** `length(col)` — character count.

**Substring:** `substring(col, start, length)` — note that `start` is **1-indexed**, not 0-indexed:

```python
df.withColumn("first_three", substring(col("name"), 1, 3))
```

**Concatenation:**

```python
concat(col("first"), col("last"))                       # no separator
concat_ws(" ", col("first"), col("last"))               # with separator
concat_ws(",", col("tag1"), col("tag2"), col("tag3"))
```

**Split + explode** (revisited from yesterday):

```python
df.withColumn("words", split(col("sentence"), " "))     # array column
df.withColumn("word",  explode(col("words")))           # one row per element
```

**Regex:**

```python
regexp_extract(col("email"), r"^([^@]+)@", 1)           # capture group 1
regexp_replace(col("phone"), r"[^0-9]", "")             # strip non-digits
```

**Predicate helpers** on column objects: `col("x").contains("foo")`, `.startswith("foo")`, `.endswith("foo")`.

---

## 9. Numeric & Math Functions

Standard arithmetic operators work directly on columns: `+`, `-`, `*`, `/`, `%`.

```python
df.withColumn("total", col("price") * col("qty") * (lit(1) + col("tax_rate")))
```

**Common math helpers:**

```python
from pyspark.sql.functions import (
    round, floor, ceil, abs, signum,
    sqrt, pow, log, log10, exp,
    rand, randn,
)

round(col("price"), 2)              # 2 decimal places
floor(col("score"))
ceil(col("score"))
abs(col("delta"))
signum(col("delta"))                # -1, 0, or 1
pow(col("x"), 2)                    # x squared
log(col("x"))                       # natural log
rand()                              # uniform [0, 1)
randn()                             # standard normal
```

`rand()` and `randn()` accept an optional seed for reproducibility.

---

## 10. Date & Time Functions

**Parsing strings to dates/timestamps:**

```python
from pyspark.sql.functions import to_date, to_timestamp

to_date(col("d"), "yyyy-MM-dd")
to_timestamp(col("ts"), "yyyy-MM-dd HH:mm:ss")
```

If the format string is omitted, Spark tries ISO 8601. Mismatches yield null (same silent-failure pattern as casts).

**Current values:**

```python
from pyspark.sql.functions import current_date, current_timestamp
```

**Extraction:**

```python
from pyspark.sql.functions import (
    year, month, dayofmonth, dayofweek, dayofyear,
    weekofyear, hour, minute, second,
)
```

**Arithmetic on dates:**

```python
from pyspark.sql.functions import date_add, date_sub, datediff, months_between

date_add(col("d"), 7)                       # d + 7 days
date_sub(col("d"), 30)                      # d - 30 days
datediff(col("end"), col("start"))          # days between
months_between(col("end"), col("start"))    # fractional months
```

**Formatting back to strings:**

```python
from pyspark.sql.functions import date_format
date_format(col("ts"), "yyyy-MM-dd")
```

**Time zones.** Timestamps in Spark are stored as UTC instants. If our source data is in a local zone, `from_utc_timestamp` and `to_utc_timestamp` shift wall-clock representations between zones. This is a frequent source of subtle bugs — when in doubt, normalize everything to UTC at ingest and convert only for display.

---

## 11. Conditional Logic

`when().otherwise()` is Spark's if/elif/else for column expressions:

```python
from pyspark.sql.functions import when

df.withColumn("bucket",
    when(col("age") < 18, "minor")
    .when(col("age") < 65, "adult")
    .otherwise("senior"))
```

Rules to remember:

- Chain as many `.when()` calls as needed; they're evaluated top-down, first match wins.
- `otherwise()` is the else branch. Without it, non-matching rows get `null`.
- `when()` returns a column expression, so it composes with everything else — pass it to `withColumn`, `select`, `filter`, `agg`, etc.

A common pattern is bucketing a continuous value into named categories (as above), or normalizing inconsistent labels:

```python
df.withColumn("status_clean",
    when(col("status").isin("ok", "OK", "ok!"), "ok")
    .when(col("status").isin("err", "ERROR", "failed"), "error")
    .otherwise("unknown"))
```

Spark SQL's `CASE WHEN` syntax is the same idea with different surface syntax — we'll see it later.

---

## 12. Sorting

```python
df.orderBy("price")                                 # ascending
df.orderBy(col("price").desc())                     # descending
df.orderBy("country", col("revenue").desc())        # multi-key
```

`sort()` is an alias for `orderBy()` — same behavior.

**Null ordering** is configurable:

```python
from pyspark.sql.functions import asc_nulls_first, desc_nulls_last
df.orderBy(desc_nulls_last("revenue"))
```

**Performance note.** `orderBy` is a **wide transformation** — it requires a full shuffle to produce a globally sorted result. For large DataFrames where we only need ordering *within* each partition (e.g., to feed into a window function with the same partition key), `sortWithinPartitions()` avoids the shuffle:

```python
df.sortWithinPartitions("date")
```

---

## 13. Deduplication

```python
df.distinct()                          # remove fully-duplicate rows
df.dropDuplicates()                    # same as distinct() with no args
df.dropDuplicates(["email"])           # keep one row per email
df.dropDuplicates(["email", "date"])   # one row per (email, date) combo
```

**The gotcha:** when deduplicating on a *subset* of columns, *which* row survives is **not deterministic**. Spark keeps an arbitrary one. If we need a specific row (e.g., the most recent one per email), we usually want a window function with `row_number()` instead of `dropDuplicates`:

```python
from pyspark.sql.window import Window
from pyspark.sql.functions import row_number

w = Window.partitionBy("email").orderBy(col("updated_at").desc())
df.withColumn("rn", row_number().over(w)).filter(col("rn") == 1).drop("rn")
```

---

## 14. Aggregations & GroupBy

The "reduce" half of analytical work. The simplest case is a count per group:

```python
df.groupBy("country").count()
```

For anything beyond that, use `.agg()`:

```python
from pyspark.sql.functions import sum, avg, count, countDistinct, min, max, stddev

df.groupBy("country").agg(
    sum("revenue").alias("total"),
    avg("revenue").alias("avg"),
    count("*").alias("n"),
    countDistinct("user_id").alias("unique_users"),
)
```

**Common aggregate functions:** `sum`, `avg` (alias `mean`), `min`, `max`, `count`, `countDistinct`, `stddev`, `variance`, `collect_list`, `collect_set`.

`collect_list` and `collect_set` are useful when we want to roll all the values for a group into an array — `_set` deduplicates, `_list` preserves duplicates and order.

**`count("*")` vs `count("col")`.** `count("*")` counts rows. `count("col")` counts rows where `col` is not null. The difference matters when columns have nulls.

**Global aggregation** (no group key) uses `.agg()` directly on the DataFrame:

```python
df.agg(sum("revenue").alias("total"))
```

**Performance.** `groupBy` triggers a shuffle — rows with the same key need to land on the same executor. This is the same shuffle boundary we discussed earlier; the cost scales with the number of distinct keys and the size of the data per key.

---

## 15. Joins

Probably the highest-leverage operation in this entire set, and the one with the most ways to go wrong.

**Basic syntax:**

```python
df1.join(df2, on="user_id", how="inner")
```

**Join types:**

| Type | Keeps |
|------|-------|
| `inner` | rows with a match in both |
| `left` (or `left_outer`) | all left rows; nulls for unmatched right |
| `right` (or `right_outer`) | all right rows; nulls for unmatched left |
| `outer` (or `full`) | all rows from both; nulls where unmatched |
| `left_semi` | left rows that have a match in right (no right columns added) |
| `left_anti` | left rows that do **not** have a match in right |
| `cross` | Cartesian product |

`left_semi` and `left_anti` are the underused gems. `left_semi` is "filter `df1` to rows that exist in `df2`" without dragging along `df2`'s columns. `left_anti` is the opposite — "rows in `df1` that aren't in `df2`."

**Specifying the join condition:**

```python
df1.join(df2, on="id", how="inner")                         # same column name
df1.join(df2, on=["id", "date"], how="inner")               # multi-column, same names
df1.join(df2, on=(df1.id == df2.user_id), how="inner")      # explicit expression
```

When using the string-name form, Spark drops the duplicate join column from the result. When using the expression form, both columns remain — and if other columns share names, we'll get ambiguous column references downstream. The fix is to rename one side first or to `select` exactly what we want from each side:

```python
df1.join(df2, df1.id == df2.user_id).select(df1["*"], df2["region"])
```

**Performance considerations.**

- Joins are usually wide transformations: Spark shuffles both sides so matching keys land together.
- For a small lookup table joined to a large fact table, **broadcast** the small one: `df_big.join(broadcast(df_small), "id")`. This avoids the shuffle on the big side entirely.
- **Skew** — if one key dominates (e.g., 90% of events have `user_id = "guest"`), one task ends up doing nearly all the work and stalls the whole stage. Worth being aware of; mitigations include salting the key or using AQE skew handling.

---

## 16. Set Operations

These stack or compare entire DataFrames as sets of rows.

```python
df1.union(df2)              # stack vertically — must match columns by POSITION
df1.unionByName(df2)        # safer — match columns by NAME
df1.intersect(df2)          # rows present in both
df1.subtract(df2)           # rows in df1 not in df2
df1.exceptAll(df2)          # like subtract but preserves duplicate counts
```

`union` matches columns positionally, which means a schema mismatch produces silently wrong results, not an error. **Default to `unionByName`** unless we have a specific reason not to.

In current Spark versions, `union` does **not** deduplicate (it's effectively the SQL `UNION ALL`). Older Spark behaved differently, which trips up people coming from older code bases. To get distinct results, chain `.distinct()` explicitly.

---

## 17. Window Functions

Window functions compute values across a "window" of rows relative to the current row, *without* collapsing rows the way `groupBy` does. This is how we do running totals, moving averages, ranks, lags, and "top-N per group."

```python
from pyspark.sql.window import Window
from pyspark.sql.functions import sum, row_number, rank, dense_rank, lag, lead
```

**Defining a window:**

```python
w = Window.partitionBy("country").orderBy("date")
```

- `partitionBy` defines the groups within which the window operates (similar role to `groupBy`).
- `orderBy` defines the row order *inside* each partition.

**Applying it:**

```python
df.withColumn("running_total", sum("revenue").over(w))
df.withColumn("rn", row_number().over(w))
df.withColumn("prev_revenue", lag("revenue", 1).over(w))
```

**Window-specific functions:**

- `row_number()` — unique sequential number, ties broken arbitrarily.
- `rank()` — same value gets same rank, leaves gaps (1, 2, 2, 4).
- `dense_rank()` — same value gets same rank, no gaps (1, 2, 2, 3).
- `lag(col, n)`, `lead(col, n)` — value from n rows before/after.
- `first()`, `last()` — first or last value in the window.
- `ntile(n)` — bucket rows into n groups.

Regular aggregates (`sum`, `avg`, `min`, `max`, `count`) also work over windows.

**Frame specification** controls *which* rows in the partition are included relative to the current row:

```python
from pyspark.sql.window import Window

# rolling 7-day-ish: current row + 6 preceding
w = Window.partitionBy("user").orderBy("date").rowsBetween(-6, 0)

# everything from the start of the partition through the current row (running total default)
w = Window.partitionBy("user").orderBy("date") \
    .rowsBetween(Window.unboundedPreceding, Window.currentRow)
```

`rowsBetween` counts rows; `rangeBetween` counts logical units of the order column (useful for time-based windows).

**Top-N per group** is the canonical window pattern:

```python
w = Window.partitionBy("category").orderBy(col("score").desc())
df.withColumn("rn", row_number().over(w)).filter(col("rn") <= 3)
```

---

## 18. Pivoting & Reshaping

**Pivoting** turns distinct values of a column into separate columns:

```python
df.groupBy("region").pivot("product").agg(sum("revenue"))
```

Each distinct value of `product` becomes a column; the cells hold `sum(revenue)` for that region/product combination.

**Performance tip:** if we know the values up front, pass them to `pivot` to skip the pre-scan that would otherwise discover them:

```python
df.groupBy("region").pivot("product", ["A", "B", "C"]).agg(sum("revenue"))
```

**Unpivoting** (wide-to-long) is `df.unpivot(...)` in newer Spark. In older versions we use the `stack()` SQL function inside a `selectExpr`.

**When to pivot vs. when to use `when()`.** Pivoting is right when the set of output columns is data-driven (one column per distinct value in the source). When the output columns are a known, small set, a `groupBy` with conditional aggregations is often clearer:

```python
df.groupBy("region").agg(
    sum(when(col("product") == "A", col("revenue"))).alias("A"),
    sum(when(col("product") == "B", col("revenue"))).alias("B"),
)
```

---

## 19. Working with Complex Types

Spark supports nested column types: arrays, structs, and maps. They show up most often when reading JSON or working with output from window/aggregation functions like `collect_list`.

**Arrays:**

```python
from pyspark.sql.functions import (
    array, size, array_contains, array_distinct,
    array_union, array_intersect, explode, explode_outer,
)

array(col("a"), col("b"), col("c"))     # construct an array column
col("tags").getItem(0)                  # index access
col("tags")[0]                          # same thing, bracket form
size(col("tags"))                       # length
array_contains(col("tags"), "vip")      # boolean
explode(col("tags"))                    # one row per element (drops empty/null arrays)
explode_outer(col("tags"))              # like explode but keeps a null row for empty/null arrays
```

**Structs** are nested records — JSON objects, basically. Created automatically when reading nested JSON, or explicitly with `struct()`:

```python
from pyspark.sql.functions import struct
df.withColumn("addr", struct("street", "city", "zip"))

# accessing fields:
col("addr.city")                        # dotted path
col("addr").getField("city")            # same thing
df.select("addr.*")                     # flatten one level: addr.city → city, addr.zip → zip
```

**Maps** are key→value pairs:

```python
from pyspark.sql.functions import create_map, lit
create_map(lit("k1"), col("v1"), lit("k2"), col("v2"))
col("m").getItem("k1")
col("m")["k1"]
```

When working with deeply nested data, the standard playbook is: explode arrays to rows, then `select("struct.*")` to flatten structs to columns, then proceed with normal DataFrame operations.

---

## 20. User-Defined Functions (UDFs)

UDFs let us write Python logic and use it in column expressions. They are powerful — and they should be a last resort.

**Basic syntax:**

```python
from pyspark.sql.functions import udf
from pyspark.sql.types import StringType

@udf(returnType=StringType())
def clean_name(s):
    return s.strip().title() if s else None

df.withColumn("name_clean", clean_name(col("name")))
```

**Why UDFs are slow:**

- They break the **Catalyst optimizer** — Spark can't see inside Python code, so it can't push predicates, prune columns, or reorder operations across the UDF boundary.
- Every row's data has to be **serialized out of the JVM, sent to a Python worker, and serialized back**. This is enormously expensive at scale.
- Spawning Python workers is the source of the `python3` / `PYSPARK_PYTHON` errors many of us have hit. That entire execution path exists *for UDFs*.
- Typical slowdown is **10–100x** versus an equivalent expression built from built-in functions.

**Before writing a UDF, check the built-ins.** The vast majority of "I need a UDF" turns out to be a built-in we missed — check `pyspark.sql.functions` and the Spark SQL function reference. String manipulation, math, dates, regex, conditional logic, JSON parsing, and array/map operations all have native equivalents.

**Pandas UDFs (vectorized UDFs)** are the better option when we genuinely need custom logic. They operate on a pandas Series (or DataFrame) at a time instead of one row at a time, and use Apache Arrow for fast JVM↔Python data transfer:

```python
from pyspark.sql.functions import pandas_udf
from pyspark.sql.types import DoubleType
import pandas as pd

@pandas_udf(DoubleType())
def normalize(s: pd.Series) -> pd.Series:
    return (s - s.mean()) / s.std()

df.withColumn("z_score", normalize(col("value")))
```

Pandas UDFs are typically much closer to native-function speed than row-at-a-time UDFs.

**Pitfalls regardless of UDF flavor:**

- The return type **must** be specified. Default is `StringType`, which silently misrepresents data if the function returns something else.
- The Python function must defend against `None` inputs itself — Spark passes nulls through as Python `None`.

---

## 21. Caching & Persistence

By default, Spark recomputes a DataFrame every time we run an action on it (or on something derived from it). For pipelines that touch the same intermediate result multiple times, that's wasteful — `cache()` and `persist()` let us materialize the result once and reuse it.

```python
df_clean = df.filter(...).withColumn(...).select(...)
df_clean.cache()

df_clean.groupBy("a").count().show()        # triggers materialization + first use
df_clean.filter(col("x") > 0).count()       # reuses the cached result
```

**`cache()` vs. `persist()`.**

- `cache()` is shorthand for `persist(StorageLevel.MEMORY_AND_DISK)`.
- `persist()` accepts a storage level: `MEMORY_ONLY`, `MEMORY_AND_DISK`, `DISK_ONLY`, plus `_SER` variants that store serialized (smaller, slower to read) and `_2` variants that replicate.

**Caching is lazy.** The call itself just marks the DataFrame for caching. The *first action* after `cache()` is what actually populates the cache. Subsequent actions hit the cached data.

**When to cache:**

- The same DataFrame is used in multiple downstream branches.
- The DataFrame is expensive to compute.
- It fits in available memory (or memory + disk for `MEMORY_AND_DISK`).

**When to skip:**

- One-shot pipelines (computed once, used once).
- DataFrame much larger than available memory.
- Memory-constrained clusters where caching evicts other useful data.

**`unpersist()`** releases the cached data when we're done with it. Good hygiene in long-running notebooks or jobs that build many intermediate datasets.

---

## 22. Inspecting & Debugging

A few tools cover most debugging needs:

```python
df.show(20, truncate=False)         # see the data; truncate=False shows full strings
df.printSchema()                    # column names and types
df.count()                          # row count — note: full execution
df.explain()                        # physical plan
df.explain(True)                    # all plans: parsed, analyzed, optimized, physical
```

**Reading an explain plan.** At a beginner level, scan for these landmarks:

- **`Scan`** — file/source reads. Look for what columns and filters got pushed down.
- **`Filter`** — predicate evaluation.
- **`Project`** — column selection/expression evaluation.
- **`Exchange`** — a shuffle. Each one is expensive; minimize them.
- **`*HashAggregate`**, **`*SortMergeJoin`**, **`*BroadcastHashJoin`** — the actual aggregation/join implementations chosen by the optimizer. The leading `*` indicates whole-stage codegen, which is good.

If a join shows up as `BroadcastHashJoin`, Spark is broadcasting one side — usually what we want for a small lookup table. If it's `SortMergeJoin`, both sides are being shuffled.

**`df.count()` as a sanity check** is fine but not free — it's a full execution of the plan up to that point. Use sparingly in production code; freely in exploration.

**The Spark UI** at `http://localhost:4040` (or wherever the driver runs) shows stages, tasks, shuffle read/write sizes, and per-stage timing. When something is slow, the UI is the first place to look — it will show which stage is the bottleneck and whether the cost is shuffle, scan, compute, or skew.

---

## 23. Putting It Together

A realistic end-to-end pipeline pulls in most of what we've covered:

```python
from pyspark.sql.functions import col, when, sum, broadcast
from pyspark.sql.window import Window
from pyspark.sql.functions import row_number

# 1. Read
orders = spark.read.parquet("s3://.../orders/")
customers = spark.read.parquet("s3://.../customers/")

# 2. Clean nulls + cast types
orders_clean = (orders
    .na.drop(subset=["order_id", "customer_id"])
    .withColumn("amount", col("amount").cast("double"))
    .withColumn("order_ts", col("order_ts").cast("timestamp")))

# 3. Derive new columns
orders_enriched = orders_clean.withColumn("amount_bucket",
    when(col("amount") < 10, "small")
    .when(col("amount") < 100, "medium")
    .otherwise("large"))

# 4. Filter
orders_2024 = orders_enriched.filter(col("order_ts") >= "2024-01-01")

# 5. Join to a small lookup (broadcast)
joined = orders_2024.join(broadcast(customers), on="customer_id", how="left")

# 6. Aggregate
by_region = joined.groupBy("region").agg(
    sum("amount").alias("total_revenue"),
)

# 7. Window — top 3 customers per region by spend
spend = joined.groupBy("region", "customer_id").agg(sum("amount").alias("spend"))
w = Window.partitionBy("region").orderBy(col("spend").desc())
top3 = spend.withColumn("rn", row_number().over(w)).filter(col("rn") <= 3).drop("rn")

# 8. Write
top3.write.mode("overwrite").parquet("s3://.../top3_per_region/")
```

Two things to internalize from this:

- **Lazy evaluation means the whole chain is optimized together.** Don't write Java-style code that materializes intermediate results "to be safe." Long, expressive chains are exactly what Catalyst is designed for.
- **Fear premature `collect()` or `toPandas()`.** Both pull data to the driver. On anything but tiny results, this is the single fastest way to crash a job. `show()`, `write`, and aggregations that stay in Spark are almost always what we want.

**Style notes.** Name intermediate DataFrames when a chain branches (so we can join, filter, or aggregate the same intermediate two different ways). Comment on non-obvious transforms — especially anything involving null handling, time zones, or skew workarounds.

---

## 24. What's Next

The DataFrame API is one entry point into Spark. Building on what we've covered:

- **Spark SQL** — exactly the same operations, expressed as SQL strings against registered views. We can mix freely with DataFrame code in the same job. If we're already comfortable with SQL, this is often the most natural way to express joins, aggregations, and window functions.
- **Performance tuning** — partitioning strategy, broadcast joins, skew handling, Adaptive Query Execution (AQE), and reading explain plans deeply. Most "Spark is slow" problems trace back to a small number of common patterns we'll learn to recognize.
- **Structured Streaming** — the same DataFrame API applied to unbounded data streams. Almost everything we learned today carries over; the new ideas are around triggers, watermarks, and output modes.
