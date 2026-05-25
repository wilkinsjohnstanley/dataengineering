# Exercise: Partitioning

This exercise uses the support tickets dataset. Make sure the `tickets` and `agents` tables are loaded before starting.

## Step 1: Explore the Data

Before making any partitioning decisions, get a feel for the data. Run queries to answer these questions:

- How many total tickets are there?
- What distinct values exist for `category`, `priority`, and `status`?
- How many tickets per month?
- How many tickets per category?
- How many tickets per priority level?

Take note of how many distinct values each column has and how evenly the data is distributed across those values.

## Step 2: Choose a Partition Column

Based on what you found in Step 1, decide which column you would partition the tickets table on. Consider these questions:

- Which column would most queries filter on?
- How many partitions would each column create?
- How evenly is the data distributed across each column's values?
- What would happen if you partitioned on `ticket_id`?

Be ready to explain your choice and why you ruled out the others.

## Step 3: Build Your Partitioned Table

Create a new table partitioned by month using the `created_date` column. You'll need to:

1. Create the table with a `PARTITIONED BY` clause. Remember that the partition column is declared separately and should not appear in the regular column list.
2. Enable dynamic partitioning:

```sql
SET hive.exec.dynamic.partition=true;
SET hive.exec.dynamic.partition.mode=nonstrict;
```

3. Insert data from the `tickets` table. Use `DATE_FORMAT(created_date, 'yyyy-MM')` to derive the month value. The partition column must be the last column in your SELECT.

## Step 4: Inspect

Confirm that your partitioned table looks the way you'd expect.

1. Run `SHOW PARTITIONS` on your new table. How many partitions do you see?
2. In a separate terminal, look at the directory structure inside the container:

```bash
docker exec -it hive4 bash -c "ls -la /user/hive/warehouse/<your_table_name>"
```

3. Pick one partition directory and list its contents. What do you see inside?
4. Run `DESCRIBE FORMATTED` on your table. Find the partition information section.

## Step 5: Query With and Without the Partition Column

Run these two queries:

**Query A:** Select all tickets from March 2024 using your partition column.

**Query B:** Select all tickets from March 2024 from the original `tickets` table using `created_date`.

Both return the same results. Think about what's different:

- Which query reads one directory?
- Which query reads the entire table?
- On 120 rows, does it matter? On 500 million rows, would it?

## Step 6: Discussion

No code for this part — just thinking.

1. What would the directory structure look like if you had partitioned by `ticket_id` instead of month? How many directories would exist? How many rows would each contain?
2. If this table grew to cover 5 years of data, how many partitions would you have with your current strategy? Is that still a reasonable number?
3. Suppose you frequently need to query by both month and category — for example, "all Bug Reports from March." What could you do to optimize for that pattern? (Hint: Hive supports partitioning by more than one column.)
4. If you partitioned by `priority`, and 60% of your tickets are medium or high priority, what problem would you run into?