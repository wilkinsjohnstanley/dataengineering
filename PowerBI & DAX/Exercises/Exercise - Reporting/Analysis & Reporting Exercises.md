# Power BI Reporting Exercises

## Overview

These exercises use the data model built during the ETL exercises. The goal is to explore the financial sample data by choosing appropriate visuals to answer business questions.

---

## Exercise 1 — Identify Substitute Products

**Objective:** Determine which products may be substitutes for each other. Substitute products show inverse sales patterns — when sales of one go up, sales of another go down. For example, if grape jam sales drop while strawberry jam sales rise over the same period, they may be substitutes competing for the same customers.

### Steps

1. Add a **Line Chart** to the canvas.
2. Drag `Date` to the X-axis.
3. Drag `Gross Sales` to the Y-axis.
4. Drag `Product` to the Legend.
5. Look for products whose lines move in opposite directions — these may be substitutes.

---

## Exercise 2 — Find the Optimal Discount Level per Product

**Objective:** Determine which discount level produces the best results for each product.

### Steps

1. Add a **Scatter Plot** or **Line Chart** to the canvas.
2. Drag `Discount Band` to the X-axis.
3. Drag `Gross Sales` or `Projected Profits` to the Y-axis.
4. Drag `Product` to the Legend.
5. Note: the discount levels may not be in a logical order (e.g., High, Low, Medium, None instead of None, Low, Medium, High). To fix this, create a sort-order column in Power Query using a conditional column that maps each band to a number, then use Column Tools → Sort by Column in the model.

---

## Exercise 3 — Most and Least Profitable Countries

**Objective:** Identify which countries contribute the most and least to overall profit.

### Steps

1. Add a **Pie Chart** to the canvas.
2. Drag `CountryCode` to the Legend.
3. Drag `Projected Profits` to the Values.
4. Hover over slices to see each country's share of total profit.

---

## Exercise 4 — Most and Least Profitable Products

**Objective:** Identify which products contribute the most and least to overall profit.

### Steps

1. Add a **Pie Chart** to the canvas.
2. Drag `Product` to the Legend.
3. Drag `Projected Profits` to the Values.
4. Hover over slices to see each product's share of total profit.

---

## Exercise 5 — Segment Profitability

**Objective:** Determine which business segments are the most and least profitable, and how products perform within each segment.

### Steps

1. Add a **Clustered Bar Chart** to the canvas.
2. Drag `Segment` to the Y-axis.
3. Drag `Net Total Sales Dollars` to the X-axis.
4. To see product breakdown within each segment, drag `Product` to the Legend.