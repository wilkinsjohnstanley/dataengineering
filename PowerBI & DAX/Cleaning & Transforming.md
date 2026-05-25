# Power BI — ETL Notes

## Cleaning — Fixing Problems in the Data

Cleaning makes the data accurate, consistent, and trustworthy before it enters the model. Everything here happens in the Power Query Editor.

### Fix data types first

Power BI guesses types on import and often gets them wrong — dates read as text, numbers read as text, zip codes losing leading zeros. Check the type icon to the left of each column header and correct as needed. Wrong types cause DAX calculations to break silently or produce wrong results. Note: data type and display format are separate things. The type controls storage and calculation behavior and is set in Power Query. The display format (e.g., showing a date as YYYY-MM-DD) is configured later in Report view.

### Replace errors after type changes

Changing a column's type can turn invalid values into errors — for example, a currency column containing `$-` instead of a number will error when converted to Fixed Decimal. Right-click the column → Replace Errors → enter a fallback value (e.g., `0`). Be aware of operation order: sometimes you need to clean the problematic values *before* changing the type, not after. If Replace Errors doesn't catch the issue, undo the type change, fix the values while the column is still text, then re-apply the type.

### Remove blank and duplicate rows

Home tab → Remove Rows → Remove Blank Rows. For duplicates, select the relevant columns, right-click → Remove Duplicates. Note: removing duplicates across all columns is different from removing duplicates on a single key column.

### Trim and clean text

Transform tab → Format → Trim (removes leading/trailing spaces) and Clean (removes non-printable characters). Invisible whitespace causes values like "USA" and "USA " to look identical but fail to match in filters or relationships.

### Standardize inconsistent values

The same thing spelled different ways — "United States", "US", "USA" — in the same column. Use Replace Values (right-click column → Replace Values) to unify them. For more complex cases, use a conditional column or merge with a lookup table.

### Handle nulls

Right-click a column → Replace Values → replace `null` with whatever makes sense: 0 for numeric fields, "Unknown" for categories, or filter the rows out entirely.

### Remove unnecessary columns

Right-click → Remove Columns. Every column kept costs memory and clutters the model. If it won't be used in a report or calculation, drop it here.

### Promote headers

Sometimes the first row of data contains the column names. Home tab → Use First Row as Headers. Power BI often catches this automatically, but not always.

**Common pitfalls:**

- The "Changed Type" auto-step Power BI adds on import — always verify it got the types right
- Columns that look numeric but contain stray text values — one bad row makes the whole column text
- Date columns in ambiguous formats (is 01/02/2024 January 2nd or February 1st?)
- Leading zeros on codes and IDs (zip codes, product codes) get stripped if the column is typed as a number

---

## Transforming — Reshaping the Data's Structure

Transformation changes the shape and organization of the data so it fits the model you need. Cleaning fixes errors; transformation changes structure. Also happens in Power Query.

### Split columns

A "Full Name" column → split into "First Name" and "Last Name." Right-click the column → Split Column → By Delimiter (space, comma, etc.) or By Number of Characters. Common with names, addresses, and date-time fields.

### Merge columns

The reverse — combine "First Name" and "Last Name" into "Full Name." Select both columns → Transform tab → Merge Columns → pick a separator.

### Pivot and Unpivot

This is the one that confuses students the most.

- **Unpivot**: you have months as separate columns (Jan, Feb, Mar) and need them as rows in a single "Month" column with a "Value" column. Select the columns → Transform tab → Unpivot Columns. This is extremely common when working with spreadsheets that were designed for humans to read rather than for analysis.
- **Pivot**: the reverse — turn row values into column headers. Less common but useful when the source data is too normalized.

Example: a spreadsheet has columns for Q1, Q2, Q3, Q4 revenue. For Power BI you want a "Quarter" column and a "Revenue" column. Select Q1–Q4 → Unpivot.

Another common case: a reference or lookup table where values are laid out horizontally (e.g., country names as column headers with codes in a single row). This needs to be unpivoted into two columns (Country, Code) before it can be used as a lookup table for merging.

### Merge queries (JOIN)

Combine two tables based on a shared key. Home tab → Merge Queries. Pick the key columns from each table, choose the join type (Left Outer, Inner, Full Outer, etc.). This is exactly like a SQL JOIN and students with SQL background will get it immediately.

### Append queries (UNION)

Stack two tables with the same structure on top of each other. Home tab → Append Queries. Useful when you have the same data split across multiple files (January.csv, February.csv, etc.).

### Group By

Aggregate rows before they hit the model. Transform tab → Group By. Example: raw data has one row per transaction, but you want one row per customer with total spend. Choose the column to group on, then pick your aggregation (sum, count, average, etc.). However, in most cases you're better off keeping the detail rows and aggregating with DAX measures instead — this lets visuals re-aggregate on the fly based on filter context. Group By in Power Query is mainly useful when the dataset is so large you need to reduce it before loading.

### Add custom columns

Add Column tab → Custom Column. Write a formula using the M language to create a new column based on existing ones. Example: a "Profit Margin" column calculated from Revenue and Cost columns. Also useful for conditional logic — the equivalent of an IF statement.

### Conditional columns

Add Column tab → Conditional Column. A UI-friendly way to create if/then/else logic without writing M code. Example: if Region is "North" or "South" then "Domestic", otherwise "International."

**Common pitfalls:**

- Unpivot is the answer almost every time a spreadsheet has repeated columns that should be rows — train students to recognize this pattern
- Merge queries can multiply rows if the join key isn't unique on one side — always check row counts before and after
- The order of Applied Steps matters — renaming a column after a step that references the old name will break the query
- "Close & Apply" is the exit door — nothing reaches the model until you click it