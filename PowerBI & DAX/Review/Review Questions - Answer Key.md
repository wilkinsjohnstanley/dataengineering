# Review Questions — Answer Key

1. **What are the three steps of ETL, and where does each one happen in Power BI?**

    **Extract** — pulling raw data from a source (CSV, SQL Server, API, SharePoint, etc.). In Power BI this is the **Get Data** step, where you pick a connector and point it at the source.

    **Transform** — cleaning and reshaping the data so it's usable: fixing types, removing columns, filtering rows, merging tables, etc. This happens in the **Power Query Editor** when you click Transform Data.

    **Load** — pushing the cleaned data into the destination. In Power BI, this is **Close & Apply**, which executes every Applied Step and loads the result into the data model where it's ready for relationships, measures, and visuals.

---

2. **Why does the order of Applied Steps matter in Power Query, and what can go wrong if you get it out of order?**

    Applied Steps are a recorded sequence — they execute top to bottom, and each step operates on the output of the step before it. Because later steps reference the state produced by earlier ones (column names, types, row counts), reordering breaks those references.

    Concrete failure modes:
    - Renaming a column after a step that references the old name breaks the later step.
    - Changing a column's type before cleaning its values can turn bad values into errors that didn't exist before (e.g., `$-` in a currency column errors when converted to Fixed Decimal). Sometimes you need to clean *before* typing, not after.
    - Filtering rows after an aggregation gives a different result than filtering before.

    The steps aren't a one-time edit — they replay every refresh, so a fragile ordering will keep breaking.

---

3. **What's the difference between a measure and a calculated column? When would you use each one?**

    A **calculated column** is evaluated row-by-row when the data loads, and the result is stored in the model like any other column. It has **row context** — the formula knows which row it's on.

    A **measure** is a DAX formula that's evaluated on demand, every time a visual requests it. It doesn't store data; it returns a scalar based on the current **filter context** (slicers, row/column headers, etc.).

    Use a **calculated column** when you need a per-row value that feeds into filtering, slicing, or relationships — something that has to exist at the row level (e.g., a category bucket derived from a numeric column).

    Use a **measure** for anything that aggregates or responds to filters — totals, averages, counts, ratios, percent-of-total. Measures are cheaper (nothing is stored) and they re-aggregate correctly as the user slices the report. When in doubt, reach for a measure.

---

4. **You have a spreadsheet with columns for Jan, Feb, Mar, Apr showing monthly revenue. You need to analyze this in Power BI. What transformation do you apply, and why?**

    **Unpivot** the month columns.

    The source is laid out for a human reader — one column per month with a revenue value in each. For analysis, you want one **Month** column (with values Jan, Feb, Mar, Apr) and one **Revenue** column. That lets you put Month on an axis, filter or slice by it, build a relationship to a date table, and write a single measure over Revenue instead of four separate ones.

    In Power Query: select the Jan–Apr columns → Transform tab → Unpivot Columns. This is one of the most common fixes when a spreadsheet was built for humans rather than for analysis.

---

5. **What does `CALCULATE` do, and why is it considered the most important DAX function?**

    `CALCULATE` evaluates an expression in a **modified filter context**. It's the only function in DAX that can *change* the filter context — every other function reads the context it's given and works inside it.

    That makes it the hinge for almost everything interesting: filtered totals (bike sales regardless of what the visual is filtered to), percent-of-total patterns, time intelligence (year-over-year, YTD), what-if analysis, conditional totals. Any time you need a measure to answer a different question than the one the current cell is asking, you need `CALCULATE`.

---

6. **Explain filter context in your own words. Where does it come from?**

    Filter context is the set of filters that apply to a measure at the moment it's evaluated. It's what makes the same measure return different numbers in different cells of the same visual — each cell has its own filter context.

    It comes from everywhere the user (or the report) is narrowing the data:
    - **Slicers** on the page
    - **Row and column headers** in a matrix or chart (e.g., the country on each row contributes `Country = "Canada"` to that row's filter context)
    - **Visual-level, page-level, and report-level filters**
    - **Cross-filtering** from clicks in other visuals
    - Filter arguments from a surrounding `CALCULATE`

    When a measure runs, DAX collects all of these, filters the model down, and only then evaluates the expression.

---

7. **What's the difference between Merge Queries and Append Queries? Give a scenario where you'd use each.**

    **Merge Queries** is a JOIN — it combines two tables **side by side** based on a shared key column. You pick the key on each side and the join type (left outer, inner, full outer, etc.). Use it when you need to enrich one table with columns from another — e.g., a Sales table has a `CountryCode`, and you merge a country lookup table to pull in the full country name and region.

    **Append Queries** is a UNION — it stacks two or more tables **on top of each other**, matching columns by name. The tables need to share the same structure. Use it when the same kind of data is split across multiple sources — e.g., you have `January.csv`, `February.csv`, `March.csv` and you want a single Sales table containing all of them.

    Merge adds columns; Append adds rows.

---

8. **Why should you fix data types before building your model, and what kinds of problems happen if you don't?**

    Wrong types cause DAX calculations to break silently or produce wrong results, and they also break relationships and filtering. Power BI guesses types on import and frequently gets them wrong, so it's worth verifying before anything else.

    Typical problems:
    - **Dates read as text** — you can't use time intelligence, sort chronologically, or build a relationship to a date table.
    - **Numbers read as text** — `SUM` returns blank or errors; the column can't be aggregated at all.
    - **Leading zeros stripped** on codes typed as numbers — zip codes like `02139` become `2139` and no longer match a lookup.
    - **One stray text value** in a numeric column forces the whole column to text.
    - **Type changes applied over bad values** turn them into errors that didn't exist before (e.g., `$-` in a currency column).

    Fixing types first means downstream steps (measures, relationships, merges) all have a stable foundation. Note that type (storage/behavior, set in Power Query) is separate from display format (set later in Report view).

---

9. **Someone asks you to compare sales across five countries, and also show how those sales have trended over the last two years. What visuals would you pick for each, and why?**

    **Comparing across five countries** — a **bar or column chart** with Country on the category axis and Total Sales on the values axis. Bar/column charts are purpose-built for comparing a measure across a small set of categories; five countries is well within the range a bar chart reads cleanly.

    **Trend over the last two years** — a **line chart** with Date on the axis and Total Sales on the values. Line charts are best when continuity and direction of change matter more than individual values, which is exactly what "trend" means. If you also want to see the per-country trends on the same chart, add Country to the legend and you'll get one line per country.

    A combo or matrix can work too, but the bar-plus-line pairing is the standard answer because each visual matches its question: "compare across categories" → bar; "change over time" → line.

---

10. **What actually happens when you click Refresh on a Power BI report? Walk through the sequence.**

    1. Power BI goes back to the **original source** and re-extracts the data. It doesn't reuse what's currently loaded — it pulls a fresh copy.
    2. Every **Applied Step** in Power Query runs **in order** against that new data. Power Query is non-destructive: the steps are a recipe that replays every refresh, not a one-time edit.
    3. The cleaned, transformed result **replaces** the current table contents in the data model.
    4. **Relationships** between tables are re-evaluated against the new data.
    5. **Calculated columns** (which are stored) are recomputed.
    6. **Measures** don't recompute at this stage — they re-evaluate on demand whenever a visual requests them, using the new data and whatever filter context is active.
    7. All **visuals** on the report re-query the model and redraw with the new numbers.

    This is also why Applied Steps have to be resilient — they'll run against data that looks slightly different every time.
