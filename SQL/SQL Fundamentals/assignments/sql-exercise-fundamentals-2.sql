###########################################################
######### SQL Lab: WHERE, HAVING, LIMIT & SUBQUERIES ######
######### Theme: Restaurant Order Management        ########
###########################################################


###########################################################
################## CREATE FRESH DATABASE ##################
###########################################################
DROP DATABASE IF EXISTS restaurant_lab;
CREATE DATABASE restaurant_lab;

USE restaurant_lab;


CREATE TABLE menu_categories
(
    category_id     INT NOT NULL,
    category_name   VARCHAR(100),
    CONSTRAINT menu_categories_pk PRIMARY KEY (category_id)
);

CREATE TABLE menu_items
(
    item_id         INT NOT NULL,
    item_name       VARCHAR(200),
    category_id     INT NOT NULL,
    price           DECIMAL(6, 2),
    is_vegetarian   BOOLEAN DEFAULT FALSE,
    CONSTRAINT menu_items_pk PRIMARY KEY (item_id),
    CONSTRAINT menu_items_categories_fk FOREIGN KEY (category_id) REFERENCES menu_categories (category_id)
);

CREATE TABLE servers
(
    server_id       INT NOT NULL,
    first_name      VARCHAR(100),
    last_name       VARCHAR(100),
    hire_date       DATE,
    CONSTRAINT servers_pk PRIMARY KEY (server_id)
);

CREATE TABLE orders
(
    order_id        INT NOT NULL,
    server_id       INT NOT NULL,
    table_number    INT NOT NULL,
    order_date      DATE,
    CONSTRAINT orders_pk PRIMARY KEY (order_id),
    CONSTRAINT orders_servers_fk FOREIGN KEY (server_id) REFERENCES servers (server_id)
);

CREATE TABLE order_items
(
    order_item_id   INT AUTO_INCREMENT,
    order_id        INT NOT NULL,
    item_id         INT NOT NULL,
    quantity        INT DEFAULT 1,
    CONSTRAINT order_items_pk PRIMARY KEY (order_item_id),
    CONSTRAINT order_items_orders_fk FOREIGN KEY (order_id) REFERENCES orders (order_id),
    CONSTRAINT order_items_menu_fk FOREIGN KEY (item_id) REFERENCES menu_items (item_id)
);


###########################################################
################# POPULATE FRESH DATABASE #################
###########################################################

INSERT INTO menu_categories (category_id, category_name) VALUES
(1, 'Appetizers'),
(2, 'Entrees'),
(3, 'Desserts'),
(4, 'Beverages'),
(5, 'Sides');

INSERT INTO menu_items (item_id, item_name, category_id, price, is_vegetarian) VALUES
(101, 'Bruschetta',            1, 8.50,  TRUE),
(102, 'Calamari',              1, 11.00, FALSE),
(103, 'Stuffed Mushrooms',     1, 9.75,  TRUE),
(104, 'Grilled Salmon',        2, 22.00, FALSE),
(105, 'Chicken Parmesan',      2, 17.50, FALSE),
(106, 'Eggplant Lasagna',      2, 15.00, TRUE),
(107, 'Ribeye Steak',          2, 29.95, FALSE),
(108, 'Shrimp Scampi',         2, 19.75, FALSE),
(109, 'Tiramisu',              3, 8.00,  TRUE),
(110, 'Cheesecake',            3, 7.50,  TRUE),
(111, 'Chocolate Lava Cake',   3, 9.00,  TRUE),
(112, 'Iced Tea',              4, 3.00,  TRUE),
(113, 'Lemonade',              4, 3.50,  TRUE),
(114, 'Espresso',              4, 4.00,  TRUE),
(115, 'Garlic Bread',          5, 5.50,  TRUE),
(116, 'Caesar Salad',          5, 7.25,  TRUE),
(117, 'French Fries',          5, 4.75,  TRUE),
(118, 'Lobster Tail',          2, 34.00, FALSE);

INSERT INTO servers (server_id, first_name, last_name, hire_date) VALUES
(1, 'Maria',   'Gonzalez', '2022-03-15'),
(2, 'Kevin',   'Tran',     '2023-06-01'),
(3, 'Aisha',   'Patel',    '2021-11-20'),
(4, 'Derek',   'Johnson',  '2024-01-10'),
(5, 'Samantha','Lee',      '2023-09-05');

INSERT INTO orders (order_id, server_id, table_number, order_date) VALUES
(5001, 1, 3,  '2025-03-01'),
(5002, 2, 7,  '2025-03-01'),
(5003, 3, 1,  '2025-03-01'),
(5004, 1, 5,  '2025-03-02'),
(5005, 4, 2,  '2025-03-02'),
(5006, 3, 8,  '2025-03-02'),
(5007, 5, 4,  '2025-03-03'),
(5008, 2, 6,  '2025-03-03'),
(5009, 1, 3,  '2025-03-03'),
(5010, 3, 1,  '2025-03-04'),
(5011, 4, 9,  '2025-03-04'),
(5012, 5, 2,  '2025-03-04'),
(5013, 2, 7,  '2025-03-05'),
(5014, 1, 5,  '2025-03-05'),
(5015, 3, 10, '2025-03-05'),
(5016, 5, 4,  '2025-03-06'),
(5017, 4, 6,  '2025-03-06'),
(5018, 2, 3,  '2025-03-06');

