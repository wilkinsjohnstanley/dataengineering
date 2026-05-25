# Exercise: Working with HiveQL

This exercise uses the support tickets dataset and the partitioned table you created in the partitioning exercise. Make sure both the original `tickets` table and your partitioned version are available.

## Step 1: EXPLAIN

EXPLAIN shows you the execution plan Hive generates for a query — the stages, operations, and data flow — without actually running it.

Run EXPLAIN on a query against the original unpartitioned `tickets` table:

```sql
EXPLAIN SELECT category, COUNT(*) AS ticket_count
FROM tickets
WHERE created_date BETWEEN '2024-03-01' AND '2024-03-31'
GROUP BY category;
```

Now run the same query against your partitioned table, filtering on the partition column instead:

```sql
EXPLAIN SELECT category, COUNT(*) AS ticket_count
FROM tickets_partitioned
WHERE ticket_month = '2024-03'
GROUP BY category;
```

Compare the two plans. You don't need to understand every line — look for differences in how much data each plan reads. The partitioned version should show that it's only touching one partition.

Questions to think about:

- Where in the plan can you see the filter being applied?
- Does the partitioned query's plan look simpler? Why?

## Step 2: ORDER BY vs SORT BY

Write a query that calculates the average resolution time by category, sorted by the result:

```sql
SELECT category, AVG(resolution_hours) AS avg_hours
FROM tickets
WHERE resolution_hours IS NOT NULL
GROUP BY category
ORDER BY avg_hours DESC;
```

Now run the same query but replace `ORDER BY` with `SORT BY`:

```sql
SELECT category, AVG(resolution_hours) AS avg_hours
FROM tickets
WHERE resolution_hours IS NOT NULL
GROUP BY category
SORT BY avg_hours DESC;
```

On this Docker setup the results will look the same. That's because there's only one reducer — so "sort within each reducer" and "global sort" produce identical output.

Questions to think about:

- On a cluster with 4 reducers, what would SORT BY give you?
- If you had a billion rows and needed the top 10 results, which would you use and why?
- When might SORT BY be the better choice — what kind of work doesn't need a global ordering?

## Step 3: Materialize with INSERT OVERWRITE

So far every query you've run has returned results to the screen. In practice, Hive is often used to transform data and land the results into a new table for downstream consumers. This is the basic pattern of Hive ETL.

First, create a destination table:

```sql
CREATE TABLE monthly_summary (
    ticket_month    STRING,
    category        STRING,
    ticket_count    INT,
    avg_resolution  DECIMAL(6,1)
);
```

Now populate it with a query using INSERT OVERWRITE:

```sql
INSERT OVERWRITE TABLE monthly_summary
SELECT
    DATE_FORMAT(created_date, 'yyyy-MM') AS ticket_month,
    category,
    COUNT(*) AS ticket_count,
    ROUND(AVG(resolution_hours), 1) AS avg_resolution
FROM tickets
WHERE resolution_hours IS NOT NULL
GROUP BY DATE_FORMAT(created_date, 'yyyy-MM'), category;
```

Verify the results:

```sql
SELECT * FROM monthly_summary ORDER BY ticket_month, category;
```

Now inspect the table:

```sql
DESCRIBE FORMATTED monthly_summary;
```

Note the location — this table has real data files on disk. You've materialized a query result into a persistent table. Compare this to Step 4.

## Step 4: CREATE VIEW

Create a view with the same logic:

```sql
CREATE VIEW monthly_summary_view AS
SELECT
    DATE_FORMAT(created_date, 'yyyy-MM') AS ticket_month,
    category,
    COUNT(*) AS ticket_count,
    ROUND(AVG(resolution_hours), 1) AS avg_resolution
FROM tickets
WHERE resolution_hours IS NOT NULL
GROUP BY DATE_FORMAT(created_date, 'yyyy-MM'), category;
```

Query it:

```sql
SELECT * FROM monthly_summary_view ORDER BY ticket_month, category;
```

Same results as the materialized table. Now inspect it:

```sql
DESCRIBE FORMATTED monthly_summary_view;
```

Questions to think about:

- Does the view have a storage location? Does it have data files?
- What happens to the materialized table if someone adds new rows to `tickets`? What happens to the view?
- When would you choose a materialized table over a view? When would a view be better?