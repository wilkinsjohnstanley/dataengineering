\# MySQL Procedural Language



MySQL's procedural language lets us write logic that lives inside the database server itself — loops, conditionals, variables, error handling. This is the language behind stored procedures, stored functions, triggers, and events. It's not a standalone language with its own name (unlike Oracle's PL/SQL or SQL Server's T-SQL) — it's just part of MySQL's SQL syntax for stored programs.



Everything in these notes uses MySQL syntax specifically. If you've worked with PL/SQL or T-SQL before, the concepts will be familiar, but the syntax differs in ways that will trip you up if you assume they're the same.



\---



\## DELIMITER



Before we write any stored programs, we need to address a practical problem. MySQL uses `;` to mark the end of a statement. But a stored procedure body contains multiple statements, each ending with `;`. If we try to create a procedure in the MySQL client, it will interpret the first `;` inside the body as the end of the entire `CREATE PROCEDURE` statement — and the syntax breaks.



The fix is to temporarily change the delimiter:



```sql

DELIMITER //



CREATE PROCEDURE my\_proc()

BEGIN

&#x20;   SELECT 1;

&#x20;   SELECT 2;

END //



DELIMITER ;

```



We set the delimiter to `//` (or `$$`, or anything that won't appear in the body), write the procedure, end it with `//`, then reset the delimiter back to `;`.



This is only necessary in the MySQL command-line client and some GUI tools. If you're defining procedures through an application or a tool that handles this automatically (like MySQL Workbench's routine editor), you may not need it — but it's good to understand why it exists.



\---



\## Stored Procedures



A \*\*stored procedure\*\* is a named block of SQL and procedural code stored on the server. We call it by name, optionally passing parameters, and it executes on the server side.



\### Basic Syntax



```sql

DELIMITER //



CREATE PROCEDURE get\_employee\_by\_dept(IN dept\_id INT)

BEGIN

&#x20;   SELECT employee\_id, first\_name, last\_name, salary

&#x20;   FROM employees

&#x20;   WHERE department\_id = dept\_id;

END //



DELIMITER ;

```



Call it with:



```sql

CALL get\_employee\_by\_dept(10);

```



\### Parameter Modes



Procedures support three parameter modes:



\- \*\*IN\*\* (default) — Input only. The caller passes a value in; the procedure can read it but changes don't propagate back.

\- \*\*OUT\*\* — Output only. The procedure sets a value that the caller can read after the call.

\- \*\*INOUT\*\* — Both. The caller passes a value in, the procedure can modify it, and the modified value is available to the caller after the call.



```sql

DELIMITER //



CREATE PROCEDURE count\_by\_dept(IN dept\_id INT, OUT total INT)

BEGIN

&#x20;   SELECT COUNT(\*) INTO total

&#x20;   FROM employees

&#x20;   WHERE department\_id = dept\_id;

END //



DELIMITER ;



\-- Usage:

CALL count\_by\_dept(10, @result);

SELECT @result;

```



`@result` here is a \*\*user-defined variable\*\* (session-scoped), which is how we capture OUT parameters from a procedure call.



\### Modifying and Dropping



```sql

DROP PROCEDURE IF EXISTS get\_employee\_by\_dept;

```



MySQL doesn't support `ALTER PROCEDURE` for changing the body — to modify a procedure, drop and recreate it.



\---



\## Stored Functions



A \*\*stored function\*\* is similar to a procedure but returns a single value and can be used inside SQL expressions — in `SELECT`, `WHERE`, `ORDER BY`, etc.



```sql

DELIMITER //



CREATE FUNCTION annual\_salary(monthly\_sal DECIMAL(10,2))

RETURNS DECIMAL(10,2)

DETERMINISTIC

BEGIN

&#x20;   RETURN monthly\_sal \* 12;

END //



DELIMITER ;

```



Usage:



```sql

SELECT first\_name, annual\_salary(salary) AS yearly

FROM employees;

```



\### Key Differences from Procedures



| | Procedure | Function |

|---|---|---|

| Called with | `CALL` | Used in SQL expressions |

| Returns | Zero or more result sets (via `SELECT`) and/or `OUT` params | Exactly one scalar value via `RETURN` |

| Parameter modes | `IN`, `OUT`, `INOUT` | `IN` only (implicit) |

| Must specify | Nothing extra | `RETURNS` type and a characteristic (`DETERMINISTIC` or `NOT DETERMINISTIC`) |



The \*\*DETERMINISTIC\*\* keyword tells MySQL that the function always returns the same result for the same input. This matters for optimization and replication. If your function reads from tables or depends on non-deterministic factors, use `NOT DETERMINISTIC`. If binary logging is enabled and you omit this, MySQL may reject the function.



\---



\## Variables



\### Local Variables (DECLARE)



Local variables exist only within a `BEGIN...END` block. They must be declared before any other statements in that block.



