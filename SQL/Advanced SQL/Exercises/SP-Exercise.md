# Exercise: Stored Procedures — Inventory Restock

## Background

A warehouse tracks product inventory. Each product has a current stock level, a reorder threshold (the minimum stock before restocking is needed), and a restock quantity (how many units to bring stock up to when restocking).

When a restock check runs, the system should find every product in a given warehouse that has fallen below its reorder threshold, update its stock to the restock quantity, and log each restock action to an audit table.

---

## Setup

Run the following to create and populate the tables:

```sql
CREATE TABLE warehouses (
    warehouse_id INT PRIMARY KEY,
    warehouse_name VARCHAR(100)
);

CREATE TABLE inventory (
    inventory_id INT PRIMARY KEY,
    warehouse_id INT,
    product_name VARCHAR(100),
    current_stock INT,
    reorder_threshold INT,
    restock_quantity INT,
    FOREIGN KEY (warehouse_id) REFERENCES warehouses(warehouse_id)
);

CREATE TABLE restock_log (
    log_id INT AUTO_INCREMENT PRIMARY KEY,
    inventory_id INT,
    warehouse_id INT,
    product_name VARCHAR(100),
    old_stock INT,
    new_stock INT,
    restocked_at DATETIME
);

INSERT INTO warehouses VALUES
(1, 'East Distribution Center'),
(2, 'West Distribution Center');

INSERT INTO inventory VALUES
(101, 1, 'Widget A',        5,  20, 100),
(102, 1, 'Widget B',       45,  10, 100),
(103, 1, 'Gadget C',        8,  15,  75),
(104, 1, 'Gadget D',       60,  25, 100),
(105, 1, 'Component E',     3,  30, 150),
(106, 1, 'Component F',    12,  10,  50),
(107, 2, 'Widget A',       18,  20, 100),
(108, 2, 'Widget B',        2,  10, 100),
(109, 2, 'Gadget C',       50,  15,  75),
(110, 2, 'Gadget D',        0,  25, 100),
(111, 2, 'Component E',    30,  30, 150),
(112, 2, 'Component F',     9,  10,  50);
```

---

## Your Task

Write a stored procedure called `restock_warehouse` that:

- Accepts an `IN` parameter `wh_id` (`INT`) — the warehouse to restock
- Accepts an `OUT` parameter `items_restocked` (`INT`) — the number of products that were restocked
- Uses a **cursor** to iterate through all products in the given warehouse where `current_stock < reorder_threshold`
- For each product found:
  - Updates `current_stock` to the product's `restock_quantity`
  - Inserts a row into `restock_log` with the old stock, new stock, and current timestamp
  - Increments the restocked count
- Wraps the work in a **transaction** with an error handler that rolls back on failure

You will need: `DECLARE` variables, a cursor, a `NOT FOUND` handler, a loop, and a `CONTINUE` or `EXIT` handler for `SQLEXCEPTION`.

**Note on DELIMITER:** If you're using the MySQL command-line client, you'll need to change the delimiter (e.g., `DELIMITER //`) before creating the procedure, then reset it after (`DELIMITER ;`). Many GUI tools — MySQL Workbench's routine editor, phpMyAdmin, DBeaver, and others — handle this automatically. If you get an error on the `DELIMITER` line itself, skip it and just end the procedure body with `;`.

---

## Test Calls

After creating your procedure, run these:

```sql
-- Restock warehouse 1
CALL restock_warehouse(1, @count1);
SELECT @count1 AS warehouse_1_restocked;

-- Restock warehouse 2
CALL restock_warehouse(2, @count2);
SELECT @count2 AS warehouse_2_restocked;
```

---

## Expected Results

After restocking **warehouse 1**, `@count1` should be **3** (Widget A, Gadget C, Component E were below threshold).

After restocking **warehouse 2**, `@count2` should be **3** (Widget A, Widget B, Gadget D were below threshold).

Verify the inventory was updated:

```sql
SELECT inventory_id, warehouse_id, product_name, current_stock
FROM inventory
ORDER BY inventory_id;
```

| inventory_id | warehouse_id | product_name | current_stock |
| ------------ | ------------ | ------------ | ------------- |
| 101          | 1            | Widget A     | 100           |
| 102          | 1            | Widget B     | 45            |
| 103          | 1            | Gadget C     | 75            |
| 104          | 1            | Gadget D     | 60            |
| 105          | 1            | Component E  | 150           |
| 106          | 1            | Component F  | 12            |
| 107          | 2            | Widget A     | 100           |
| 108          | 2            | Widget B     | 100           |
| 109          | 2            | Gadget C     | 50            |
| 110          | 2            | Gadget D     | 100           |
| 111          | 2            | Component E  | 30            |
| 112          | 2            | Component F  | 9             |

Verify the audit log:

```sql
SELECT log_id, inventory_id, warehouse_id, product_name, old_stock, new_stock
FROM restock_log
ORDER BY log_id;
```

| log_id | inventory_id | warehouse_id | product_name | old_stock | new_stock |
| ------ | ------------ | ------------ | ------------ | --------- | --------- |
| 1      | 101          | 1            | Widget A     | 5         | 100       |
| 2      | 103          | 1            | Gadget C     | 8         | 75        |
| 3      | 105          | 1            | Component E  | 3         | 150       |
| 4      | 107          | 2            | Widget A     | 18        | 100       |
| 5      | 108          | 2            | Widget B     | 2         | 100       |
| 6      | 110          | 2            | Gadget D     | 0         | 100       |