INSERT INTO order_items (order_id, item_id, quantity) VALUES
(5001, 101, 1), (5001, 104, 2), (5001, 112, 2), (5001, 109, 1),
(5002, 102, 1), (5002, 105, 1), (5002, 117, 1), (5002, 113, 2),
(5003, 103, 2), (5003, 106, 1), (5003, 116, 1), (5003, 110, 2),
(5004, 107, 1), (5004, 115, 1), (5004, 114, 1), (5004, 111, 1),
(5005, 101, 1), (5005, 108, 2), (5005, 112, 1),
(5006, 118, 1), (5006, 116, 2), (5006, 109, 1), (5006, 113, 1),
(5007, 102, 2), (5007, 107, 1), (5007, 117, 2), (5007, 110, 1),
(5008, 106, 2), (5008, 103, 1), (5008, 114, 2), (5008, 111, 1),
(5009, 104, 1), (5009, 115, 1), (5009, 112, 3),
(5010, 105, 2), (5010, 101, 1), (5010, 113, 1), (5010, 109, 2),
(5011, 118, 2), (5011, 116, 1), (5011, 114, 1),
(5012, 108, 1), (5012, 102, 1), (5012, 117, 1), (5012, 110, 1),
(5013, 107, 1), (5013, 103, 1), (5013, 115, 2), (5013, 112, 1),
(5014, 106, 1), (5014, 104, 1), (5014, 113, 2), (5014, 111, 1),
(5015, 101, 2), (5015, 105, 1), (5015, 118, 1), (5015, 109, 1),
(5016, 102, 1), (5016, 108, 1), (5016, 116, 1), (5016, 114, 2),
(5017, 107, 2), (5017, 117, 1), (5017, 112, 2), (5017, 110, 1),
(5018, 103, 1), (5018, 106, 1), (5018, 115, 1), (5018, 113, 1);


###########################################################
#################### WARMUP QUERIES #######################
###########################################################
# These should feel familiar. Use them to explore the data.

# 1. Get all menu items that cost more than $10.

# 2. Get all orders placed on March 3rd, 2025.

# 3. Get the names of all vegetarian menu items, sorted by price descending.

# 4. Get the top 3 most expensive menu items.

# 5. Get the total number of orders each server has taken.
#    Order by number of orders descending.


###########################################################
################ WHERE vs HAVING PRACTICE #################
###########################################################

# 6. Get the total revenue per menu category.
#    Only include categories that brought in more than $100 total.

# 7. For each server, get the number of orders they handled.
#    Only include servers hired after 2022.
#    Only show servers who handled more than 2 orders.

# 8. Get the average price of items per category,
#    but exclude Beverages from the calculation.
#    Only show categories where the average price is above $8.

# 9. Get each table number and how many times it was sat (i.e., how many orders).
#    Only look at orders from March 3rd onward.
#    Only show tables that were sat more than once.

# 10. For non-vegetarian items only, find the total quantity sold per item.
#     Only show items where more than 3 were sold total.


###########################################################
################# LIMIT & OFFSET PRACTICE #################
###########################################################

# 11. Get the 5 cheapest menu items.

# 12. Get menu items ranked by price descending.
#     Show items 4 through 6 (i.e., skip the top 3).

# 13. Get the single highest-revenue order.
#     (revenue = SUM of price * quantity for that order)

# 14. For each server, get their total revenue generated.
#     Show only the top 2 servers.


###########################################################
################## SUBQUERY PRACTICE ######################
###########################################################

# 15. Get all menu items that cost more than the average menu item price.

# 16. Get the names of servers who have taken at least one order
#     at table 3. (Use a subquery, not a join.)

# 17. Get all orders where the total order value is above $50.
#     Hint: calculate order totals in a subquery or use HAVING.

# 18. Get the menu item(s) that have never been ordered.
#     (Use a subquery with NOT IN.)

# 19. Get the name and total revenue of the server who generated
#     the most revenue overall. (Use a subquery with LIMIT
#     to find the top server_id, then query for their info.)


###########################################################
##################### TEST YOUR SKILLS ####################
###########################################################

# 20. Get the top 3 menu items by total quantity sold,
#     but only consider non-vegetarian items from the Entrees category.
#     Show item name, total quantity, and total revenue for each.

# 21. Which server had the highest average order value?
#     Show their full name and average order value, rounded to 2 decimals.
#     (An order's value = sum of price * quantity for all its items.)

# 22. Get a "page" of 5 menu items sorted alphabetically,
#     starting from the 6th item. Show name, category name, and price.

# 23. Find every server who generated more total revenue than
#     the overall average revenue per server.
#     Show their name and total revenue.

# 24. The restaurant wants to cut the 3 lowest-selling menu items
#     (by total quantity ordered). Write a query to identify them.
#     If an item was never ordered, it should appear with 0 sold.