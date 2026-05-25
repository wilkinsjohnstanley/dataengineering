# SQL Window Functions: Deep Dive

Window functions perform calculations across a set of rows *related to the current row*, without collapsing them into a single output row (unlike `GROUP BY`).

---

## The Core Idea

A regular aggregate (`SUM`, `AVG`, `COUNT`) with `GROUP BY` produces *one row per group*. A window function produces *one row per input row*, with the aggregate calculated over a "window" of related rows.

```sql
-- GROUP BY: one row per department
SELECT department, AVG(salary) FROM employees GROUP BY department;

-- Window function: every employee row, plus their dept's avg
SELECT name, department, salary,
       AVG(salary) OVER (PARTITION BY department) AS dept_avg
FROM employees;
```

You keep all the detail rows *and* get the aggregate alongside.

---

## Anatomy of the OVER() Clause

```sql
function() OVER (
  PARTITION BY <columns>     -- groups rows into windows
  ORDER BY <columns>         -- orders rows within each window
  <frame_clause>             -- defines which rows in the window to include
)
```

All three are optional. `OVER ()` with nothing inside treats the entire result set as a single window.

---

## PARTITION BY

Splits rows into independent groups. The function resets for each partition. Similar to `GROUP BY` but doesn't collapse rows.

```sql
SELECT name, department, salary,
       RANK() OVER (PARTITION BY department ORDER BY salary DESC) AS dept_rank
FROM employees;
```

Each department gets its own ranking starting from 1.

**No PARTITION BY** = the whole result set is one window.

---

## ORDER BY (inside OVER)

Defines the order of rows *within* the partition. Critical for:
- Ranking functions (must know what "first" means)
- Running totals / cumulative calculations
- `LAG` / `LEAD` (which row is "previous"?)

```sql
SELECT order_date, amount,
       SUM(amount) OVER (ORDER BY order_date) AS running_total
FROM orders;
```

**Important**: `ORDER BY` inside `OVER()` is *different* from the query's outer `ORDER BY`. The outer one sorts your final output; the inner one defines window semantics.

---

## Frame Clause (the part most people skip)

Defines *which rows within the partition* are included in the calculation, relative to the current row.

```sql
ROWS BETWEEN <start> AND <end>
RANGE BETWEEN <start> AND <end>
```

Bounds:
- `UNBOUNDED PRECEDING` — from the start of the partition
- `N PRECEDING` — N rows before current
- `CURRENT ROW`
- `N FOLLOWING` — N rows after current
- `UNBOUNDED FOLLOWING` — to the end of the partition

**Default frame** (this trips people up):
- With `ORDER BY`: `RANGE BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW` (running total)
- Without `ORDER BY`: entire partition

```sql
-- 3-day moving average
SELECT order_date, amount,
       AVG(amount) OVER (
         ORDER BY order_date
         ROWS BETWEEN 2 PRECEDING AND CURRENT ROW
       ) AS moving_avg_3d
FROM orders;
```

**ROWS vs RANGE**:
- `ROWS` counts physical rows. `2 PRECEDING` = exactly 2 rows back.
- `RANGE` works on values of the `ORDER BY` column. `RANGE BETWEEN INTERVAL '7' DAY PRECEDING AND CURRENT ROW` covers actual time spans, handles gaps and ties correctly.

---

## Categories of Window Functions

### 1. Aggregate Window Functions
Standard aggregates used as window functions: `SUM`, `AVG`, `COUNT`, `MIN`, `MAX`.

```sql
SELECT name, salary,
       SUM(salary) OVER () AS company_total,
       salary * 100.0 / SUM(salary) OVER () AS pct_of_total
FROM employees;
```

### 2. Ranking Functions

| Function | Behavior |
|---|---|
| `ROW_NUMBER()` | Unique sequential number. Ties broken arbitrarily. |
| `RANK()` | Ties get same rank, leaves gaps (1, 2, 2, 4). |
| `DENSE_RANK()` | Ties get same rank, no gaps (1, 2, 2, 3). |
| `NTILE(n)` | Buckets rows into `n` roughly equal groups. |

```sql
SELECT name, score,
       ROW_NUMBER() OVER (ORDER BY score DESC) AS rn,
       RANK()       OVER (ORDER BY score DESC) AS rnk,
       DENSE_RANK() OVER (ORDER BY score DESC) AS dense,
       NTILE(4)     OVER (ORDER BY score DESC) AS quartile
FROM test_results;
```

**When to use which**:
- `ROW_NUMBER`: deduplication, "give me the latest row per group"
- `RANK`: standings where ties should share a rank
- `DENSE_RANK`: same, but you don't want skipped ranks
- `NTILE`: percentile buckets, quartiles, etc.

### 3. Value Functions (Offset)

`LAG(col, offset, default)` — value from a previous row.
`LEAD(col, offset, default)` — value from a following row.

