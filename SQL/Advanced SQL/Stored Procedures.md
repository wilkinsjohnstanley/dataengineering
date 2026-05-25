# Stored Procedures

A **stored procedure** is a named block of SQL statements saved on the database server and executed on demand with `CALL`. Procedures can accept input, produce output, modify data, manage transactions, and contain control flow logic — making them suitable for encapsulating multi-step business operations that go beyond what a single query can express.

---

## Creating and Executing Stored Procedures

```sql
DELIMITER //
CREATE PROCEDURE get_orders_by_customer(IN cust_id INT)
BEGIN
    SELECT order_id, order_date, total
    FROM orders
    WHERE customer_id = cust_id
    ORDER BY order_date DESC;
END //
DELIMITER ;
```

Execute it with `CALL`:

```sql
CALL get_orders_by_customer(42);
```

To modify a procedure, drop it and recreate it — MySQL does not support `ALTER PROCEDURE` for changing the body.

```sql
DROP PROCEDURE IF EXISTS get_orders_by_customer;
```

---

## Parameters

Stored procedures support three parameter modes:

- **`IN`** (default) — passes a value *into* the procedure. The procedure can read it but changes to it don't affect the caller.
- **`OUT`** — the procedure sets a value that the caller can read after execution.
- **`INOUT`** — combines both: the caller passes a value in, the procedure can modify it, and the modified value is available to the caller afterward.

```sql
DELIMITER //
CREATE PROCEDURE calculate_order_stats(
    IN cust_id INT,
    OUT total_orders INT,
    OUT total_spent DECIMAL(12,2)
)
BEGIN
    SELECT COUNT(*), COALESCE(SUM(total), 0)
    INTO total_orders, total_spent
    FROM orders
    WHERE customer_id = cust_id;
END //
DELIMITER ;
```

```sql
CALL calculate_order_stats(42, @orders, @spent);
SELECT @orders AS total_orders, @spent AS total_spent;
```

**Default values** aren't directly supported in MySQL's procedure parameter syntax. The common workaround is to use `NULL` as a sentinel and handle it inside the procedure body.

```sql
DELIMITER //
CREATE PROCEDURE get_recent_orders(IN days_back INT)
BEGIN
    -- Default to 30 days if NULL is passed
    IF days_back IS NULL THEN
        SET days_back = 30;
    END IF;

    SELECT * FROM orders
    WHERE order_date >= DATE_SUB(CURDATE(), INTERVAL days_back DAY);
END //
DELIMITER ;
```

---

## Variable Declaration and Assignment

Local variables are declared with `DECLARE` and must appear at the top of the `BEGIN...END` block, before any other statements.

```sql
DECLARE order_count INT DEFAULT 0;
DECLARE cutoff_date DATE;
```

Assign values with `SET` or `SELECT ... INTO`:

```sql
SET cutoff_date = DATE_SUB(CURDATE(), INTERVAL 90 DAY);
SELECT COUNT(*) INTO order_count FROM orders WHERE order_date >= cutoff_date;
```

---

## Control Flow

### IF / ELSEIF / ELSE

```sql
IF order_count > 100 THEN
    SET tier = 'Platinum';
ELSEIF order_count > 50 THEN
    SET tier = 'Gold';
ELSEIF order_count > 10 THEN
    SET tier = 'Silver';
ELSE
    SET tier = 'Bronze';
END IF;
```

### CASE

```sql
CASE region
    WHEN 'US' THEN SET tax_rate = 0.08;
    WHEN 'EU' THEN SET tax_rate = 0.20;
    WHEN 'UK' THEN SET tax_rate = 0.20;
    ELSE SET tax_rate = 0.00;
END CASE;
```

### WHILE

```sql
WHILE i <= 10 DO
    INSERT INTO number_table (val) VALUES (i);
    SET i = i + 1;
END WHILE;
```

### LOOP and LEAVE

`LOOP` runs indefinitely until you explicitly exit with `LEAVE`. You give the loop a label and reference that label in the `LEAVE` statement.

