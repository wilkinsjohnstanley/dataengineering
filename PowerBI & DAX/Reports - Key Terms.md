# Power BI — Reports

**Report** — the `.pbix` file you work on in Power BI Desktop. It contains everything: the data model, DAX measures, and all report pages with their visuals. When published to the Service, it splits into a report (the visuals/pages) and a dataset (the model), but in Desktop it's all one file.

**Measure** — a named DAX formula that calculates a value on the fly. It doesn't live in any row of your data — it's a formula that evaluates whenever it's used in a visual. `Total Sales = SUM(Financials[Gross Sales])` is a measure. It has no fixed value; its result changes depending on the filter context. Measures show up in the Fields pane with a little calculator icon.

**Calculated column** — the other thing DAX can create. Unlike a measure, a calculated column is computed row by row and stored in the model like any other column. It has a fixed value per row that doesn't change with filter context. Use calculated columns when you need a value for each row (like a category label or a per-row calculation). Use measures for anything that should aggregate or respond to filters. In practice, measures are far more common.

**Card** — a visual type that shows a single number. Drop a measure into it and it displays the result. Useful for KPIs and headline figures like total revenue, order count, average deal size.

**Slicer** — a visual that acts as a filter control for the page. It looks like a list, dropdown, or set of buttons depending on how you configure it. When a user selects a value in a slicer, every other visual on the page filters to that selection. It's how you give users the ability to interactively explore the data.

**Visual** — the general term for any chart, table, card, map, or other element on the report canvas. Bar charts, line charts, matrices, cards, slicers — they're all visuals. Each one creates its own filter context based on what fields are assigned to it.

**Column** — a column of data stored in the model, originating from the data source or created during the ETL phase in Power Query. Columns hold actual data values — one per row.

**Field** — the general term for anything you can drag into a visual from the Data pane. Both columns and measures are fields. Columns have a table icon; measures have a calculator icon. When building visuals, you work with fields — the distinction between column and measure happens behind the scenes.

## Filter Context

Filter context is the set of filters that are active at the moment a DAX measure evaluates. Every time DAX calculates a value, it's answering the question "what is this result given the current filters?"

A measure like `Total Sales = SUM(Sales[Amount])` doesn't have a fixed value. Put it in a card with no filters — it returns the grand total. Put it in a bar chart with Country on the axis — it calculates once per country, because the chart creates a separate filter context for each bar. Add a slicer for Year set to 2024 — every visual now has that filter layered on top.

Filter context comes from multiple sources that all stack together:

- **Row context** — in a table or matrix visual, each row creates its own filter context
- **Visual context** — fields on the axes, legend, or grouping of a visual all contribute filters
- **Slicer context** — slicer selections add their values as filters
- **Page and report level filters** — filters set in the Filters pane that apply to a whole page or the entire report

DAX evaluates measures against the intersection of all active filters. CALCULATE is the function that lets you override this — ignore a filter, replace it, or add a new one.