# Window Functions

Window functions perform calculations across a set of rows that are related to the current row — without collapsing those rows into a single output like `GROUP BY` does. This is the key distinction: with `GROUP BY`, you get one row per group. With a window function, every row in the original result set is preserved, and each row gets an additional computed value based on its "window" of related rows.

---

## The OVER() Clause

Every window function includes an `OVER()` clause that defines the window — which rows the function should consider when computing its result for the current row.

```sql
-- Total salary across the entire table, attached to every row
SELECT employee_id, department, salary,
       SUM(salary) OVER() AS total_salary
FROM employees;
```

An empty `OVER()` means "the entire result set is the window." We can narrow the window with `PARTITION BY` and control the order with `ORDER BY`.

### PARTITION BY

`PARTITION BY` divides the result set into groups (partitions). The window function resets and recalculates independently for each partition.

```sql
-- Total salary per department, attached to every row
SELECT employee_id, department, salary,
       SUM(salary) OVER(PARTITION BY department) AS dept_total
FROM employees;
```

### ORDER BY

`ORDER BY` within `OVER()` defines the order of rows inside each partition. For aggregate window functions, adding `ORDER BY` also changes the default behavior — it turns the function into a **running calculation** (more on frame specifications below).

```sql
-- Running total of salary within each department, ordered by hire date
SELECT employee_id, department, salary, hire_date,
       SUM(salary) OVER(PARTITION BY department ORDER BY hire_date) AS running_total
FROM employees;
```

---

## Ranking Functions

Ranking functions assign a position to each row within its partition based on the `ORDER BY` expression.

**`ROW_NUMBER()`** assigns a unique sequential integer to each row. Ties get arbitrary but deterministic ordering.

```sql
SELECT employee_id, department, salary,
       ROW_NUMBER() OVER(PARTITION BY department ORDER BY salary DESC) AS row_num
FROM employees;
```

**`RANK()`** assigns the same rank to tied values and leaves gaps. If two employees tie for rank 1, the next employee gets rank 3.

**`DENSE_RANK()`** assigns the same rank to tied values but does **not** leave gaps. If two employees tie for rank 1, the next employee gets rank 2.

```sql
SELECT employee_id, department, salary,
       RANK()       OVER(PARTITION BY department ORDER BY salary DESC) AS rank_val,
       DENSE_RANK() OVER(PARTITION BY department ORDER BY salary DESC) AS dense_rank_val
FROM employees;
```

| salary | RANK() | DENSE_RANK() |
|--------|--------|--------------|
| 90000  | 1      | 1            |
| 90000  | 1      | 1            |
| 80000  | 3      | 2            |
| 70000  | 4      | 3            |

**`NTILE(n)`** divides the partition into `n` roughly equal groups and assigns each row a group number from 1 to n. Useful for creating quartiles, deciles, or percentile buckets.

```sql
-- Divide employees into 4 salary quartiles per department
SELECT employee_id, department, salary,
       NTILE(4) OVER(PARTITION BY department ORDER BY salary) AS quartile
FROM employees;
```

---

## Aggregate Window Functions

Standard aggregate functions (`SUM`, `AVG`, `COUNT`, `MIN`, `MAX`) can be used as window functions by adding an `OVER()` clause. This lets you see both the detail row and an aggregate in the same result.

```sql
SELECT employee_id, department, salary,
       AVG(salary) OVER(PARTITION BY department) AS dept_avg,
       salary - AVG(salary) OVER(PARTITION BY department) AS diff_from_avg
FROM employees;
```

When `ORDER BY` is included inside `OVER()`, the aggregate becomes cumulative — it computes from the start of the partition up through the current row (by default).

---

## Value Functions

Value functions let you access data from other rows relative to the current row without a self-join.

