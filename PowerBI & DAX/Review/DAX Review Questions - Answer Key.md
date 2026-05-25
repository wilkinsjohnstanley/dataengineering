# DAX Review Questions — Answer Key

---

## Aggregation

1. **What does it mean that DAX aggregations "respect the current filter context"? Why does the same measure return different numbers in different cells of a visual?**

    Every measure runs inside a filter context — the set of filters coming from the current cell of the visual (slicers, row/column headers, page-level filters, cross-filtering from other visuals, etc.). Before the aggregation runs, DAX first narrows the data down to what those filters allow, *then* aggregates over what remains.

    That's why the same `Total Sales = SUM(Sales[Amount])` measure shows a grand total in a card, per-country totals in a bar chart, and per-product-per-month totals in a matrix — each cell applies a different filter context to the same formula. The formula isn't changing; the slice of data it's running over is.

---

2. **What's the difference between `SUM` and `SUMX`? Give an example of a calculation that requires `SUMX` and explain why `SUM` can't do it.**

    `SUM` is a basic aggregator — it takes a **single column** and adds up its values. `SUMX` is an **iterator**: it walks a table row by row, evaluates an expression in the context of each row, and then sums the per-row results.

    The classic example is revenue from a table that has `Qty` and `Price` but no pre-computed revenue column:

    ```dax
    Total Revenue = SUMX(Sales, Sales[Qty] * Sales[Price])
    ```

    `SUM` can't do this because it only sees one column at a time. Writing `SUM(Sales[Qty]) * SUM(Sales[Price])` gives you total quantity times total price — a completely different (and wrong) number. The per-row multiplication has to happen *before* the sum, which is exactly what the iterator gives you.

---

3. **When would we use `COUNTROWS` over `COUNT`? When would we use `DISTINCTCOUNT` instead of either?**

    `COUNT` counts **numeric values** in a column, ignoring blanks. `COUNTROWS` counts **rows in a table**, regardless of what's in any particular column.

    Use `COUNTROWS` when you want "how many records" — it's clearer about intent, doesn't depend on a specific column existing, and isn't fooled by blanks. `COUNTROWS(Sales)` reads obviously as "number of sales."

    Use `DISTINCTCOUNT` when you want "how many unique values" rather than "how many rows." Classic cases: how many distinct customers bought something this month (`DISTINCTCOUNT(Sales[CustomerID])`), how many unique products, how many distinct days had any activity. `COUNT` and `COUNTROWS` would give you the number of rows/transactions instead.

---

## Statistics

1. **Why might the median be a more useful summary than the mean? Give a scenario where reporting the mean would be misleading.**

    The median is the middle value — half above, half below — and it's **resistant to outliers**. The mean gets dragged around by extreme values, so in a skewed distribution the mean doesn't describe "the typical case" anymore.

    Classic scenario: **employee salaries at a company with one founder earning $10M**. If ninety-nine employees earn $60K and the founder earns $10M, the mean is about $160K — which implies the "average employee" earns well into six figures. Nobody's actual experience looks like that. The median ($60K) tells a much truer story about a typical employee.

    The same pattern shows up with **customer order sizes** (a handful of huge enterprise deals pull the mean far above what a typical customer spends), **house prices in a neighborhood**, and **response times** where a few very slow outliers distort the average. Reporting both mean and median side-by-side is often the best answer — if they diverge, that's itself a signal worth investigating.

---

2. **What's the practical difference between `STDEV.P` and `STDEV.S`? Which one is the right default for typical business reporting, and why?**

    `STDEV.P` treats the data as the **entire population** — every observation that exists. `STDEV.S` treats the data as a **sample** drawn from a larger population and adjusts the formula accordingly (dividing by n−1 instead of n) to produce an unbiased estimate of the population's spread.

    For typical business reporting, **`STDEV.P` is the right default**. When we're looking at "all the sales that actually happened this year" or "all of our employees," the table *is* the population — there's no larger unseen group we're inferring about. `STDEV.S` is appropriate in scientific or survey contexts where the table genuinely is a sample.

    On large tables the numbers barely differ. On small samples the gap is real, so the distinction does matter when n is low.

---

3. **What does `PERCENTILE.INC(Sales[Amount], 0.9)` return, and how would we describe that number in plain English to a stakeholder?**

    It returns the **90th percentile** of the sales amounts — the value such that 90% of sales fall at or below it (and 10% are above it).

    In plain English: *"90% of our sales are $X or less, and the top 10% are bigger than that."* Or, flipped: *"$X is the threshold for a top-10% sale."*

    This is the kind of framing that's useful for SLA thinking ("95% of orders ship within 2 days"), sizing conversations ("most deals are under $X, but the top tier goes well above"), and spotting where the long tail starts.

---

4. **Why is `GEOMEAN` the right function for averaging growth rates, while `AVERAGE` is the right function for averaging dollar amounts?**

    `AVERAGE` (the arithmetic mean) is the right answer when the values **add up** — dollars, units, counts. Summing them and dividing by n gives a meaningful "typical" value.

    Growth rates, ratios, and percent changes don't add — they **compound multiplicatively**. A year that grows 50% followed by a year that shrinks 50% doesn't net to zero; it nets to a 25% loss (1.5 × 0.5 = 0.75). The arithmetic mean of `+50%` and `−50%` is `0%`, which is wrong. The geometric mean handles this correctly by multiplying the growth factors and taking the nth root, giving you the constant rate that would produce the same end-to-end result.

    Rule of thumb: if the quantities **add**, use `AVERAGE`; if they **multiply**, use `GEOMEAN`.

