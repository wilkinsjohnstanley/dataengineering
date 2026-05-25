# User Defined Functions (UDFs)

A **User Defined Function** (UDF) is a stored routine that accepts parameters, performs a computation, and returns a single value. UDFs extend SQL's built-in function library with custom logic that you can call anywhere an expression is valid — in `SELECT` lists, `WHERE` clauses, computed columns, and more.

---

## Creating a Scalar UDF

A scalar UDF returns a single value. In MySQL, functions are created with `CREATE FUNCTION` and must include a `RETURNS` clause specifying the return type.

```sql
CREATE FUNCTION calculate_tax(price DECIMAL(10,2), tax_rate DECIMAL(5,4))
RETURNS DECIMAL(10,2)
DETERMINISTIC
BEGIN
    RETURN price * tax_rate;
END;
```

A few things to note:

- The `RETURNS` clause declares the data type of the output.
- The body goes between `BEGIN` and `END`.
- There must be at least one `RETURN` statement.
- You'll need to change the delimiter when creating functions from a MySQL client, since the semicolons inside the body would otherwise terminate the statement prematurely.

```sql
DELIMITER //
CREATE FUNCTION calculate_tax(price DECIMAL(10,2), tax_rate DECIMAL(5,4))
RETURNS DECIMAL(10,2)
DETERMINISTIC
BEGIN
    RETURN price * tax_rate;
END //
DELIMITER ;
```

Once created, you call it like any built-in function:

```sql
SELECT product_name, price, calculate_tax(price, 0.0825) AS tax
FROM products;
```

---

## Altering and Dropping Functions

MySQL does not support `ALTER FUNCTION` for changing the function body. To modify a function, you drop it and recreate it.

```sql
DROP FUNCTION IF EXISTS calculate_tax;
```

Then create the new version. This is a common workflow — keep your `CREATE FUNCTION` scripts in source control so you can easily redeploy them.

---

## Determinism

When creating a function, you declare whether it is **deterministic** or **not deterministic**.

- A **deterministic** function always returns the same result for the same input parameters. `calculate_tax(100.00, 0.0825)` will always return `8.25`. Pure math, string formatting, and lookups against static data are deterministic.
- A **not deterministic** function can return different results for the same inputs. Any function that reads from a table (where data might change), calls `NOW()`, uses `RAND()`, or depends on session state is not deterministic.

```sql
-- Deterministic: pure calculation
CREATE FUNCTION fahrenheit_to_celsius(f DECIMAL(10,2))
RETURNS DECIMAL(10,2)
DETERMINISTIC
BEGIN
    RETURN (f - 32) * 5 / 9;
END;

-- Not deterministic: reads from a table
CREATE FUNCTION get_current_discount(product_id INT)
RETURNS DECIMAL(5,2)
NOT DETERMINISTIC
READS SQL DATA
BEGIN
    DECLARE disc DECIMAL(5,2);
    SELECT discount_rate INTO disc FROM product_discounts WHERE id = product_id;
    RETURN COALESCE(disc, 0.00);
END;
```

**Why this matters:** The optimizer can cache results of deterministic functions and may use them in index calculations. Mislabeling a function as deterministic when it isn't can produce incorrect results. Mislabeling it as not deterministic when it is forgoes potential optimizations. Be accurate.

---

## UDFs vs. Stored Procedures

UDFs and stored procedures both encapsulate reusable SQL logic, but they serve different purposes.

| | UDF | Stored Procedure |
|---|---|---|
| **Returns** | A single value (scalar) | Zero or more result sets, plus output parameters |
| **Called from** | Inside SQL expressions (`SELECT`, `WHERE`, etc.) | Standalone with `CALL` |
| **Side effects** | Should not modify data (no `INSERT`, `UPDATE`, `DELETE` by default) | Can modify data freely |
| **Transaction control** | Cannot issue `COMMIT` or `ROLLBACK` | Can manage transactions |
| **Use case** | Calculations, formatting, lookups | Business processes, batch operations, multi-step workflows |

The rule of thumb: if you need a value you can plug into a query, write a function. If you need to *do something* (modify data, return multiple result sets, manage transactions), write a procedure.

---

## Common Pitfalls

**Scalar UDFs in large queries can be slow.** When a scalar UDF appears in a `SELECT` or `WHERE` clause, MySQL calls it once per row. For a million-row table, that's a million function calls — each with overhead for context switching into the function body. If the function reads from another table, you're also executing a query per row. This can turn a fast query into a painfully slow one.

Before wrapping logic in a UDF, ask whether the same result could be achieved with a join, a `CASE` expression, or a built-in function. These are executed by the query engine directly and are almost always faster than a UDF.

**Debugging is limited.** MySQL doesn't have a step-through debugger for stored routines. When a function produces unexpected results, you're largely limited to testing it in isolation with known inputs, or inserting intermediate values into a temp table for inspection.

**Error handling inside UDFs is constrained.** You can use `DECLARE ... HANDLER` for basic error handling, but you can't issue warnings to the caller easily. If a UDF fails, the calling query fails. Keep UDF logic simple enough that failure modes are obvious.
