DROP TABLE IF EXISTS raw_sales;

CREATE TABLE raw_sales (
    transaction_id      VARCHAR(20),
    transaction_date    DATE,
    line_item_number    INT,
    customer_id         VARCHAR(20),
    customer_name       VARCHAR(100),
    customer_email      VARCHAR(100),
    customer_city       VARCHAR(50),
    customer_state      VARCHAR(2),
    customer_loyalty_tier VARCHAR(20),
    customer_signup_date DATE,
    product_id          VARCHAR(20),
    product_name        VARCHAR(100),
    product_brand       VARCHAR(50),
    product_category    VARCHAR(50),
    product_subcategory VARCHAR(50),
    product_department  VARCHAR(50),
    store_id            VARCHAR(20),
    store_name          VARCHAR(100),
    store_city          VARCHAR(50),
    store_state         VARCHAR(2),
    store_region        VARCHAR(20),
    store_type          VARCHAR(20),
    employee_id         VARCHAR(20),
    employee_name       VARCHAR(100),
    employee_role       VARCHAR(50),
    quantity_sold       INT,
    unit_price          DECIMAL(10,2),
    discount_amount     DECIMAL(10,2),
    total_revenue       DECIMAL(10,2)
);

INSERT INTO raw_sales VALUES
('TXN-001', '2025-01-15', 1, 'CUST-5001', 'Jane Miller', 'jane.m@email.com', 'New York', 'NY', 'Gold', '2021-03-15', 'SKU-1001', 'Wireless Earbuds', 'SoundCo', 'Audio', 'Headphones', 'Electronics', 'STR-01', 'Downtown Manhattan', 'New York', 'NY', 'Northeast', 'Flagship', 'EMP-101', 'Alex Rivera', 'Cashier', 2, 29.99, 5.00, 54.98),
('TXN-001', '2025-01-15', 2, 'CUST-5001', 'Jane Miller', 'jane.m@email.com', 'New York', 'NY', 'Gold', '2021-03-15', 'SKU-1002', 'Bluetooth Speaker', 'SoundCo', 'Audio', 'Speakers', 'Electronics', 'STR-01', 'Downtown Manhattan', 'New York', 'NY', 'Northeast', 'Flagship', 'EMP-101', 'Alex Rivera', 'Cashier', 1, 149.99, 0.00, 149.99),

('TXN-002', '2025-01-16', 1, 'CUST-5002', 'Tom Chen', 'tom.c@email.com', 'Minneapolis', 'MN', 'Silver', '2022-08-01', 'SKU-2001', 'Cotton T-Shirt', 'BasicWear', 'Tops', 'T-Shirts', 'Apparel', 'STR-02', 'Mall of America', 'Bloomington', 'MN', 'Midwest', 'Standard', 'EMP-102', 'Kim Park', 'Cashier', 3, 9.99, 0.00, 29.97),

('TXN-003', '2025-01-16', 1, 'CUST-5003', 'Sara Lopez', 'sara.l@email.com', 'New York', 'NY', 'Bronze', '2024-01-10', 'SKU-1001', 'Wireless Earbuds', 'SoundCo', 'Audio', 'Headphones', 'Electronics', 'STR-03', 'Brooklyn Heights', 'New York', 'NY', 'Northeast', 'Standard', 'EMP-103', 'Jordan Bell', 'Associate', 1, 29.99, 3.00, 26.99),
('TXN-003', '2025-01-16', 2, 'CUST-5003', 'Sara Lopez', 'sara.l@email.com', 'New York', 'NY', 'Bronze', '2024-01-10', 'SKU-3001', 'Running Shoes', 'StridePro', 'Footwear', 'Athletic', 'Apparel', 'STR-03', 'Brooklyn Heights', 'New York', 'NY', 'Northeast', 'Standard', 'EMP-103', 'Jordan Bell', 'Associate', 1, 89.99, 10.00, 79.99),
('TXN-003', '2025-01-16', 3, 'CUST-5003', 'Sara Lopez', 'sara.l@email.com', 'New York', 'NY', 'Bronze', '2024-01-10', 'SKU-2002', 'Denim Jacket', 'UrbanEdge', 'Outerwear', 'Jackets', 'Apparel', 'STR-03', 'Brooklyn Heights', 'New York', 'NY', 'Northeast', 'Standard', 'EMP-103', 'Jordan Bell', 'Associate', 1, 65.00, 0.00, 65.00),

('TXN-004', '2025-01-18', 1, 'CUST-5001', 'Jane Miller', 'jane.m@email.com', 'New York', 'NY', 'Gold', '2021-03-15', 'SKU-4001', 'Yoga Mat', 'FlexFit', 'Fitness', 'Mats', 'Sports', 'STR-03', 'Brooklyn Heights', 'New York', 'NY', 'Northeast', 'Standard', 'EMP-103', 'Jordan Bell', 'Associate', 1, 34.99, 0.00, 34.99),
('TXN-004', '2025-01-18', 2, 'CUST-5001', 'Jane Miller', 'jane.m@email.com', 'New York', 'NY', 'Gold', '2021-03-15', 'SKU-2001', 'Cotton T-Shirt', 'BasicWear', 'Tops', 'T-Shirts', 'Apparel', 'STR-03', 'Brooklyn Heights', 'New York', 'NY', 'Northeast', 'Standard', 'EMP-103', 'Jordan Bell', 'Associate', 2, 9.99, 0.00, 19.98),