```sql
processing_loop: LOOP
    FETCH cur INTO current_id, current_amount;
    IF done THEN
        LEAVE processing_loop;
    END IF;
    -- process the row
END LOOP processing_loop;
```

### REPEAT

`REPEAT` is like a `DO...WHILE` — it executes the body at least once, then checks the condition.

```sql
REPEAT
    SET i = i + 1;
    -- do work
UNTIL i > 10
END REPEAT;
```

### ITERATE

`ITERATE` is the equivalent of `CONTINUE` in other languages — it skips the rest of the current loop iteration and starts the next one.

```sql
processing_loop: LOOP
    FETCH cur INTO current_id, current_status;
    IF done THEN
        LEAVE processing_loop;
    END IF;
    IF current_status = 'SKIP' THEN
        ITERATE processing_loop;
    END IF;
    -- process non-skipped rows
END LOOP processing_loop;
```

---

## Error Handling

MySQL uses **handlers** to respond to conditions (errors, warnings, not-found states) that occur during execution.

```sql
DELIMITER //
CREATE PROCEDURE safe_insert(IN emp_name VARCHAR(100), IN emp_email VARCHAR(255))
BEGIN
    DECLARE EXIT HANDLER FOR 1062
    BEGIN
        -- 1062 = duplicate key error
        SELECT CONCAT('Duplicate entry for email: ', emp_email) AS error_message;
    END;

    INSERT INTO employees (name, email) VALUES (emp_name, emp_email);
    SELECT 'Employee added successfully' AS result;
END //
DELIMITER ;
```

Handler types:

- **`CONTINUE`** — the handler runs, then execution resumes at the next statement after the one that caused the condition.
- **`EXIT`** — the handler runs, then the current `BEGIN...END` block exits.

You can handle specific MySQL error codes, named conditions (`SQLWARNING`, `NOT FOUND`, `SQLEXCEPTION`), or SQLSTATE values.

```sql
-- Handle any error
DECLARE EXIT HANDLER FOR SQLEXCEPTION
BEGIN
    ROLLBACK;
    SELECT 'An error occurred, transaction rolled back' AS error_message;
END;

-- Handle cursor exhaustion
DECLARE CONTINUE HANDLER FOR NOT FOUND SET done = TRUE;
```

---

## Transaction Handling Within Procedures

Procedures can manage transactions explicitly, which is essential for operations that involve multiple data modifications that must succeed or fail as a unit.

```sql
DELIMITER //
CREATE PROCEDURE transfer_funds(
    IN from_account INT,
    IN to_account INT,
    IN amount DECIMAL(12,2)
)
BEGIN
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        SELECT 'Transfer failed, rolled back' AS result;
    END;

    START TRANSACTION;

    UPDATE accounts SET balance = balance - amount WHERE account_id = from_account;
    UPDATE accounts SET balance = balance + amount WHERE account_id = to_account;

    COMMIT;
    SELECT 'Transfer successful' AS result;
END //
DELIMITER ;
```

The pattern is straightforward: start a transaction, do the work, commit if everything succeeds, and roll back in the error handler if anything fails.

---

## When to Use Stored Procedures vs. Application Logic

Stored procedures make sense when:

- **Multiple SQL statements must execute atomically** and keeping them together reduces round trips between the application and database.
- **Security requires controlled access** — you can grant `EXECUTE` on a procedure without granting direct table access.
- **The logic is purely data-oriented** — validation, aggregation, or transformation that doesn't need application context.

Application-layer logic is generally better when:

- **The logic involves external systems** — API calls, file I/O, sending emails. Databases aren't designed for this.
- **You need testability and version control** — application code integrates naturally with testing frameworks and Git. Stored procedure code lives in the database and requires extra tooling to test and version.
- **Business logic changes frequently** — deploying application code is typically simpler than coordinating database migrations, especially across environments.
- **The team's SQL skills vary** — complex procedural SQL is harder to review, debug, and maintain than equivalent application code for most teams.

The trend in modern development is to keep stored procedures focused on data access patterns where they provide a clear performance or security benefit, and handle business logic in the application layer. There's no single right answer — the best choice depends on your team, your architecture, and the specific problem.
