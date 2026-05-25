# Power BI — Data Analysis Notes

## Overview

Data analysis in Power BI happens in Report view, after the ETL phase is complete and the data is loaded into the model. You explore the data by creating measures (DAX formulas that calculate on the fly) and visuals (charts, tables, maps) that respond to filter context. The goal is to answer business questions by choosing the right combination of measures and visuals.

## Measures

Measures are DAX formulas that calculate values on demand. They don't store data — they evaluate every time a visual requests them, and their results change based on the active filter context.

To create a measure: Home → **New Measure** → type a formula in the formula bar → hit Enter. The measure appears as a field in the Data pane with a calculator icon.

### Aggregation

The basic building blocks. These summarize a column of data:

```
Total Sales = SUM(Financials[Gross Sales])
Total Profit = SUM(Financials[Net Total Sales Dollars])
Order Count = COUNTROWS(Financials)
Avg Sale Price = AVERAGE(Financials[Sale Price])
Unique Products = DISTINCTCOUNT(Financials[Product])
Max Sale = MAX(Financials[Gross Sales])
Min Sale = MIN(Financials[Gross Sales])
```

Drop any of these into a visual and the result changes depending on what's filtering it. The same `Total Sales` measure shows the grand total in a card, per-country totals in a bar chart, and per-product totals in a table — all without changing the formula.

### Statistics

Less commonly used day-to-day, but available when needed:

```
Median Sale = MEDIAN(Financials[Gross Sales])
Std Dev = STDEV.P(Financials[Gross Sales])
Variance = VAR.P(Financials[Gross Sales])
```

### CALCULATE

The most important DAX function. It takes a measure and changes its filter context — overriding, adding, or removing filters.

```
Online Sales = CALCULATE(SUM(Financials[Gross Sales]), Financials[Segment] = "Channel Partners")
```

This says "give me total gross sales, but only where Segment is Channel Partners" — regardless of what slicers or visuals are doing. CALCULATE overrides the filter context that would otherwise apply.

Use it for comparisons, exceptions, and any time you need a measure to ignore or replace the filters around it.

## Building Visuals for Analysis

The choice of visual depends on the question you're trying to answer:

- **"How much?"** → Card (single number)
- **"How does X compare across categories?"** → Bar or column chart
- **"How does X change over time?"** → Line chart
- **"What proportion does each category represent?"** → Pie or donut chart
- **"Is there a relationship between X and Y?"** → Scatter plot
- **"What are the exact numbers?"** → Table or matrix

Every visual creates its own filter context. A bar chart with CountryCode on the axis evaluates each measure once per country. Adding a slicer for Product layers another filter on top — now every bar shows results for the selected product only. This interactivity is what makes Power BI reports useful for exploration, not just presentation.

## Analyze Feature

Right-click any data point in a visual → **Analyze** → **Explain the increase** or **Explain the decrease**. Power BI runs a statistical analysis across all the dimensions in your model to find which combinations of fields explain the data point the most.

For example, if Canada's profit is unusually low, Power BI compares that value against what you'd expect given the rest of the data, then tests every dimension — product, date, segment — to find where the biggest divergences are. It ranks the results and shows the top contributors.

This is automated root cause analysis using traditional statistics, not AI or LLM features. It can tell you *where* in your data a difference is concentrated ("the decrease is mostly explained by Product X in Q4") but the business context of *why* is on the human to figure out.

The results should be treated as hypotheses for further investigation, not definitive answers.

## Detecting Outliers

### Visual approach — Scatter plots

Put one measure on each axis (e.g., Units Sold vs. Profit) with a category field like Product in the Details well. Data points far from the main cluster are outliers worth investigating — for example, a product with high sales volume but negative profit.

### Automated approach — Anomaly Detection

Available on line charts only. Select a line chart, then in the **Analytics pane** (magnifying glass icon in the Visualizations pane, next to the paintbrush), add **Anomaly Detection**. Power BI flags data points that fall outside the statistically expected range and marks them on the chart. Click a flagged point to see what's driving the anomaly.

Anomaly Detection works best with evenly distributed time series data. It works conservatively — it will return no explanation rather than an unreliable one, especially with small datasets or irregular data.

## Cross-Filtering

Clicking a data point in one visual automatically filters the others on the page. Click a bar in a bar chart and watch every other visual update to show only that subset. This is cross-filtering and it's on by default.

You can control it per visual: select a visual → Format tab in the ribbon → **Edit Interactions**. Icons appear on every other visual letting you choose whether it filters, highlights, or ignores the selected visual.