('TXN-005', '2025-01-19', 1, 'CUST-5004', 'Marcus Webb', 'marcus.w@email.com', 'Houston', 'TX', 'Gold', '2020-11-22', 'SKU-1002', 'Bluetooth Speaker', 'SoundCo', 'Audio', 'Speakers', 'Electronics', 'STR-04', 'Galleria Houston', 'Houston', 'TX', 'South', 'Flagship', 'EMP-104', 'Dana Cruz', 'Cashier', 2, 149.99, 15.00, 284.98),
('TXN-005', '2025-01-19', 2, 'CUST-5004', 'Marcus Webb', 'marcus.w@email.com', 'Houston', 'TX', 'Gold', '2020-11-22', 'SKU-5001', 'Phone Case', 'ShieldTech', 'Accessories', 'Cases', 'Electronics', 'STR-04', 'Galleria Houston', 'Houston', 'TX', 'South', 'Flagship', 'EMP-104', 'Dana Cruz', 'Cashier', 1, 19.99, 0.00, 19.99),

('TXN-006', '2025-01-20', 1, 'CUST-5002', 'Tom Chen', 'tom.c@email.com', 'Minneapolis', 'MN', 'Silver', '2022-08-01', 'SKU-3001', 'Running Shoes', 'StridePro', 'Footwear', 'Athletic', 'Apparel', 'STR-02', 'Mall of America', 'Bloomington', 'MN', 'Midwest', 'Standard', 'EMP-102', 'Kim Park', 'Cashier', 1, 89.99, 0.00, 89.99),
('TXN-006', '2025-01-20', 2, 'CUST-5002', 'Tom Chen', 'tom.c@email.com', 'Minneapolis', 'MN', 'Silver', '2022-08-01', 'SKU-4002', 'Resistance Bands', 'FlexFit', 'Fitness', 'Accessories', 'Sports', 'STR-02', 'Mall of America', 'Bloomington', 'MN', 'Midwest', 'Standard', 'EMP-102', 'Kim Park', 'Cashier', 2, 14.99, 0.00, 29.98),

('TXN-007', '2025-01-21', 1, 'CUST-5005', 'Lisa Pham', 'lisa.p@email.com', 'Jersey City', 'NJ', 'Bronze', '2025-01-21', 'SKU-2002', 'Denim Jacket', 'UrbanEdge', 'Outerwear', 'Jackets', 'Apparel', 'STR-01', 'Downtown Manhattan', 'New York', 'NY', 'Northeast', 'Flagship', 'EMP-101', 'Alex Rivera', 'Cashier', 1, 65.00, 0.00, 65.00),
('TXN-007', '2025-01-21', 2, 'CUST-5005', 'Lisa Pham', 'lisa.p@email.com', 'Jersey City', 'NJ', 'Bronze', '2025-01-21', 'SKU-2003', 'Wool Sweater', 'UrbanEdge', 'Tops', 'Sweaters', 'Apparel', 'STR-01', 'Downtown Manhattan', 'New York', 'NY', 'Northeast', 'Flagship', 'EMP-101', 'Alex Rivera', 'Cashier', 1, 55.00, 5.00, 50.00),

('TXN-008', '2025-01-22', 1, 'CUST-5004', 'Marcus Webb', 'marcus.w@email.com', 'Houston', 'TX', 'Gold', '2020-11-22', 'SKU-1001', 'Wireless Earbuds', 'SoundCo', 'Audio', 'Headphones', 'Electronics', 'STR-04', 'Galleria Houston', 'Houston', 'TX', 'South', 'Flagship', 'EMP-105', 'Ray Simmons', 'Associate', 3, 29.99, 5.00, 84.97),

('TXN-009', '2025-01-23', 1, 'CUST-5003', 'Sara Lopez', 'sara.l@email.com', 'New York', 'NY', 'Bronze', '2024-01-10', 'SKU-5001', 'Phone Case', 'ShieldTech', 'Accessories', 'Cases', 'Electronics', 'STR-01', 'Downtown Manhattan', 'New York', 'NY', 'Northeast', 'Flagship', 'EMP-101', 'Alex Rivera', 'Cashier', 2, 19.99, 0.00, 39.98),
('TXN-009', '2025-01-23', 2, 'CUST-5003', 'Sara Lopez', 'sara.l@email.com', 'New York', 'NY', 'Bronze', '2024-01-10', 'SKU-4001', 'Yoga Mat', 'FlexFit', 'Fitness', 'Mats', 'Sports', 'STR-01', 'Downtown Manhattan', 'New York', 'NY', 'Northeast', 'Flagship', 'EMP-101', 'Alex Rivera', 'Cashier', 1, 34.99, 0.00, 34.99),

