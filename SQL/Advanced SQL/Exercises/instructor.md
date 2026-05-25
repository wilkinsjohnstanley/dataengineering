# Solution for UDF exercise:

```SQL
DELIMITER //
 
CREATE FUNCTION calculate_shipping(
    tier VARCHAR(10),
    weight DECIMAL(6,2)
)
RETURNS DECIMAL(5,2)
DETERMINISTIC
BEGIN
    DECLARE cost DECIMAL(5,2);
 
    IF tier = 'Gold' THEN
        CASE
            WHEN weight <= 5  THEN SET cost = 0.00;
            WHEN weight <= 20 THEN SET cost = 4.99;
            ELSE SET cost = 9.99;
        END CASE;
    ELSEIF tier = 'Silver' THEN
        CASE
            WHEN weight <= 5  THEN SET cost = 2.99;
            WHEN weight <= 20 THEN SET cost = 7.99;
            ELSE SET cost = 14.99;
        END CASE;
    ELSE
        CASE
            WHEN weight <= 5  THEN SET cost = 5.99;
            WHEN weight <= 20 THEN SET cost = 12.99;
            ELSE SET cost = 19.99;
        END CASE;
    END IF;
 
    RETURN cost;
END //
 
DELIMITER ;

```

# Solution for SP exercise:

```SQL
DELIMITER //

CREATE PROCEDURE restock_warehouse(
    IN wh_id INT,
    OUT items_restocked INT
)
BEGIN
    DECLARE done INT DEFAULT 0;
    DECLARE v_inventory_id INT;
    DECLARE v_product_name VARCHAR(100);
    DECLARE v_current_stock INT;
    DECLARE v_restock_quantity INT;

    DECLARE inv_cursor CURSOR FOR
        SELECT inventory_id, product_name, current_stock, restock_quantity
        FROM inventory
        WHERE warehouse_id = wh_id
          AND current_stock < reorder_threshold;

    DECLARE CONTINUE HANDLER FOR NOT FOUND SET done = 1;

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        SET items_restocked = -1;
    END;

    SET items_restocked = 0;

    START TRANSACTION;

    OPEN inv_cursor;

    restock_loop: LOOP
        FETCH inv_cursor INTO v_inventory_id, v_product_name, v_current_stock, v_restock_quantity;
        IF done THEN
            LEAVE restock_loop;
        END IF;

        UPDATE inventory
        SET current_stock = v_restock_quantity
        WHERE inventory_id = v_inventory_id;

        INSERT INTO restock_log (inventory_id, warehouse_id, product_name, old_stock, new_stock, restocked_at)
        VALUES (v_inventory_id, wh_id, v_product_name, v_current_stock, v_restock_quantity, NOW());

        SET items_restocked = items_restocked + 1;
    END LOOP restock_loop;

    CLOSE inv_cursor;

    COMMIT;
END //

DELIMITER ;
```