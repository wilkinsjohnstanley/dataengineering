# SQL Window Functions: Quick Demo

A short hands-on walkthrough. Run these in order.

---

## 1. Setup

Create a database and a simple `sales` table:

```sql
CREATE DATABASE IF NOT EXISTS demo;
USE demo;

CREATE TABLE sales (
  id INT PRIMARY KEY AUTO_INCREMENT,
  region VARCHAR(20),
  salesperson VARCHAR(50),
  sale_date DATE,
  amount DECIMAL(10,2)
);

INSERT INTO sales (region, salesperson, sale_date, amount) VALUES
  ('East',  'Alice',   '2024-01-05', 1200.00),
  ('East',  'Alice',   '2024-01-12',  800.00),
  ('East',  'Bob',     '2024-01-08', 1500.00),
  ('East',  'Bob',     '2024-01-20',  600.00),
  ('West',  'Carol',   '2024-01-03', 2000.00),
  ('West',  'Carol',   '2024-01-15',  900.00),
  ('West',  'Dan',     '2024-01-10', 1100.00),
  ('West',  'Dan',     '2024-01-22', 1300.00),
  ('North', 'Eve',     '2024-01-07', 1800.00),
  ('North', 'Eve',     '2024-01-18',  700.00),
  ('North', 'Frank',   '2024-01-11', 1000.00),
  ('North', 'Frank',   '2024-01-25', 1400.00);
```

Verify:
```sql
SELECT * FROM sales;
```

---

## 2. The Core Idea: Aggregate Without Collapsing Rows

Compare a `GROUP BY` to a window function.

```sql
-- GROUP BY: one row per region
SELECT region, SUM(amount) AS region_total
FROM sales
GROUP BY region;
```

```sql
-- Window function: every row, plus the region total alongside
SELECT salesperson, region, amount,
       SUM(amount) OVER (PARTITION BY region) AS region_total
FROM sales;
```

Same aggregate, but you keep all the detail rows.

---

## 3. Ranking: Top Sales per Region

```sql
SELECT salesperson, region, amount,
       RANK()       OVER (PARTITION BY region ORDER BY amount DESC) AS rnk,
       ROW_NUMBER() OVER (PARTITION BY region ORDER BY amount DESC) AS rn
FROM sales;
```

Notice how `RANK` handles ties (would skip numbers) vs `ROW_NUMBER` (always unique).

**Top 2 per region** (filter on the window function via subquery):
```sql
SELECT * FROM (
  SELECT salesperson, region, amount,
         ROW_NUMBER() OVER (PARTITION BY region ORDER BY amount DESC) AS rn
  FROM sales
) t
WHERE rn <= 2;
```

---

## 4. Running Totals

```sql
SELECT sale_date, amount,
       SUM(amount) OVER (ORDER BY sale_date) AS running_total
FROM sales;
```

Add `PARTITION BY` to get a running total *per region*:

```sql
SELECT region, sale_date, amount,
       SUM(amount) OVER (PARTITION BY region ORDER BY sale_date) AS region_running_total
FROM sales
ORDER BY region, sale_date;
```

---

## 5. LAG / LEAD: Compare to Previous Row

What was the previous sale, and how much did it change?

```sql
SELECT sale_date, amount,
       LAG(amount)  OVER (ORDER BY sale_date) AS prev_amount,
       amount - LAG(amount) OVER (ORDER BY sale_date) AS change_from_prev
FROM sales;
```

---

## 6. Moving Average (Frame Clause)

3-row moving average of sales:

```sql
SELECT sale_date, amount,
       AVG(amount) OVER (
         ORDER BY sale_date
         ROWS BETWEEN 2 PRECEDING AND CURRENT ROW
       ) AS moving_avg_3
FROM sales;
```

The frame clause (`ROWS BETWEEN ...`) defines which rows go into each calculation.

---

## 7. Percentage of Total

```sql
SELECT salesperson, region, amount,
       ROUND(amount * 100.0 / SUM(amount) OVER (), 2) AS pct_of_grand_total,
       ROUND(amount * 100.0 / SUM(amount) OVER (PARTITION BY region), 2) AS pct_of_region
FROM sales;
```

`OVER ()` with no args = window is the entire result set.

---

## 8. Cleanup

```sql
DROP DATABASE demo;
```