```sql

DELIMITER //



CREATE PROCEDURE calc\_bonus(IN emp\_id INT)

BEGIN

&#x20;   DECLARE base\_salary DECIMAL(10,2);

&#x20;   DECLARE bonus DECIMAL(10,2);



&#x20;   SELECT salary INTO base\_salary

&#x20;   FROM employees

&#x20;   WHERE employee\_id = emp\_id;



&#x20;   SET bonus = base\_salary \* 0.10;



&#x20;   SELECT emp\_id AS employee\_id, bonus AS calculated\_bonus;

END //



DELIMITER ;

```



\- `DECLARE` creates the variable with an optional default (`DECLARE x INT DEFAULT 0;`).

\- `SET` assigns a value.

\- `SELECT ... INTO` assigns query results to one or more variables.



\### User-Defined Variables (@variables)



These are session-scoped — they persist for the duration of the connection and don't need to be declared:



```sql

SET @tax\_rate = 0.08;

SELECT price \* (1 + @tax\_rate) AS total FROM products;

```



User-defined variables are useful for passing values between statements or capturing OUT parameters, but they aren't local to a procedure. Don't use them where a `DECLARE` variable is more appropriate.



\---



\## Control Flow



\### IF / ELSEIF / ELSE



```sql

IF balance < 0 THEN

&#x20;   SET status = 'OVERDRAWN';

ELSEIF balance = 0 THEN

&#x20;   SET status = 'ZERO';

ELSE

&#x20;   SET status = 'POSITIVE';

END IF;

```



\### CASE



Two forms — simple and searched:



```sql

\-- Simple CASE

CASE department\_id

&#x20;   WHEN 10 THEN SET dept\_name = 'Finance';

&#x20;   WHEN 20 THEN SET dept\_name = 'Engineering';

&#x20;   ELSE SET dept\_name = 'Other';

END CASE;



\-- Searched CASE

CASE

&#x20;   WHEN salary > 100000 THEN SET tier = 'Senior';

&#x20;   WHEN salary > 60000 THEN SET tier = 'Mid';

&#x20;   ELSE SET tier = 'Junior';

END CASE;

```



\### LOOP, WHILE, REPEAT



All three looping constructs require a \*\*label\*\* if you want to use `LEAVE` (break) or `ITERATE` (continue).



```sql

\-- WHILE: checks condition before each iteration

WHILE counter < 10 DO

&#x20;   SET counter = counter + 1;

END WHILE;



\-- REPEAT: checks condition after each iteration (always runs at least once)

REPEAT

&#x20;   SET counter = counter + 1;

UNTIL counter >= 10

END REPEAT;



\-- LOOP: infinite loop, exit with LEAVE

my\_loop: LOOP

&#x20;   SET counter = counter + 1;

&#x20;   IF counter >= 10 THEN

&#x20;       LEAVE my\_loop;

&#x20;   END IF;

END LOOP my\_loop;

```



`LEAVE label` exits the loop. `ITERATE label` skips to the next iteration.



\---



\## Cursors



A \*\*cursor\*\* lets us process a result set row by row. This is useful when we need to perform logic on each row individually that can't be expressed in a single SQL statement.



\### The Standard Cursor Pattern



```sql

DELIMITER //



CREATE PROCEDURE process\_employees()

BEGIN

&#x20;   DECLARE done INT DEFAULT 0;

&#x20;   DECLARE emp\_name VARCHAR(100);

&#x20;   DECLARE emp\_salary DECIMAL(10,2);



&#x20;   DECLARE emp\_cursor CURSOR FOR

&#x20;       SELECT first\_name, salary FROM employees;



&#x20;   DECLARE CONTINUE HANDLER FOR NOT FOUND SET done = 1;



&#x20;   OPEN emp\_cursor;



&#x20;   read\_loop: LOOP

&#x20;       FETCH emp\_cursor INTO emp\_name, emp\_salary;

&#x20;       IF done THEN

&#x20;           LEAVE read\_loop;

&#x20;       END IF;



&#x20;       -- Do something with each row

&#x20;       INSERT INTO salary\_audit (name, salary, audited\_at)

&#x20;       VALUES (emp\_name, emp\_salary, NOW());

&#x20;   END LOOP read\_loop;



&#x20;   CLOSE emp\_cursor;

END //



DELIMITER ;

```



The pattern is always the same: declare a flag variable, declare the cursor, declare a `CONTINUE HANDLER FOR NOT FOUND` that sets the flag, then loop with `FETCH` until the flag trips.



\*\*Gotcha:\*\* `DECLARE` statements have a required ordering — variables first, then cursors, then handlers. MySQL will throw a syntax error if you declare them out of order.



\*\*Gotcha:\*\* Cursors are read-only and forward-only in MySQL. There's no scrolling backward or updating through the cursor.



\---



\## Error Handling



MySQL uses \*\*handlers\*\* to respond to conditions (errors, warnings, not-found).



\### Handler Syntax



```sql

DECLARE action HANDLER FOR condition statement;

```



