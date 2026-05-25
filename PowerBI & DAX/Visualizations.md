# Power BI — Visualizations

## Charts

### Bar / Column Chart

Compares values across categories. Bar charts are horizontal, column charts are vertical. Use when you want to compare things side by side — sales by country, profit by product. Stacked variants show how subcategories contribute to a total. Clustered variants show subcategories side by side.

### Line Chart

Shows trends over time. Put a date on the axis and a measure on the values. Add a field to the legend to compare multiple trends on the same chart (e.g., sales over time per product). Best when continuity and direction of change matter more than individual values.

### Area Chart

A line chart with the space below the line filled in. Useful for showing volume over time or comparing the magnitude of trends. Stacked area charts show how parts contribute to a whole over time.

### Pie / Donut Chart

Shows proportion of a whole. Each slice represents a category's share of the total. Best with a small number of categories (5 or fewer) — too many slices become unreadable. Donut charts are the same thing with a hole in the middle.

### Scatter Plot

Shows the relationship between two measures. Each dot is a data point plotted on an X and Y axis. Useful for spotting correlations, clusters, and outliers. Add a field to the Details well to control what each dot represents (e.g., one dot per product).

### Combo Chart

Combines a bar/column chart with a line chart on the same visual. Useful when comparing two measures with different scales — e.g., revenue as bars and profit margin as a line.

## Tables and Matrices

### Table

A flat grid of rows and columns showing exact values. No aggregation by default unless you add measures. Use when the audience needs precise numbers rather than visual patterns.

### Matrix

A table with grouping and hierarchy support — rows and columns can expand and collapse. Think of it as a pivot table. Put categories on rows, another category on columns, and a measure in the values. Good for cross-tabulating data (e.g., profit by country and product).

## Single-Value Visuals

### Card

Displays a single number — a grand total, count, average, or any measure. The simplest visual. Use for headline KPIs at the top of a report page.

### KPI

Similar to a card but includes a target value and a trend indicator. Shows whether a metric is on track. Requires a measure, a target, and a trend axis (usually a date).

### Gauge

A semicircular dial showing where a value falls within a range (minimum, maximum, target). Good for showing progress toward a goal.

## Maps

### Map (Bubble)

Plots data points on a geographic map with bubble sizes based on a measure. Power BI recognizes location fields (city, state, country) and geocodes them automatically.

### Filled Map (Choropleth)

Colors entire regions based on a measure value. Useful for showing density or intensity across geographic areas — e.g., darker shading for higher revenue states.

## Other

### Treemap

Nested rectangles where size represents a measure value. Good for showing hierarchical data and proportions at a glance — similar intent to a pie chart but handles more categories.

### Waterfall Chart

Shows how an initial value is increased or decreased by a series of intermediate values to arrive at a final total. Good for explaining what contributed to a change — e.g., how individual product profits add up to total profit.

### Funnel Chart

Shows values across stages of a process, narrowing as they progress. Common for sales pipelines, conversion funnels, or any sequential process where volume drops at each stage.

## Custom Visuals

Beyond the built-in types, Power BI has an AppSource marketplace with hundreds of additional visuals created by Microsoft and third-party developers. Access it from the "..." (ellipsis) at the bottom of the Visualizations pane → **Get more visuals**. Browse or search by name, click Add, and the visual appears as a new icon in the pane. Once imported, custom visuals work like any built-in visual — drag fields into them, format them, and they respond to slicers and cross-filtering. Examples include Gantt charts, word clouds, advanced calendar visuals, and specialized industry charts.