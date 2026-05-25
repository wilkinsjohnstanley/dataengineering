# Transform with Power Query Editor

## Overview

These exercises cover the Transform step of the ETL (Extract, Transform, Load) process in Power BI. All work happens in the Power Query Editor — the staging area where data is cleaned and reshaped before it enters the model. Nothing here affects the original data source, and nothing reaches the model until you click Close & Apply.

We start by loading data from two sources, then work through a series of common transformation patterns:

- **Unpivoting** — reshaping horizontally-laid-out data into a vertical format suitable for analysis
- **Merging queries** — joining two tables on a shared key (equivalent of a SQL LEFT JOIN)
- **Fixing data types** — correcting auto-detected types to ensure accurate calculations downstream
- **Replacing errors** — handling values that fail type conversion
- **Creating custom columns** — deriving new values using M formulas, including constructing dates from components
- **Splitting columns** — breaking combined values apart by delimiter
- **Chaining calculated columns** — building new columns that reference other custom columns
- **Conditional columns** — categorizing rows using if/then logic
- **Group By** — aggregating rows by one or more columns
- **Removing columns** — cleaning up the model by dropping columns that have been replaced or aren't needed

---

## Exercise 0 — Load the Financial Sample Data

**Objective:** Connect to the data source and open it in Power Query for cleaning and transformation.

**Files needed:** Financial Sample.csv

### Steps

1. Open Power BI Desktop. Get Data → Text/CSV → select Financial Sample.csv.
2. In the Navigator preview, click **Transform Data** to open the Power Query Editor.

---

## Exercise 1 — Load and Unpivot the Country Code Lookup

**Objective:** Load a reference spreadsheet and reshape it from a horizontal layout into a usable two-column lookup table.

**Files needed:** country-code-lookup.xlsx

### Steps

1. In Power Query, load a second data source: Home → New Source → Excel → select country-code-lookup.xlsx. Select the sheet and click OK.
2. Home tab → **Use First Row as Headers** to promote the country names to column headers.
3. Remove the `String` column — right-click → Remove Columns.
4. Select all remaining columns → Transform tab → **Unpivot Columns**.
5. Rename `Attribute` to `Country` and `Value` to `CountryCode`.

---

## Exercise 2 — Standardize Country Names Using the Lookup Table

**Objective:** Replace full country names with standardized ISO country codes by merging the lookup table from Exercise 1.

### Steps

1. Click the dropdown on the Country column. Note the distinct country names — these are the values you'll be matching against.
2. Home → Merge Queries. Select the Country column from the financials table. Select the Country column from the lookup query. Choose **Left Outer Join**.
3. A new column appears with "Table" in every row. Click the expand icon (double-arrow) on the column header. Check only CountryCode. Click OK.
4. Verify the results: click the dropdown on the new CountryCode column and check whether any null values appear. If they do, it means a country name in the data didn't match the lookup — go back and fix the lookup table.
5. Remove the original Country column if no longer needed. Right-click → Remove Columns.

---

## Exercise 3 — Fix Data Types

**Objective:** Verify and correct data types on columns before loading into the model.

### Steps — Currency Columns

1. In Power Query, find the `Manufacturing Price`, `Sale Price`, `Gross Sales`, and  `Discounts` columns.
2. Click the type icon (e.g., "ABC" or "1.2") to the left of each column header. Check what Power BI auto-assigned — it may show as Decimal Number or Text rather than Currency.
3. Click the type icon → select `fixed decimal number`. This is the data type for currency, do this for all 4 columns.
4. Verify: the column header icon should show a dollar sign. Some of the columns may now have errors, that's okay.

---

## Exercise 4 — Handle Error Values in the Discounts Column

**Objective:** Identify and replace error values caused by non-numeric data that failed a type conversion.

The `Discounts` column contains some cells with `$-` instead of a numeric value. After changing the column type to Fixed Decimal Number (Currency), these cells became errors.

### Steps

1. In Power Query, find the `Discounts` column. Note the cells displaying **Error**.
2. Right-click the column header → **Replace Errors** → enter `0`.
3. Verify: scroll through the column or filter for errors to confirm none remain.

---


## Exercise 5 — Create a Date Column from Components

**Objective:** Combine separate year and month columns into a single Date column using a custom column formula.

The original `Date` column has been removed. The dataset still has `Year` and `Month Number` columns. Since there is no day column, assume the 1st of each month.

### Steps

1. In Power Query, go to Add Column tab → **Custom Column**.
2. Name the new column `Date`.
3. Enter the following M formula:
   ```
   #date([Year], [Month Number], 1)
   ```
   This creates a date value from the year, month, and a hardcoded day of 1.
