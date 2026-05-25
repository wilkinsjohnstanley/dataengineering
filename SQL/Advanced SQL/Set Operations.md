# Set Operations

Set operations combine the results of two or more `SELECT` statements into a single result set. They work on complete row sets — unlike joins, which combine columns from related rows, set operations stack rows vertically.

All set operations follow the same structural rules:

- Every `SELECT` in the operation must return the **same number of columns**.
- Corresponding columns must have **compatible data types** (they don't need to be identical — MySQL will perform implicit conversion where it can, but you'll get errors or unexpected results if the types are fundamentally incompatible).
- Column names in the result set come from the **first** `SELECT` statement.
- To apply `ORDER BY` or `LIMIT` to the final result, place them at the very end, after the last `SELECT`. If you need to order or limit an individual `SELECT` within the operation, wrap it in a subquery.

---

## UNION and UNION ALL

`UNION` combines the results of two queries and **removes duplicate rows** from the combined output. `UNION ALL` combines the results and **keeps all rows**, including duplicates.

```sql
-- UNION: returns distinct customers from both tables
SELECT customer_id, email FROM online_customers
UNION
SELECT customer_id, email FROM in_store_customers;

-- UNION ALL: returns all rows, duplicates included
SELECT customer_id, email FROM online_customers
UNION ALL
SELECT customer_id, email FROM in_store_customers;
```

`UNION` has to do extra work to identify and remove duplicates — internally it performs a sort or hashing step. If you know there won't be duplicates (or you don't care about them), `UNION ALL` is faster because it skips that step entirely. **Default to `UNION ALL` unless you specifically need deduplication.**

---

## INTERSECT

`INTERSECT` returns only the rows that appear in **both** result sets.

```sql
-- Customers who exist in both the online and in-store systems
SELECT customer_id, email FROM online_customers
INTERSECT
SELECT customer_id, email FROM in_store_customers;
```

This is equivalent to an inner join on all columns, but the syntax is cleaner when you're comparing full rows rather than joining on specific keys.

`INTERSECT` was added in **MySQL 8.0.31**. If you're on an older version, you'll need to use an inner join or `EXISTS` subquery instead.

---

## EXCEPT

`EXCEPT` returns rows from the first query that **do not appear** in the second query. Order matters — `A EXCEPT B` is not the same as `B EXCEPT A`.

```sql
-- Online customers who are NOT in the in-store system
SELECT customer_id, email FROM online_customers
EXCEPT
SELECT customer_id, email FROM in_store_customers;
```

Some databases use the keyword `MINUS` for this operation (notably Oracle). MySQL uses `EXCEPT` — there is no `MINUS` keyword.

Like `INTERSECT`, `EXCEPT` was added in **MySQL 8.0.31**.

---

## Combining Set Operations

You can chain multiple set operations together. They evaluate top-to-bottom by default, but you can use parentheses to control the order of evaluation.

```sql
-- All active users from any source, minus those who have been deactivated
(
    SELECT user_id, email FROM app_users
    UNION
    SELECT user_id, email FROM web_users
)
EXCEPT
SELECT user_id, email FROM deactivated_users;
```

---

## Practical Use Cases

**Merging data from multiple sources.** When the same type of data lives in different tables (regional databases, legacy vs. new systems), `UNION ALL` is the standard way to bring it together.

```sql
SELECT order_id, order_date, 'US' AS region FROM us_orders
UNION ALL
SELECT order_id, order_date, 'EU' AS region FROM eu_orders;
```

**Finding overlap or differences between datasets.** `INTERSECT` and `EXCEPT` are natural fits for data validation and reconciliation — comparing what's in one system against another.

```sql
-- Products in the catalog that have never been ordered
SELECT product_id FROM products
EXCEPT
SELECT DISTINCT product_id FROM order_items;
```

**Building reference sets for filtering.** Set operations can produce a clean list that you then use in a subquery or CTE for further analysis.

```sql
WITH all_active_users AS (
    SELECT user_id FROM premium_users
    UNION
    SELECT user_id FROM trial_users
)
SELECT u.user_id, u.name, u.signup_date
FROM users u
JOIN all_active_users a ON u.user_id = a.user_id;
```
