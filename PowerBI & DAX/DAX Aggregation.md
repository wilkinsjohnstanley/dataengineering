# DAX Aggregation

Aggregation is the bread and butter of DAX. Most measures we write boil down to "take a column or table and collapse it into a single number" — a total, an average, a count. Getting comfortable with the aggregation functions (and knowing when to reach for the iterator variants) is the foundation everything else builds on.

---

## What Aggregation Means in DAX

**Aggregation** is the act of collapsing many values into one. `SUM(Sales[Amount])` takes every value in the `Amount` column and returns a single number. `COUNTROWS(Sales)` takes an entire table and returns how many rows it has.

Two things are worth internalizing up front:

- **Aggregations always respect the current filter context.** When a measure is dropped into a visual, DAX first applies all the filters coming from that visual (slicers, row/column headers, page filters, etc.) and only then aggregates over what remains. The same measure returns different numbers in different cells of the same table because each cell has a different filter context.
- **Aggregations operate on columns or tables, not individual rows.** If we need per-row logic before aggregating, that's a job for an iterator — we'll get to those shortly.

---

## Basic Aggregators

These are the functions we'll use constantly. They all take a single column (except `COUNTROWS`, which takes a table) and return a scalar.

```dax
Total Sales    = SUM(Sales[Amount])
Average Price  = AVERAGE(Products[Price])
Smallest Order = MIN(Sales[Amount])
Largest Order  = MAX(Sales[Amount])
```

The counting functions have a few variants worth knowing:

- **`COUNT`** — counts numeric values in a column, ignoring blanks.
- **`COUNTA`** — counts non-blank values in a column regardless of type. Use this for text columns.
- **`COUNTROWS`** — counts rows in a table. The most common way to count records.
- **`DISTINCTCOUNT`** — counts unique values in a column. Great for "how many distinct customers bought something this month."

```dax
Order Count     = COUNTROWS(Sales)
Customer Count  = DISTINCTCOUNT(Sales[CustomerID])
```

One rule of thumb: if we're counting records, prefer `COUNTROWS(TableName)` over `COUNT(TableName[SomeColumn])`. It's clearer about intent and doesn't depend on a specific column existing.

---

## Iterator ("X") Functions

Basic aggregators work on one column at a time. But what if the calculation depends on *multiple* columns per row? Revenue is a classic example — it's quantity times price, and those live in two different columns.

This is where **iterator functions** come in. They end in `X` and always take two arguments: a table to walk through, and an expression to evaluate for each row.

```dax
SUMX(<table>, <expression>)
AVERAGEX(<table>, <expression>)
MINX(<table>, <expression>)
MAXX(<table>, <expression>)
COUNTX(<table>, <expression>)
```

The pattern is:

1. Walk the table row by row.
2. Evaluate the expression in the context of each row (this is called **row context**).
3. Collect the results and aggregate them with the corresponding function.

So `SUMX` does a row-by-row calculation and then sums the results. `AVERAGEX` does a row-by-row calculation and then averages the results. And so on.

---

## Quick Example

Imagine a `Sales` table with columns `Qty` and `Price`, but no pre-computed revenue column. We want total revenue.

```dax
Total Revenue = SUMX(Sales, Sales[Qty] * Sales[Price])
```

For each row, DAX multiplies `Qty` by `Price`, then sums all those per-row products. If we instead wrote `SUM(Sales[Qty]) * SUM(Sales[Price])`, we'd get total quantity times total price — a completely different (and wrong) number.

---

## When to Use Which

The rule of thumb:

- **Use a basic aggregator** when the value we want is already sitting in a single column. `SUM(Sales[Amount])`, `AVERAGE(Products[Price])`, `COUNTROWS(Orders)`.
- **Use an iterator** when the per-row value has to be computed from multiple columns, or when we need to apply per-row logic before aggregating. `SUMX`, `AVERAGEX`, and their siblings.

Iterators are strictly more powerful than basic aggregators — `SUM(Sales[Amount])` is equivalent to `SUMX(Sales, Sales[Amount])`. The reason we don't always use iterators is clarity (basic aggregators read more cleanly) and, at large scale, performance (the engine has more optimization options with basic aggregators).

---

## Common Pitfalls

**Reaching for `SUM` when we need `SUMX`.** This is the classic DAX mistake. If the calculation involves multiplying, dividing, or otherwise combining values from the same row, we need an iterator. `SUM(A) * SUM(B)` is not the same as `SUMX(T, A * B)`.

**Reaching for `SUMX` when `SUM` would do.** The other direction happens too — wrapping a simple column sum in `SUMX` adds noise without adding value. If the expression inside the iterator is just `Table[Column]`, use the basic aggregator.

**Forgetting that `COUNT` ignores blanks and non-numerics.** If we want "how many rows have a value in this text column," use `COUNTA` or `COUNTROWS` with a filter, not `COUNT`.

**Assuming an aggregation ignores filters.** It doesn't. Every measure runs inside the current filter context. If a measure looks wrong, the first question to ask is "what filters are being applied here?" — not "is my formula broken?" We'll cover how to deliberately modify filter context when we get to `CALCULATE`.