('TXN-010', '2025-01-24', 1, 'CUST-5001', 'Jane Miller', 'jane.m@email.com', 'New York', 'NY', 'Gold', '2021-03-15', 'SKU-1002', 'Bluetooth Speaker', 'SoundCo', 'Audio', 'Speakers', 'Electronics', 'STR-04', 'Galleria Houston', 'Houston', 'TX', 'South', 'Flagship', 'EMP-104', 'Dana Cruz', 'Cashier', 1, 149.99, 20.00, 129.99),

('TXN-011', '2025-01-25', 1, 'CUST-5002', 'Tom Chen', 'tom.c@email.com', 'Minneapolis', 'MN', 'Silver', '2022-08-01', 'SKU-2002', 'Denim Jacket', 'UrbanEdge', 'Outerwear', 'Jackets', 'Apparel', 'STR-02', 'Mall of America', 'Bloomington', 'MN', 'Midwest', 'Standard', 'EMP-102', 'Kim Park', 'Cashier', 1, 65.00, 0.00, 65.00),

('TXN-012', '2025-01-26', 1, 'CUST-5005', 'Lisa Pham', 'lisa.p@email.com', 'Jersey City', 'NJ', 'Bronze', '2025-01-21', 'SKU-3001', 'Running Shoes', 'StridePro', 'Footwear', 'Athletic', 'Apparel', 'STR-01', 'Downtown Manhattan', 'New York', 'NY', 'Northeast', 'Flagship', 'EMP-101', 'Alex Rivera', 'Cashier', 1, 89.99, 0.00, 89.99),
('TXN-012', '2025-01-26', 2, 'CUST-5005', 'Lisa Pham', 'lisa.p@email.com', 'Jersey City', 'NJ', 'Bronze', '2025-01-21', 'SKU-4002', 'Resistance Bands', 'FlexFit', 'Fitness', 'Accessories', 'Sports', 'STR-01', 'Downtown Manhattan', 'New York', 'NY', 'Northeast', 'Flagship', 'EMP-101', 'Alex Rivera', 'Cashier', 1, 14.99, 0.00, 14.99),
('TXN-012', '2025-01-26', 3, 'CUST-5005', 'Lisa Pham', 'lisa.p@email.com', 'Jersey City', 'NJ', 'Bronze', '2025-01-21', 'SKU-4001', 'Yoga Mat', 'FlexFit', 'Fitness', 'Mats', 'Sports', 'STR-01', 'Downtown Manhattan', 'New York', 'NY', 'Northeast', 'Flagship', 'EMP-101', 'Alex Rivera', 'Cashier', 1, 34.99, 5.00, 29.99),

('TXN-013', '2025-01-27', 1, 'CUST-5004', 'Marcus Webb', 'marcus.w@email.com', 'Houston', 'TX', 'Gold', '2020-11-22', 'SKU-2001', 'Cotton T-Shirt', 'BasicWear', 'Tops', 'T-Shirts', 'Apparel', 'STR-04', 'Galleria Houston', 'Houston', 'TX', 'South', 'Flagship', 'EMP-105', 'Ray Simmons', 'Associate', 4, 9.99, 0.00, 39.96),

('TXN-014', '2025-01-28', 1, 'CUST-5003', 'Sara Lopez', 'sara.l@email.com', 'New York', 'NY', 'Bronze', '2024-01-10', 'SKU-1002', 'Bluetooth Speaker', 'SoundCo', 'Audio', 'Speakers', 'Electronics', 'STR-03', 'Brooklyn Heights', 'New York', 'NY', 'Northeast', 'Standard', 'EMP-103', 'Jordan Bell', 'Associate', 1, 149.99, 0.00, 149.99),
('TXN-014', '2025-01-28', 2, 'CUST-5003', 'Sara Lopez', 'sara.l@email.com', 'New York', 'NY', 'Bronze', '2024-01-10', 'SKU-1001', 'Wireless Earbuds', 'SoundCo', 'Audio', 'Headphones', 'Electronics', 'STR-03', 'Brooklyn Heights', 'New York', 'NY', 'Northeast', 'Standard', 'EMP-103', 'Jordan Bell', 'Associate', 1, 29.99, 0.00, 29.99),

('TXN-015', '2025-01-29', 1, 'CUST-5001', 'Jane Miller', 'jane.m@email.com', 'New York', 'NY', 'Gold', '2021-03-15', 'SKU-2003', 'Wool Sweater', 'UrbanEdge', 'Tops', 'Sweaters', 'Apparel', 'STR-01', 'Downtown Manhattan', 'New York', 'NY', 'Northeast', 'Flagship', 'EMP-101', 'Alex Rivera', 'Cashier', 1, 55.00, 0.00, 55.00),
('TXN-015', '2025-01-29', 2, 'CUST-5001', 'Jane Miller', 'jane.m@email.com', 'New York', 'NY', 'Gold', '2021-03-15', 'SKU-3001', 'Running Shoes', 'StridePro', 'Footwear', 'Athletic', 'Apparel', 'STR-01', 'Downtown Manhattan', 'New York', 'NY', 'Northeast', 'Flagship', 'EMP-101', 'Alex Rivera', 'Cashier', 1, 89.99, 10.00, 79.99);