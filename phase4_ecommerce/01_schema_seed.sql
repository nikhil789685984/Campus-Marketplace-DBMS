-- Phase 4: E-Commerce Order & Inventory Management System
-- Run this file first in MySQL Workbench.
CREATE DATABASE IF NOT EXISTS phase4_ecommerce;
USE phase4_ecommerce;

CREATE TABLE IF NOT EXISTS customers (
    customer_id INT AUTO_INCREMENT PRIMARY KEY,
    full_name VARCHAR(100) NOT NULL,
    email VARCHAR(120) UNIQUE NOT NULL,
    tier ENUM('STANDARD', 'SILVER', 'GOLD') DEFAULT 'STANDARD',
    total_spent DECIMAL(12,2) NOT NULL DEFAULT 0.00
);

CREATE TABLE IF NOT EXISTS products (
    product_id INT AUTO_INCREMENT PRIMARY KEY,
    sku VARCHAR(40) UNIQUE NOT NULL,
    product_name VARCHAR(120) NOT NULL,
    unit_price DECIMAL(10,2) NOT NULL CHECK (unit_price >= 0),
    stock_qty INT NOT NULL DEFAULT 0 CHECK (stock_qty >= 0),
    reorder_level INT NOT NULL DEFAULT 10
);

CREATE TABLE IF NOT EXISTS orders (
    order_id INT AUTO_INCREMENT PRIMARY KEY,
    customer_id INT NOT NULL,
    order_date DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    status ENUM('PENDING','CONFIRMED','CANCELLED') DEFAULT 'PENDING',
    subtotal DECIMAL(12,2) NOT NULL DEFAULT 0.00,
    discount_amount DECIMAL(12,2) NOT NULL DEFAULT 0.00,
    total_amount DECIMAL(12,2) NOT NULL DEFAULT 0.00,
    CONSTRAINT fk_orders_customer FOREIGN KEY (customer_id) REFERENCES customers(customer_id)
);

CREATE TABLE IF NOT EXISTS order_items (
    order_item_id INT AUTO_INCREMENT PRIMARY KEY,
    order_id INT NOT NULL,
    product_id INT NOT NULL,
    quantity INT NOT NULL CHECK (quantity > 0),
    unit_price DECIMAL(10,2) NOT NULL CHECK (unit_price >= 0),
    CONSTRAINT fk_items_order FOREIGN KEY (order_id) REFERENCES orders(order_id),
    CONSTRAINT fk_items_product FOREIGN KEY (product_id) REFERENCES products(product_id)
);

CREATE TABLE IF NOT EXISTS audit_log (
    audit_id INT AUTO_INCREMENT PRIMARY KEY,
    table_name VARCHAR(50) NOT NULL,
    record_id INT NOT NULL,
    action_type VARCHAR(30) NOT NULL,
    details VARCHAR(255),
    logged_at DATETIME DEFAULT CURRENT_TIMESTAMP
);

-- Small reproducible demo dataset. Existing IDs are not assumed.
INSERT INTO customers (full_name,email,tier,total_spent)
SELECT 'Aarav Sharma','aarav@example.com','STANDARD',12000.00
WHERE NOT EXISTS (SELECT 1 FROM customers WHERE email='aarav@example.com');
INSERT INTO customers (full_name,email,tier,total_spent)
SELECT 'Diya Verma','diya@example.com','SILVER',32000.00
WHERE NOT EXISTS (SELECT 1 FROM customers WHERE email='diya@example.com');
INSERT INTO customers (full_name,email,tier,total_spent)
SELECT 'Kabir Singh','kabir@example.com','GOLD',80000.00
WHERE NOT EXISTS (SELECT 1 FROM customers WHERE email='kabir@example.com');

INSERT INTO products (sku,product_name,unit_price,stock_qty,reorder_level)
SELECT 'KB-01','Mechanical Keyboard',3500.00,25,10
WHERE NOT EXISTS (SELECT 1 FROM products WHERE sku='KB-01');
INSERT INTO products (sku,product_name,unit_price,stock_qty,reorder_level)
SELECT 'MS-02','Wireless Mouse',1200.00,6,10
WHERE NOT EXISTS (SELECT 1 FROM products WHERE sku='MS-02');
INSERT INTO products (sku,product_name,unit_price,stock_qty,reorder_level)
SELECT 'MN-03','27-inch IPS Monitor',18000.00,12,5
WHERE NOT EXISTS (SELECT 1 FROM products WHERE sku='MN-03');

-- Create a fresh pending order for procedure demonstrations.
INSERT INTO orders (customer_id,status,subtotal,discount_amount,total_amount)
SELECT customer_id,'PENDING',0.00,0.00,0.00
FROM customers WHERE email='aarav@example.com'
AND NOT EXISTS (
    SELECT 1 FROM orders o
    JOIN customers c ON c.customer_id=o.customer_id
    WHERE c.email='aarav@example.com' AND o.status='PENDING'
);
