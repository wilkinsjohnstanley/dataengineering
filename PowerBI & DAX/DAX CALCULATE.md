# DAX CALCULATE

If we only remember one DAX function, make it `CALCULATE`. It's the single most important function in the language, and it's the one that separates people who can write basic measures from people who can actually model business logic. Everything interesting in DAX — time intelligence, percent-of-total, what-if analysis, conditional totals — runs through `CALCULATE`.

---

## Why CALCULATE Is Special

Every measure runs inside a **filter context** — the set of filters applied by the current cell of a visual (slicers, row/column headers, page filters, and so on). Most functions *read* that context and do their work inside it. `CALCULATE` is the only function that can *modify* it.

That's the whole game. When we want a number that answers a question different from "what's currently filtered in this cell," we need `CALCULATE`.

---

## Syntax

```dax
CALCULATE(<expression>, <filter1>, <filter2>, ...)
```

- **`<expression>`** — what to calculate. Usually a measure or an aggregation like `SUM(...)`.
- **`<filter>` arguments** — zero or more filter modifications. Each one adjusts the filter context before the expression runs.

The filter arguments are applied *first*, then the expression is evaluated in the modified context.

---

## What Filters Do

Filter arguments in `CALCULATE` can do three different things to the existing context. Understanding these three behaviors is the core skill.

### Add to the Context

If we pass a filter on a column that isn't already filtered, it simply narrows the context further.

```dax
Bike Sales = CALCULATE(SUM(Sales[Amount]), Products[Category] = "Bikes")
```

In a visual that isn't already filtered by category, this measure returns bike sales. In a visual already filtered to `Products[Category] = "Helmets"`, the behavior changes — which brings us to the next point.

### Override the Context

If a filter argument targets a column that's *already* filtered, the new filter **replaces** the old one for that column. Filters on the same column don't stack — the innermost one wins.

```dax
Bike Sales = CALCULATE(SUM(Sales[Amount]), Products[Category] = "Bikes")
```

In a row that's currently filtered to `Category = "Helmets"`, this measure still returns bike sales. The `"Bikes"` filter overrode the incoming `"Helmets"` filter for the `Category` column.

This tripping people up is half the reason `CALCULATE` has a reputation for being tricky. It's not "add this filter on top of everything else" — it's "replace whatever filter exists on this column with this one."

### Remove Context

To strip filters instead of replacing them, we use **`ALL`** (or its cousin `ALLEXCEPT`). `ALL` ignores filters on a column or table; `ALLEXCEPT` ignores filters on everything *except* the columns listed.

```dax
All Sales          = CALCULATE(SUM(Sales[Amount]), ALL(Products))
Sales By Category  = CALCULATE(SUM(Sales[Amount]), ALLEXCEPT(Products, Products[Category]))
```

`ALL(Products)` says "pretend no filter is applied to the Products table." `ALLEXCEPT(Products, Products[Category])` says "clear all Product filters except the one on Category."

---

## Common Patterns

### Filtered Totals

The simplest use — a measure that always answers the same specific question regardless of the current slice.

```dax
Bike Revenue = CALCULATE(SUM(Sales[Amount]), Products[Category] = "Bikes")
```

### Percent of Total

A classic two-step: numerator is the current context's total, denominator is the total with the relevant filter removed.

```dax
% of All Products =
DIVIDE(
    [Total Sales],
    CALCULATE([Total Sales], ALL(Products))
)
```

In a visual broken out by product, the numerator is sales for each product. The denominator is sales across *all* products (because `ALL(Products)` strips the product filter). Divide them and we get each product's share of total sales.

### Time Intelligence

DAX ships with a family of time intelligence functions that work exclusively inside `CALCULATE`. They return a table of dates, which `CALCULATE` uses as a filter argument.

```dax
Sales Last Year =
CALCULATE(
    [Total Sales],
    SAMEPERIODLASTYEAR(Dates[Date])
)

Sales YTD =
CALCULATE(
    [Total Sales],
    DATESYTD(Dates[Date])
)
```

These require a proper **date table** marked as a date table in the model, with continuous dates and a relationship to the fact table. That setup is a topic on its own — for now, just know that time intelligence is a `CALCULATE` pattern.

---

## Context Transition

Here's a subtlety that shows up everywhere once we start combining `CALCULATE` with iterators like `SUMX`.

Iterators create **row context** — they walk a table one row at a time, and inside the iterator expression we can refer to columns from that row. But row context is *not* filter context. If we reference a measure from inside an iterator, the measure doesn't automatically "know" which row we're on.

`CALCULATE` fixes this by performing **context transition**: when a measure (or `CALCULATE`) is evaluated inside row context, the current row's values are converted into filter context before the expression runs.

This is why measures inside iterators "just work":

```dax
Total Sales = SUM(Sales[Amount])

Sum of Per-Customer Totals =
SUMX(
    Customers,
    [Total Sales]
)
```

Inside `SUMX`, we're iterating the `Customers` table. For each customer row, `[Total Sales]` is a measure — so context transition kicks in, filters `Sales` to that one customer, and the measure returns that customer's total. `SUMX` then sums all those per-customer totals.

Every measure reference has an invisible `CALCULATE` wrapped around it. That's the mechanism that makes context transition happen. Worth knowing about because it explains a lot of DAX behavior that would otherwise seem like magic.

---

## Common Pitfalls

**Expecting filters to stack instead of override.** Two `CALCULATE` filters on the same column don't combine — the inner one wins. To combine conditions, use a single filter with `&&` or `||`, or use `KEEPFILTERS` (an advanced modifier we won't cover here).

**Misusing `ALL` vs `ALLEXCEPT`.** `ALL(Products)` wipes out *every* filter on the Products table — including the one on the category we wanted to keep. If we need to preserve specific filters, `ALLEXCEPT` is the tool. The common mistake is reaching for `ALL` and then being surprised that the result ignores filters we didn't mean to clear.

**Forgetting that `CALCULATE` is the only way to modify filter context.** Writing a measure that "should" return something different from what's in the current cell? That means we need `CALCULATE`. There isn't another way.

**Putting non-boolean filter expressions directly into `CALCULATE`.** Simple filters like `Products[Category] = "Bikes"` work as shorthand for `FILTER(ALL(Products[Category]), Products[Category] = "Bikes")`. More complex conditions need to be wrapped in `FILTER` explicitly — and `FILTER` has performance implications worth being aware of as models grow.

---

## Wrap-Up

`CALCULATE` is the hinge that the rest of DAX swings on. Basic aggregations tell us what the data contains. Iterators let us compute per-row before aggregating. But `CALCULATE` is what lets us *ask a different question than the one the visual is asking* — and that's where almost all real analytical value lives. If there's one function to get comfortable with, this is it.
