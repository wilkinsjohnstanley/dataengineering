# Exercise — Partitioning the Ridgeline Supply Data

## The Scenario

You're a data engineer at Ridgeline Supply. The analytics team queries the sales data daily. Their most common query patterns are:

- Filter by region to generate regional sales reports
- Filter by date range for weekly and monthly rollups
- Occasionally filter by product category for category-level analysis
- Occasionally pull full records for a specific store

Your job is to determine how the sales data should be partitioned for analytical performance. There's no single right answer — the goal is to reason through the trade-offs and justify your decisions.

---

## Part 1: Explore the Baseline

Start by writing the sales data as unpartitioned Parquet.

- Load the Ridgeline Supply sales data
- Write it to a Parquet directory with no partitioning
- Check the directory: how many files? How large are they?
- Run this query and look at the plan with `.explain()`:

```python
spark.read.parquet("<your_path>") \
    .filter("region = 'East'") \
    .select("order_id", "product", "quantity", "price") \
    .explain()
```

- Is Spark doing any pruning? How much data is it reading?

---

## Part 2: Single-Column Partitioning

Try partitioning by different columns and observe what happens on disk.

- Write the sales data partitioned by `region`
  - How many directories? What do the file sizes look like?
  - Run the same region filter query and check the plan. What changed?

- Write the sales data partitioned by `sale_date`
  - How many directories now? What happened to file sizes?
  - Run a query filtering to a single date. Check the plan.
  - Run a query filtering by region. Does partitioning by date help here?

- Write the sales data partitioned by `order_id`
  - How many directories? How large are the files?
  - Why is this a problem? Think about what Spark has to do just to list the directory.

---

## Part 3: Multi-Level Partitioning

Try partitioning by more than one column.

- Write the sales data partitioned by `region` and `category`
  - How many directories does this produce? (Think: regions × categories)
  - Check the file sizes inside a leaf directory
  - Run a query filtering by region only. Does pruning still work?
  - Run a query filtering by category only. Does pruning work? Why or why not?

---

## Part 4: Make a Recommendation

Given the analytics team's query patterns described at the top of this exercise, propose a partitioning strategy for the sales data.

- Which column(s) would you partition by?
- What query patterns does your strategy optimize for?
- What query patterns does it *not* help with, and why is that acceptable?
- What would change if the dataset grew from 1,500 rows to 10 million rows spanning 3 years of daily data?

---

## What You Just Did

If you worked through all of that, you've made the same decisions that data engineers make on every table they manage:

- You saw what unpartitioned data looks like — every query reads everything regardless of what it actually needs. That's the default, and it doesn't scale.
- You partitioned by a low-cardinality column and saw Spark skip entire directories. That's partition pruning, and it's one of the biggest performance levers you have.
- You partitioned by a high-cardinality column and saw the other side of the trade-off — thousands of tiny files that make everything slower. The small files problem is real, common, and easy to create by accident.
- You tried multi-level partitioning and discovered that the order of partition columns matters. Pruning works from the outside in — the first partition column gets pruned first.
- You made a judgment call about how to partition for a specific set of query patterns. That's the actual job. There's no formula — you weigh cardinality, query patterns, and file sizes, and you make a decision you can justify.