\- \*\*action\*\*: `CONTINUE` (execute the handler statement, then continue) or `EXIT` (execute the handler statement, then exit the current `BEGIN...END` block).

\- \*\*condition\*\*: `SQLEXCEPTION`, `SQLWARNING`, `NOT FOUND`, a specific MySQL error number, or a named condition.



\### Practical Example



```sql

DELIMITER //



CREATE PROCEDURE safe\_insert(IN emp\_name VARCHAR(100), IN emp\_email VARCHAR(100))

BEGIN

&#x20;   DECLARE EXIT HANDLER FOR SQLEXCEPTION

&#x20;   BEGIN

&#x20;       ROLLBACK;

&#x20;       SELECT 'An error occurred. Transaction rolled back.' AS message;

&#x20;   END;



&#x20;   START TRANSACTION;



&#x20;   INSERT INTO employees (name, email) VALUES (emp\_name, emp\_email);

&#x20;   -- More operations...



&#x20;   COMMIT;

&#x20;   SELECT 'Insert successful.' AS message;

END //



DELIMITER ;

```



If any statement in the transaction throws an exception, the handler rolls back and exits the block.



\### Handling Specific Errors



```sql

DECLARE CONTINUE HANDLER FOR 1062

&#x20;   SET duplicate\_found = 1;

```



Error 1062 is a duplicate key violation. We can also define named conditions for readability:



```sql

DECLARE duplicate\_entry CONDITION FOR 1062;

DECLARE CONTINUE HANDLER FOR duplicate\_entry

&#x20;   SET duplicate\_found = 1;

```



\---



\## Triggers



A \*\*trigger\*\* is a stored program that fires automatically in response to an `INSERT`, `UPDATE`, or `DELETE` on a table.



\### Syntax



```sql

DELIMITER //



CREATE TRIGGER before\_employee\_update

BEFORE UPDATE ON employees

FOR EACH ROW

BEGIN

&#x20;   SET NEW.updated\_at = NOW();

END //



DELIMITER ;

```



\### Timing and Event



Each trigger specifies a timing (`BEFORE` or `AFTER`) and an event (`INSERT`, `UPDATE`, or `DELETE`). That gives six possible combinations per table.



\### OLD and NEW References



\- \*\*INSERT triggers\*\*: `NEW` contains the row being inserted. No `OLD`.

\- \*\*DELETE triggers\*\*: `OLD` contains the row being deleted. No `NEW`.

\- \*\*UPDATE triggers\*\*: Both `OLD` (before the change) and `NEW` (after the change) are available.



In a `BEFORE` trigger, we can modify `NEW` values to change what actually gets written. In an `AFTER` trigger, the write has already happened — `NEW` is read-only.



\### Audit Trail Example



```sql

DELIMITER //



CREATE TRIGGER after\_salary\_change

AFTER UPDATE ON employees

FOR EACH ROW

BEGIN

&#x20;   IF OLD.salary <> NEW.salary THEN

&#x20;       INSERT INTO salary\_log (employee\_id, old\_salary, new\_salary, changed\_at)

&#x20;       VALUES (OLD.employee\_id, OLD.salary, NEW.salary, NOW());

&#x20;   END IF;

END //



DELIMITER ;

```



\*\*Gotcha:\*\* A trigger cannot modify the same table it's triggered on — this will cause an error (no recursive triggers). If you need cascading logic, consider restructuring or using application-level code.



\---



\## Events



\*\*Events\*\* are scheduled tasks that the MySQL server runs automatically — essentially cron jobs inside the database.



\### Enabling the Event Scheduler



```sql

SET GLOBAL event\_scheduler = ON;

```



This must be enabled or events won't fire, regardless of how they're defined.



\### One-Time Event



```sql

CREATE EVENT cleanup\_temp\_data

ON SCHEDULE AT CURRENT\_TIMESTAMP + INTERVAL 1 HOUR

DO

&#x20;   DELETE FROM temp\_sessions WHERE created\_at < NOW() - INTERVAL 24 HOUR;

```



\### Recurring Event



```sql

DELIMITER //



CREATE EVENT daily\_archive

ON SCHEDULE EVERY 1 DAY

STARTS '2026-04-08 02:00:00'

DO

BEGIN

&#x20;   INSERT INTO orders\_archive

&#x20;   SELECT \* FROM orders WHERE status = 'completed' AND order\_date < CURDATE() - INTERVAL 90 DAY;



&#x20;   DELETE FROM orders WHERE status = 'completed' AND order\_date < CURDATE() - INTERVAL 90 DAY;

END //



DELIMITER ;

```



\### Managing Events



```sql

\-- View existing events

SHOW EVENTS;



\-- Disable without dropping

ALTER EVENT daily\_archive DISABLE;



\-- Drop

DROP EVENT IF EXISTS daily\_archive;

```



Events are useful for maintenance tasks like purging old data, refreshing summary tables, or rotating logs — things that would otherwise require an external scheduler.