---

5. **In this measure, what is `ALL(Customers)` doing, and what would happen if we removed it?**

    ```dax
    Customer Rank = RANKX(ALL(Customers), [Total Sales])
    ```

    `ALL(Customers)` **strips the filter context** from the Customers table, so `RANKX` iterates over *every* customer in the model rather than just the one in the current row of the visual.

    Without `ALL`, the filter context of each cell has already narrowed the Customers table down to the single customer on that row. `RANKX` would then be ranking that one customer against a list containing only itself — which means every customer gets rank **1**. That's the single most common `RANKX` mistake, and it's why "forgetting `ALL`" is the first pitfall in the notes.

---

## CALCULATE

10. **What makes `CALCULATE` unique among DAX functions? What can it do that no other function can?**

    `CALCULATE` is the only function in DAX that can **modify the filter context**. Every other function reads the context it's given and evaluates inside it. `CALCULATE` can add filters, override existing ones, or remove them entirely before its expression runs.

    That's why it's the hinge for everything interesting — time intelligence, percent-of-total, what-if analysis, filtered totals, conditional comparisons. If a measure needs to answer a different question than the one the current cell is asking, the answer goes through `CALCULATE`. There isn't another way.

---

11. **Describe the three things a filter argument inside `CALCULATE` can do to the existing filter context.**

    1. **Add** — If the filter targets a column that isn't already filtered, it simply narrows the context further. Passing `Products[Category] = "Bikes"` in a visual that has no category filter adds a category filter.

    2. **Override** — If the filter targets a column that's *already* filtered, the new filter **replaces** the existing one for that column. Filters on the same column don't stack; the innermost one wins. This is the behavior that trips people up — it's not "add on top," it's "replace."

    3. **Remove** — Using `ALL` or `ALLEXCEPT` strips filters instead of replacing them. `ALL(Products)` says "pretend no filter applies to this table." `ALLEXCEPT` clears everything *except* the columns listed.

---

12. **If a visual is already filtered to `Products[Category] = "Helmets"`, what does the following measure return, and why?**

    ```dax
    Bike Sales = CALCULATE(SUM(Sales[Amount]), Products[Category] = "Bikes")
    ```

    It returns **bike sales** — not helmet sales, and not zero.

    The incoming filter context from the visual says `Category = "Helmets"`. But `CALCULATE`'s filter argument also targets the `Category` column, and **filters on the same column override rather than stack**. The `"Bikes"` filter replaces the `"Helmets"` filter for that column before the expression runs, so `SUM(Sales[Amount])` evaluates over Bikes.

    This is the classic "filter override" behavior and is half the reason `CALCULATE` has a reputation for being tricky.

---

13. **What's the difference between `ALL(Products)` and `ALLEXCEPT(Products, Products[Category])`? When would we reach for one over the other?**

    `ALL(Products)` wipes out **every filter** on the Products table — category, subcategory, color, price band, anything. You use it when you genuinely want to ignore the entire table's filters. The classic case is a percent-of-total denominator where you want "sales across *all* products regardless of any product filter."

    `ALLEXCEPT(Products, Products[Category])` clears every filter on Products **except** the one on Category. You use it when you want to remove most filters but **preserve a specific one**. Typical case: a measure that should react to the category slice but ignore everything else about products (subcategory, color, size).

    The common mistake is reaching for `ALL` and being surprised that the result ignored filters you meant to keep. If a specific filter needs to survive, `ALLEXCEPT` is the tool.

---

14. **Walk through the percent-of-total pattern. Why does the denominator need `ALL`, and what would the measure return without it?**

    ```dax
    % of All Products =
    DIVIDE(
        [Total Sales],
        CALCULATE([Total Sales], ALL(Products))
    )
    ```

    The **numerator** is `[Total Sales]` in the current filter context — in a visual broken out by product, that's sales for the specific product on each row.

    The **denominator** is `[Total Sales]` with the Products filter stripped away — which gives sales across *every* product, the grand total. `ALL(Products)` is what makes that happen.

    Dividing the two produces each product's share of the total.

    **Without `ALL`**, the denominator runs in the same filter context as the numerator — it would also be filtered to the specific product on that row. The numerator and denominator would be equal, and the measure would return **100% on every row**. That's the telltale sign you forgot `ALL` in a percent-of-total.

---

15. **What is context transition, and why does it explain why measures "just work" when used inside an iterator like `SUMX`?**

    Iterators like `SUMX` create **row context** — they walk a table one row at a time, and inside the iterator expression you can refer to columns from the current row. But row context is **not** filter context; by itself it doesn't narrow the model down.

    **Context transition** is the mechanism that converts the current row's values into filter context when a measure (or `CALCULATE`) is evaluated inside row context. The current row's column values get turned into filters, so the measure runs as if the model were filtered down to just that row.

    Every measure reference has an invisible `CALCULATE` wrapped around it, and that's what triggers context transition. It's why this works:

    ```dax
    Sum of Per-Customer Totals = SUMX(Customers, [Total Sales])
    ```

    For each customer row, `[Total Sales]` doesn't know which row it's on by default — row context alone wouldn't filter the Sales table. But context transition fires, converts the current customer into a filter, and the measure returns that customer's total. `SUMX` then sums all those per-customer totals.

    Without context transition, measures inside iterators would just return the same grand total on every row, and the iterator pattern would be useless. It's the quiet piece of plumbing that makes DAX feel like it "just works."
