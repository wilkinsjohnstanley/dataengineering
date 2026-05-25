# Power Query Editor

The Power Query Editor is where the **Transform** step of ETL happens in Power BI. You open it by clicking **Transform Data** after connecting to a source. Everything you do here shapes the data before it loads into the model.

## Applied Steps

The right-hand pane tracks every operation you perform as a named step. This is the single most important thing to understand about Power Query — it's a recorded sequence of transformations, not a one-time edit.

- Steps execute top to bottom, in order
- Click any step to see the data at that point in the pipeline
- You can rename, reorder, delete, or insert steps
- Nothing here touches your original source data

## Common Operations

### Remove Columns

Right-click a column header → **Remove Columns**. Get rid of anything you don't need. Less data = faster model.

### Filter Rows

Click the dropdown arrow on a column header. Uncheck values, set conditions (greater than, contains, etc.). This is how you exclude bad or irrelevant data.

### Change Data Types

Click the type icon to the left of a column name (ABC, 1.2, calendar icon, etc.) and pick the correct type. Power Query sometimes guesses wrong. Getting types right here prevents problems downstream in DAX.

### Rename Columns

Double-click a column header to rename it. Use clear, readable names — these are what show up in your report visuals.

### Split Columns

Right-click a column → **Split Column** → by delimiter or by number of characters. Useful when a single column contains combined values (e.g., "City, State").

### Merge Queries

Home tab → **Merge Queries**. This is a JOIN — combine two tables on a matching column. You pick the join type (left outer, inner, full outer, etc.) just like SQL.

### Append Queries

Home tab → **Append Queries**. This is a UNION — stack rows from two or more tables that share the same structure.

### Add Custom Column

Add Column tab → **Custom Column**. Write a formula using the M language to create a new column based on existing ones.

## Refresh — Why Steps Matter

Applied Steps aren't a one-time operation — they're a **recipe** that replays every time you refresh. When you click **Refresh** in Power BI (or a scheduled refresh runs in the Service):

1. Power BI goes back to the original source and extracts the data fresh
2. Every Applied Step runs in order against that new data
3. The cleaned result replaces what's currently in the model

This is why Power Query is non-destructive. It never modifies the source — it stores the instructions and replays them. If your source gets updated with new rows next week, you just refresh and all your transformations happen again automatically.

This also means your steps need to be **resilient**. If you hard-code a filter for a specific value that might not exist in future data, or reference a column that could get renamed at the source, your refresh will break. Write steps that work against the shape of the data, not just today's snapshot.

## Close & Apply

When you're done transforming, click **Close & Apply** on the Home tab. This executes all your steps and loads the result into the Power BI data model. You're now in the **Load** phase of ETL and ready to build relationships and measures.
