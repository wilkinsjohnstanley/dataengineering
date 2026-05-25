# Exercise 2: Orders

You'll be working with **orders** and **products**.

---

## Setup

Make sure your SparkSession is running. The same imports apply, plus one more:

```python
from pyspark.sql.functions import col, when, count, avg, max as spark_max, sum as spark_sum
```

> Note: we're also importing `sum` as `spark_sum` this time, since we'll need it.

---

## Step 1: Create the DataFrames

Build two DataFrames from the data below, and register both as temp views.

**Orders data** — columns: `order_id`, `customer_name`, `product_id`, `quantity`, `order_year`

```python
orders_data = [
    (101, "Alice",   1, 2,  2022),
    (102, "Bob",     3, 1,  2023),
    (103, "Carol",   2, 5,  2021),
    (104, "Dan",     1, 1,  2024),
    (105, "Eve",     4, 3,  2023),
    (106, "Frank",   2, 2,  2024),
    (107, "Grace",   3, 4,  2022),
    (108, "Heidi",   1, 1,  2024),
    (109, "Ivan",    4, 2,  2023),
    (110, "Judy",    2, 3,  2021),
]
```

**Products data** — columns: `product_id`, `product_name`, `category`, `price`

```python
products_data = [
    (1, "Widget",   "Hardware",  25.00),
    (2, "Gadget",   "Hardware",  45.00),
    (3, "Sprocket", "Hardware",  15.00),
    (4, "Gizmo",    "Software",  120.00),
]
```

**Your task:** Create both DataFrames and register them as temp views called `orders` and `products`.

---

## Step 2: Inspect

Print the schema and contents of both DataFrames. Get a row count for orders.

---

## Step 3: Select and filter

Select `customer_name`, `product_id`, `quantity`, and `order_year` from orders. Filter to only orders where the quantity is 2 or more **and** the order was placed in 2023 or later.

---

## Step 4: Add a derived column

Add a `quantity_tier` column to orders using `when().otherwise()`:

- `"single"` if quantity is 1
- `"small"` if quantity is 2–3
- `"bulk"` if quantity is 4 or more

---

## Step 5: Join

Join orders with products on `product_id`. Show the result.

---

## Step 6: Aggregate

Group the joined DataFrame by product `category` and compute:

- The total number of orders (`count`)
- The total quantity sold across all orders in that category (`sum` of quantity)
- The average quantity per order
- The max quantity in any single order

Use `.alias()` to give each output column a clean name.

---

## Step 7: Sort

Sort the aggregated result by total quantity sold, highest first.

---

## Step 8: Same query in SQL

Now write a single `spark.sql(...)` query that does the work of Steps 5–7 — joins orders and products on `product_id`, groups by category, computes the same four aggregates, and sorts by total quantity descending.

Compare the output to your Step 7 result. They should be identical.