**`LAG(column, offset, default)`** returns the value from a row that is `offset` rows **before** the current row. `LEAD(column, offset, default)` does the same but looks **ahead**. The offset defaults to 1; the default value (returned when there's no row at that offset) defaults to `NULL`.

```sql
-- Compare each month's revenue to the previous month
SELECT month, revenue,
       LAG(revenue, 1) OVER(ORDER BY month) AS prev_month,
       revenue - LAG(revenue, 1) OVER(ORDER BY month) AS month_over_month
FROM monthly_revenue;
```

**`FIRST_VALUE(column)`** returns the value from the first row in the window frame. **`LAST_VALUE(column)`** returns the value from the last row in the window frame.

```sql
-- Each employee's salary compared to the highest in their department
SELECT employee_id, department, salary,
       FIRST_VALUE(salary) OVER(
           PARTITION BY department ORDER BY salary DESC
       ) AS highest_in_dept
FROM employees;
```

**Gotcha with `LAST_VALUE`:** The default frame when `ORDER BY` is specified is `ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW`. This means `LAST_VALUE` will just return the current row's value — not the actual last row in the partition. To get the true last value, you need to explicitly extend the frame:

```sql
LAST_VALUE(salary) OVER(
    PARTITION BY department ORDER BY salary DESC
    ROWS BETWEEN UNBOUNDED PRECEDING AND UNBOUNDED FOLLOWING
) AS lowest_in_dept
```

---

## Frame Specifications

The **frame** defines exactly which rows within the partition the window function considers for each row. Frames are specified with `ROWS BETWEEN` or `RANGE BETWEEN`.

### ROWS BETWEEN

`ROWS BETWEEN` defines the frame in terms of physical row positions relative to the current row.

```
ROWS BETWEEN <start> AND <end>
```

Where start and end can be:

- `UNBOUNDED PRECEDING` — the first row of the partition
- `n PRECEDING` — n rows before the current row
- `CURRENT ROW` — the current row
- `n FOLLOWING` — n rows after the current row
- `UNBOUNDED FOLLOWING` — the last row of the partition

```sql
-- 3-month moving average
SELECT month, revenue,
       AVG(revenue) OVER(
           ORDER BY month
           ROWS BETWEEN 2 PRECEDING AND CURRENT ROW
       ) AS moving_avg_3m
FROM monthly_revenue;
```

### RANGE BETWEEN

`RANGE BETWEEN` defines the frame based on the **values** of the `ORDER BY` expression rather than physical row positions. Rows with the same value in the `ORDER BY` column are treated as peers and included together.

The practical difference: if two rows have the same date, `ROWS BETWEEN` treats them as separate rows at distinct positions, while `RANGE BETWEEN` treats them as a single group.

### Default Frame Behavior

When you specify `ORDER BY` inside `OVER()` but don't explicitly define a frame, MySQL defaults to:

```
RANGE BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
```

This is why `SUM() OVER(ORDER BY date)` gives you a running total — it sums from the start of the partition through the current row (and its peers). Understanding this default is important because it catches people off guard, especially with `LAST_VALUE` as noted above.

---

## Practical Patterns

**Running total:**

```sql
SUM(amount) OVER(ORDER BY transaction_date) AS running_total
```

**Moving average:**

```sql
AVG(amount) OVER(
    ORDER BY transaction_date
    ROWS BETWEEN 6 PRECEDING AND CURRENT ROW
) AS moving_avg_7day
```

**Top-N per group (using a subquery or CTE):**

```sql
WITH ranked AS (
    SELECT *, ROW_NUMBER() OVER(PARTITION BY department ORDER BY salary DESC) AS rn
    FROM employees
)
SELECT * FROM ranked WHERE rn <= 3;
```

**Percent of total:**

```sql
SELECT department, revenue,
       revenue * 100.0 / SUM(revenue) OVER() AS pct_of_total
FROM department_revenue;
```

**Year-over-year comparison:**

```sql
SELECT year, quarter, revenue,
       LAG(revenue, 4) OVER(ORDER BY year, quarter) AS same_quarter_last_year
FROM quarterly_revenue;
```
