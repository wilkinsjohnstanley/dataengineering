# Exercise: User-Defined Functions — Shipping Cost Calculator

## Background

An online retailer calculates shipping costs based on the weight of an order and the customer's membership tier. The rules are:

| Membership Tier | Weight ≤ 5 lbs | Weight ≤ 20 lbs | Weight > 20 lbs |
| --------------- | -------------- | ---------------- | --------------- |
| Gold            | Free           | $4.99            | $9.99           |
| Silver          | $2.99          | $7.99            | $14.99          |
| Standard        | $5.99          | $12.99           | $19.99          |

---

## Setup

Run the following to create and populate the tables:

```sql
CREATE TABLE customers (
    customer_id INT PRIMARY KEY,
    customer_name VARCHAR(100),
    membership_tier VARCHAR(10)
);

CREATE TABLE orders (
    order_id INT PRIMARY KEY,
    customer_id INT,
    order_weight DECIMAL(6,2),
    order_total DECIMAL(10,2),
    FOREIGN KEY (customer_id) REFERENCES customers(customer_id)
);

INSERT INTO customers VALUES
(1, 'Alice Chen',     'Gold'),
(2, 'Bob Martinez',   'Silver'),
(3, 'Carol Johnson',  'Standard'),
(4, 'David Kim',      'Gold'),
(5, 'Emma Wilson',    'Silver');

INSERT INTO orders VALUES
(101, 1,  3.20,  45.00),
(102, 1, 18.50, 120.00),
(103, 2,  4.80,  32.00),
(104, 2, 25.00, 210.00),
(105, 3,  1.00,  15.00),
(106, 3, 12.75,  88.00),
(107, 4, 42.00, 350.00),
(108, 5,  5.00,  29.99),
(109, 5, 20.01, 175.00),
(110, 3,  6.00,  55.00);
```

---

## Your Task

Write a user-defined function called `calculate_shipping` that accepts two parameters:

- `tier` — `VARCHAR(10)` — the customer's membership tier
- `weight` — `DECIMAL(6,2)` — the order weight in pounds

The function should return a `DECIMAL(5,2)` shipping cost based on the pricing rules above. Use `IF`/`ELSEIF` or `CASE` (or a combination) for the branching logic.

**Note on DELIMITER:** If you're using the MySQL command-line client, you'll need to change the delimiter (e.g., `DELIMITER //`) before creating the function, then reset it after (`DELIMITER ;`). Many GUI tools — MySQL Workbench's routine editor, phpMyAdmin, DBeaver, and others — handle this automatically. If you get an error on the `DELIMITER` line itself, skip it and just end the function body with `;`.

---

## Test Query

Once your function is created, run this query:

```sql
SELECT o.order_id,
       c.customer_name,
       c.membership_tier,
       o.order_weight,
       o.order_total,
       calculate_shipping(c.membership_tier, o.order_weight) AS shipping_cost,
       o.order_total + calculate_shipping(c.membership_tier, o.order_weight) AS total_with_shipping
FROM orders o
JOIN customers c ON o.customer_id = c.customer_id
ORDER BY o.order_id;
```

---

## Expected Results

| order_id | customer_name | membership_tier | order_weight | order_total | shipping_cost | total_with_shipping |
| -------- | ------------- | --------------- | ------------ | ----------- | ------------- | ------------------- |
| 101      | Alice Chen    | Gold            | 3.20         | 45.00       | 0.00          | 45.00               |
| 102      | Alice Chen    | Gold            | 18.50        | 120.00      | 4.99          | 124.99              |
| 103      | Bob Martinez  | Silver          | 4.80         | 32.00       | 2.99          | 34.99               |
| 104      | Bob Martinez  | Silver          | 25.00        | 210.00      | 14.99         | 224.99              |
| 105      | Carol Johnson | Standard        | 1.00         | 15.00       | 5.99          | 20.99               |
| 106      | Carol Johnson | Standard        | 12.75        | 88.00       | 12.99         | 100.99              |
| 107      | David Kim     | Gold            | 42.00        | 350.00      | 9.99          | 359.99              |
| 108      | Emma Wilson   | Silver          | 5.00         | 29.99       | 2.99          | 32.98               |
| 109      | Emma Wilson   | Silver          | 20.01        | 175.00      | 14.99         | 189.99              |
| 110      | Carol Johnson | Standard        | 6.00         | 55.00       | 12.99         | 67.99               |