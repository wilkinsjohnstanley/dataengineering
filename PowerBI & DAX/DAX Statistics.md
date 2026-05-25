# DAX Statistics

Totals and averages answer "how much" and "on average how much." They don't tell us how values are *distributed*, whether there are outliers, or how any one value compares to the rest. That's where DAX's statistical and ranking functions come in. We'll cover the ones that show up most in real reports.

---

## Central Tendency and Spread

Averages can mislead. A handful of very large or very small values will pull the mean around, so two datasets with the same average can look completely different. A few extra functions round out the picture.

### Median

The **median** is the middle value — half the observations are above it, half below. It's resistant to outliers in a way the mean isn't.

```dax
Median Order Size = MEDIAN(Sales[Amount])
```

`MEDIANX` is the iterator version, for when the value being summarized is computed per row rather than sitting in a column:

```dax
Median Line Total = MEDIANX(Sales, Sales[Qty] * Sales[Price])
```

### Standard Deviation and Variance

**Standard deviation** measures how spread out values are around the mean. **Variance** is just standard deviation squared — same information, different scale. Both come in two flavors:

- **`.P`** — treat the data as the *entire population*. Use this when the table contains every observation that exists (e.g., all sales, all employees).
- **`.S`** — treat the data as a *sample* drawn from a larger population. Use this when we're estimating the population's spread from a subset.

```dax
Sales StdDev (Population) = STDEV.P(Sales[Amount])
Sales StdDev (Sample)     = STDEV.S(Sales[Amount])
Sales Variance            = VAR.P(Sales[Amount])
```

In most business reporting we have the full population (all the sales that actually happened), so `.P` is the usual default. `.S` is more common in scientific or survey contexts. When in doubt, the numbers won't differ much except on very small tables.

---

## Distribution

### Percentiles

A **percentile** is a cut-point in the distribution. The 90th percentile is the value below which 90% of observations fall. Percentiles are invaluable for SLA-style thinking ("95% of orders ship within N days") and for spotting outliers.

```dax
P90 Order Value = PERCENTILE.INC(Sales[Amount], 0.9)
```

The second argument is a fraction between 0 and 1. Two variants exist:

- **`PERCENTILE.INC`** — inclusive. The result can equal the min or max of the data. This is the one to reach for by default.
- **`PERCENTILE.EXC`** — exclusive. The result falls strictly between the min and max. Used in some statistical conventions; rarely what we want for business reporting.

### Geometric Mean

The **geometric mean** is the right average when working with growth rates, ratios, or percent changes — anything that compounds multiplicatively. Plain `AVERAGE` will overstate the "typical" rate in these cases.

```dax
Avg Growth Rate = GEOMEAN(GrowthRates[Rate])
```

If we're averaging quantities that add (dollars, units), use `AVERAGE`. If we're averaging quantities that multiply (growth factors, return multiples), use `GEOMEAN`.

---

## Ranking

Ranking answers "where does this item sit relative to the others?" DAX has two ranking functions that are easy to confuse.

### `RANK.EQ`

`RANK.EQ` ranks a value against a column of values already in the model. It's closest in spirit to Excel's `RANK`.

```dax
Price Rank = RANK.EQ(Products[Price], Products[Price])
```

It works, but it's limited: the thing being ranked has to be a column value, not a measure. That rules out most of the interesting cases in Power BI.

### `RANKX`

**`RANKX`** is the ranking function we'll actually use. It's an iterator — it walks a table, evaluates a measure (or expression) for each row, and returns the rank of the current row's value against that list.

```dax
RANKX(<table>, <expression>, [<value>], [<order>], [<ties>])
```

Only the first two arguments are required in most cases. The classic use:

```dax
Customer Rank = RANKX(ALL(Customers), [Total Sales])
```

A few things to notice:

- **`ALL(Customers)`** strips the row/column context so the ranking is against *every* customer, not just the one in the current row of the visual. Without `ALL`, every customer would rank 1 (because the context filters down to a single customer).
- The expression `[Total Sales]` is a measure. That's the key advantage over `RANK.EQ` — we can rank by anything we can express as a measure.
- By default, ranks are **descending** (highest value = rank 1), which is usually what we want for "top performer" scenarios. Pass `ASC` as the fourth argument to flip it.

---

## Use Cases

- **Top N analysis** — "Show me the top 10 customers by revenue." Combine `RANKX` with a filter: `RANKX(ALL(Customers), [Total Sales]) <= 10`.
- **Outlier detection** — Use `PERCENTILE.INC` to find the 1st and 99th percentiles, then flag anything outside that range.
- **Performance tiers** — Bucket results by percentile (top quartile, middle 50%, bottom quartile) using `PERCENTILE.INC`.
- **Variability reporting** — Pair `AVERAGE` with `STDEV.P` to show both the typical value and how consistent things are. A high standard deviation next to a stable average tells a very different story than a low one.

---

## Common Pitfalls

**Forgetting `ALL` in `RANKX`.** Without it, the ranking collapses to 1 for every row because the filter context has already narrowed the table to a single item.

**Using `AVERAGE` for growth rates.** Compounding returns don't average arithmetically. Reach for `GEOMEAN` instead.

**Mixing up `.P` and `.S`.** It rarely matters on large tables, but on small samples the difference is real. Default to `.P` unless we know we're working with a sample.

**Treating the mean as "the typical value."** When distributions are skewed, the median is often a better summary. Reporting both gives a fuller picture.