```sql
SELECT order_date, amount,
       LAG(amount, 1) OVER (ORDER BY order_date) AS prev_amount,
       amount - LAG(amount, 1) OVER (ORDER BY order_date) AS change
FROM daily_sales;
```

`FIRST_VALUE(col)` / `LAST_VALUE(col)` — first/last value in the frame.
`NTH_VALUE(col, n)` — nth value in the frame.

**Gotcha with `LAST_VALUE`**: the default frame stops at `CURRENT ROW`, so `LAST_VALUE` returns the current row's value. Almost always you want:
```sql
LAST_VALUE(col) OVER (
  ORDER BY x
  ROWS BETWEEN UNBOUNDED PRECEDING AND UNBOUNDED FOLLOWING
)
```

### 4. Distribution Functions

- `PERCENT_RANK()` — relative rank, 0 to 1.
- `CUME_DIST()` — cumulative distribution (fraction of rows ≤ current).

Less commonly needed but useful for stats work.

---

## Common Patterns

### Top N per Group
```sql
SELECT * FROM (
  SELECT name, department, salary,
         ROW_NUMBER() OVER (PARTITION BY department ORDER BY salary DESC) AS rn
  FROM employees
) t
WHERE rn <= 3;
```

### Running Total
```sql
SELECT order_date, amount,
       SUM(amount) OVER (ORDER BY order_date) AS running_total
FROM orders;
```

### Period-Over-Period Comparison
```sql
SELECT month, revenue,
       LAG(revenue, 12) OVER (ORDER BY month) AS revenue_yoy,
       revenue - LAG(revenue, 12) OVER (ORDER BY month) AS yoy_change
FROM monthly_revenue;
```

### Gaps and Islands (consecutive sequences)
```sql
SELECT user_id, login_date,
       login_date - ROW_NUMBER() OVER (PARTITION BY user_id ORDER BY login_date) * INTERVAL '1 day' AS streak_group
FROM logins;
-- Rows with the same streak_group are part of the same consecutive streak
```

### Deduplication (keep latest per key)
```sql
SELECT * FROM (
  SELECT *, ROW_NUMBER() OVER (PARTITION BY user_id ORDER BY updated_at DESC) AS rn
  FROM user_events
) t
WHERE rn = 1;
```

---

## Query Execution Order (Why This Matters)

Window functions are evaluated *after* `WHERE`, `GROUP BY`, and `HAVING`, but *before* `ORDER BY` and `LIMIT`.

```
FROM → WHERE → GROUP BY → HAVING → SELECT (window funcs here) → ORDER BY → LIMIT
```

Consequences:
- You **cannot** filter on a window function in `WHERE`. Wrap in a subquery or CTE.
- Window functions see rows *after* `WHERE` filtering. Filter first, rank second.
- Cannot use a window function inside an aggregate, or vice versa, in the same level.

```sql
-- WRONG: window function can't appear in WHERE
SELECT name, ROW_NUMBER() OVER (ORDER BY salary DESC) AS rn
FROM employees
WHERE rn <= 10;

-- RIGHT: use a CTE or subquery
WITH ranked AS (
  SELECT name, ROW_NUMBER() OVER (ORDER BY salary DESC) AS rn
  FROM employees
)
SELECT * FROM ranked WHERE rn <= 10;
```

---

## Named Windows (WINDOW Clause)

If you're using the same window spec multiple times, name it:

```sql
SELECT name, salary,
       RANK() OVER w AS rnk,
       AVG(salary) OVER w AS dept_avg,
       SUM(salary) OVER w AS dept_total
FROM employees
WINDOW w AS (PARTITION BY department ORDER BY salary DESC);
```

Cleaner and avoids inconsistencies.

---

## Performance Notes

- Window functions require sorting within each partition. Large partitions = expensive.
- `PARTITION BY` on an indexed column is much faster than on a computed expression.
- Multiple window functions sharing the same `OVER()` spec are computed in one pass — use named windows or identical specs.
- Avoid window functions on the entire dataset when you only need a few rows; filter first in a CTE.

---

## Window Functions vs GROUP BY: When to Use Which

| Need | Use |
|---|---|
| One row per group, just the aggregate | `GROUP BY` |
| Every row + the group's aggregate alongside | Window function |
| Top N per group | Window function (`ROW_NUMBER`) |
| Running totals, moving averages | Window function |
| Compare row to previous/next row | Window function (`LAG`/`LEAD`) |
| Simple total/average across all rows | Either, but `GROUP BY` is cheaper |

---

## Dialect Notes

Window functions are SQL standard and supported in: PostgreSQL, SQL Server, Oracle, MySQL 8+, BigQuery, Snowflake, Redshift, Spark SQL, Hive.

Minor variations:
- `QUALIFY` clause (Snowflake, BigQuery, Teradata) lets you filter on window functions directly without a CTE: `SELECT ... QUALIFY ROW_NUMBER() OVER (...) = 1`.
- Frame clause syntax (`RANGE` with intervals) varies — check your engine's docs.
- MySQL only added window functions in 8.0. Older versions need self-joins or variables.