4. Click OK. The new column will appear with "Date" type values.
5. Verify the type icon shows as **Date**. If not, click it and set it to Date.
6. Optionally, remove the `Year` and `Month Number` columns if they're no longer needed — the date column now contains that information.

---



## Exercise 6 — Split a Combined Column by Delimiter

**Objective:** Separate a single column containing two values joined by a delimiter into individual columns.

The `Product-Discount` column contains a product name and a discount band combined with a hyphen (e.g., `Paseo-High`).

### Steps

1. In Power Query, find the `Product-Discount` column.
2. Right-click the column header → **Split Column** → **By Delimiter**.
3. Select or enter `-` as the delimiter. Choose **At each occurrence**.
4. Click OK. Two new columns will be created in place of the original.
5. Rename the new columns to `Product` and `Discount Band` by double-clicking each column header.
6. Verify the values look correct — check for any leading or trailing whitespace introduced by the split. If present, select the column → Transform tab → Format → **Trim**.

---

## Exercise 7 — Create Calculated Columns (Net Sale Price and Unit Margin)

**Objective:** Use custom columns to derive new values from existing columns, building calculations in sequence.

### Steps

1. In Power Query, go to Add Column tab → **Custom Column**.
2. Name the new column `Net Sale Price`.
3. Enter the formula:
   ```
   [Sale Price] - [Manufacturing Price]
   ```
4. Click OK. Verify the new column contains reasonable values.
5. Set the type to **Currency** (Fixed Decimal Number).
6. Add another custom column: Add Column tab → **Custom Column**.
7. Name it `Unit Margin`.
8. Enter the formula:
   ```
   [Net Sale Price] * [Units Sold]
   ```
9. Click OK. Set the type to **Currency**.
10. Verify the results — spot check a few rows by doing the math manually.

---
## Exercise 8 — Add a Conditional Column

**Objective:** Create a new column that categorizes rows based on a condition, using the Conditional Column UI.

### Prerequisite

This exercise assumes the `Product-Discount` column has already been split on the hyphen, producing a `Discount Band` column with values `None`, `Low`, `Medium`, and `High`.

### Steps

1. In Power Query, go to Add Column tab → **Conditional Column**.
2. Name the new column `Discount Tier`.
3. Set the conditions (click "Add Clause" to add more rows):
   - If `Discount Band` equals `None` then `No Discount`
   - Else if `Discount Band` equals `Low` then `Light Promo`
   - Else if `Discount Band` equals `Medium` then `Standard Promo`
   - Else `Deep Discount`
4. Click OK.
5. Verify by filtering the `Discount Band` column to each value — check that the new `Discount Tier` column shows the expected label.
---


## Exercise 9 — Remove Unnecessary Columns

**Objective:** Clean up the model by removing columns that have been replaced by new ones created in earlier exercises.

### Steps

1. Select the following columns: `Country`, `Month Number`, and `Year`. (Click the first, then Ctrl+click the others.)
2. Right-click → **Remove Columns**.
3. Confirm the step appears in Applied Steps on the right.

These columns are safe to remove because their data now lives in columns created during earlier exercises — `CountryCode` replaced `Country`, and `Date` replaced `Month Number` and `Year`.

---
## Optional: Aggregation in the Transform

This is an optional example. You probably don't want to actually keep this one, but feel free to try it out. In this exercise, we summarize data by grouping on a column and applying an aggregate function.

This exercise will significantly alter the dataset, and we will lose a lot of info. Maybe we want to keep that info and do the aggregation later, after we're done here transforming.

### Prerequisite

This exercise assumes the `Discount Tier` column from Exercise 8 exists.

### Steps

1. In Power Query, go to Transform tab → **Group By**.
2. Select **Basic** (we're only grouping by one column).
3. Set "Group By" to `Discount Tier`.
4. Under "New column name", enter `Total Gross Sales`. Set the Operation to **Sum** and the Column to `Gross Sales`.
5. Click OK. The result is one row per discount tier with the summed gross sales.
6. Verify: the table now has only four rows — one for each tier (`No Discount`, `Light Promo`, `Standard Promo`, `Deep Discount`) — each showing the total gross sales for that tier.
7. Now undo all that by removing the last step in the `Applied Steps`. We don't actually want to truncate our dataset like this.
7. Now undo all that by removing the last step in the `Applied Steps`. We don't actually want to truncate our dataset like this.
---

## Close & Apply
 - Finally, go back to the `Home` tab and click `Close & Apply`

Power BI runs every step in your Applied Steps list against the source data, loads the final result into its in-memory model, and switches to Report view. From this point on, your data lives in the model — Power Query's job is done unless you go back to edit the steps or refresh the data. The ETL phase is complete.
