# CTEs (Common Table Expressions)

A **Common Table Expression** (CTE) is a named, temporary result set that exists only for the duration of a single query. Think of it as giving a name to a subquery so you can reference it like a table — and more importantly, so you can break a complex query into logical, readable steps.

---

## Basic Syntax

A CTE is defined with the `WITH` keyword, followed by a name, the keyword `AS`, and a parenthesized `SELECT` statement. The main query that follows can reference the CTE by name.

```sql
WITH recent_orders AS (
    SELECT order_id, customer_id, order_date, total
    FROM orders
    WHERE order_date >= '2025-01-01'
)
SELECT customer_id, COUNT(*) AS order_count, SUM(total) AS total_spent
FROM recent_orders
GROUP BY customer_id;
```

You can define multiple CTEs in a single `WITH` block by separating them with commas. Later CTEs can reference earlier ones.

```sql
WITH recent_orders AS (
    SELECT order_id, customer_id, order_date, total
    FROM orders
    WHERE order_date >= '2025-01-01'
),
customer_summary AS (
    SELECT customer_id, COUNT(*) AS order_count, SUM(total) AS total_spent
    FROM recent_orders
    GROUP BY customer_id
)
SELECT c.name, cs.order_count, cs.total_spent
FROM customer_summary cs
JOIN customers c ON cs.customer_id = c.customer_id
WHERE cs.total_spent > 1000;
```

Each CTE acts as a building block — the query reads top to bottom, each step building on the last. This is significantly easier to follow than deeply nested subqueries.

---

## Recursive CTEs

A **recursive CTE** references itself, allowing you to traverse hierarchical or graph-like data structures. The classic use case is an organizational chart, a bill of materials, or any parent-child relationship.

A recursive CTE has two parts:

1. **Anchor member** — the base case that returns the starting rows.
2. **Recursive member** — a query that references the CTE itself and is executed repeatedly until it returns no new rows.

The two parts are connected with `UNION ALL`.

```sql
WITH RECURSIVE org_chart AS (
    -- Anchor: start with the CEO (no manager)
    SELECT employee_id, name, manager_id, 0 AS depth
    FROM employees
    WHERE manager_id IS NULL

    UNION ALL

    -- Recursive: find each employee's direct reports
    SELECT e.employee_id, e.name, e.manager_id, oc.depth + 1
    FROM employees e
    JOIN org_chart oc ON e.manager_id = oc.employee_id
)
SELECT employee_id, name, depth
FROM org_chart
ORDER BY depth, name;
```

MySQL requires the `RECURSIVE` keyword after `WITH`. Some other databases (SQL Server, for instance) don't — the syntax is just `WITH`.

**Watch out for infinite loops.** If your data contains cycles (an employee who is their own manager, directly or indirectly), the recursive CTE will run indefinitely. MySQL has a default recursion limit (`cte_max_recursion_depth`, default 1000) that acts as a safety net, but you should ensure your data is clean rather than relying on the limit.

---

## CTEs vs. Subqueries vs. Temporary Tables

All three let you break work into intermediate steps, but they serve different purposes.

**CTEs** exist only within the single statement where they're defined. They're ideal for improving readability and organizing complex logic. If you reference the same CTE multiple times in one query, be aware that MySQL may re-execute it each time (it doesn't automatically materialize the result).

**Subqueries** are fine for simple, one-off uses — a quick filter in a `WHERE` clause, for example. Once a subquery gets complex enough that it's hard to read inline, promoting it to a CTE usually makes the query clearer.

**Temporary tables** persist for the duration of the session (or until explicitly dropped). Use them when you need to reference the same intermediate result across multiple separate queries, or when you need indexes on the intermediate result for performance.

```sql
-- Subquery: fine for simple cases
SELECT * FROM orders WHERE customer_id IN (
    SELECT customer_id FROM customers WHERE region = 'West'
);

-- CTE: cleaner when the logic grows
WITH west_customers AS (
    SELECT customer_id FROM customers WHERE region = 'West'
)
SELECT o.*
FROM orders o
JOIN west_customers wc ON o.customer_id = wc.customer_id;

-- Temp table: useful across multiple queries
CREATE TEMPORARY TABLE west_customers AS
SELECT customer_id FROM customers WHERE region = 'West';

SELECT * FROM orders WHERE customer_id IN (SELECT customer_id FROM west_customers);
SELECT * FROM returns WHERE customer_id IN (SELECT customer_id FROM west_customers);

DROP TEMPORARY TABLE west_customers;
```

---

## Scoping Rules

A CTE is scoped to the **single statement** it's attached to. Once that statement finishes executing, the CTE is gone. You can't reference a CTE from a previous query in the same session — that's what temporary tables are for.

Within a `WITH` block, each CTE can reference any CTE defined before it, but not after it. The order of definition matters.

---

## Performance Considerations

CTEs in MySQL are not automatically materialized (stored as a temporary result). The optimizer may inline them like subqueries, which means a CTE referenced multiple times could be executed multiple times. If you notice performance issues with a CTE that's referenced repeatedly, consider materializing the result into a temporary table instead.

Recursive CTEs have inherent overhead from repeated execution. For deep hierarchies or large datasets, they can be slow. If you're traversing a hierarchy you query frequently, consider maintaining a **closure table** or **nested set** structure alongside the adjacency list — these pre-compute the hierarchy and allow you to query it with simple joins instead of recursion.
