
-- 1) Create database and use it
DROP DATABASE IF EXISTS ecommerce;
CREATE DATABASE ecommerce CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
USE ecommerce;

-- 2) Tables
CREATE TABLE customers (
  customer_id INT AUTO_INCREMENT PRIMARY KEY,
  first_name VARCHAR(100),
  last_name VARCHAR(100),
  email VARCHAR(255) UNIQUE,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  country VARCHAR(100)
) ENGINE=InnoDB;

CREATE TABLE products (
  product_id INT AUTO_INCREMENT PRIMARY KEY,
  name VARCHAR(255),
  category VARCHAR(100),
  price DECIMAL(10,2) NOT NULL,
  stock_quantity INT DEFAULT 0
) ENGINE=InnoDB;

CREATE TABLE orders (
  order_id INT AUTO_INCREMENT PRIMARY KEY,
  customer_id INT NOT NULL,
  order_date TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  status VARCHAR(50),
  shipping_fee DECIMAL(8,2) DEFAULT 0,
  total_amount DECIMAL(12,2) NOT NULL,
  CONSTRAINT fk_orders_customer FOREIGN KEY (customer_id) REFERENCES customers(customer_id) ON DELETE CASCADE
) ENGINE=InnoDB;

CREATE TABLE order_items (
  order_item_id INT AUTO_INCREMENT PRIMARY KEY,
  order_id INT NOT NULL,
  product_id INT NOT NULL,
  quantity INT NOT NULL,
  unit_price DECIMAL(10,2) NOT NULL,
  -- MySQL 8 supports generated columns; use STORED so it can be indexed if needed
  line_total DECIMAL(12,2) AS (quantity * unit_price) STORED,
  CONSTRAINT fk_oi_order FOREIGN KEY (order_id) REFERENCES orders(order_id) ON DELETE CASCADE,
  CONSTRAINT fk_oi_product FOREIGN KEY (product_id) REFERENCES products(product_id) ON DELETE CASCADE
) ENGINE=InnoDB;

CREATE TABLE payments (
  payment_id INT AUTO_INCREMENT PRIMARY KEY,
  order_id INT NOT NULL,
  payment_date TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  amount DECIMAL(12,2) NOT NULL,
  method VARCHAR(50),
  CONSTRAINT fk_pay_order FOREIGN KEY (order_id) REFERENCES orders(order_id) ON DELETE CASCADE
) ENGINE=InnoDB;

CREATE TABLE reviews (
  review_id INT AUTO_INCREMENT PRIMARY KEY,
  product_id INT NOT NULL,
  customer_id INT NOT NULL,
  rating INT,
  review_text TEXT,
  review_date TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT fk_rev_prod FOREIGN KEY (product_id) REFERENCES products(product_id) ON DELETE CASCADE,
  CONSTRAINT fk_rev_cust FOREIGN KEY (customer_id) REFERENCES customers(customer_id) ON DELETE CASCADE,
  CHECK (rating BETWEEN 1 AND 5)
) ENGINE=InnoDB;

-- 3) Sample data (small set); add more rows as needed
INSERT INTO customers (first_name, last_name, email, country) VALUES
('Amit','Shah','amit@example.com','India'),
('Sara','Lee','sara@example.com','USA'),
('John','Doe','john.doe@example.com','UK'),
('Priya','Patel','priya@example.com','India'),
('Carlos','Garcia','carlos@example.com','Spain');

INSERT INTO products (name, category, price, stock_quantity) VALUES
('Wireless Mouse','Electronics',19.99,200),
('Running Shoes','Apparel',79.50,50),
('Coffee Mug','Home',9.99,500),
('Noise Cancelling Headphones','Electronics',129.99,30),
('Yoga Mat','Fitness',29.99,100);

-- Orders + order_items
INSERT INTO orders (customer_id, order_date, status, shipping_fee, total_amount) VALUES
(1,'2025-03-01 10:05:00','delivered',5.00,44.98),   -- Amit
(2,'2025-03-05 12:00:00','processing',0.00,89.49), -- Sara
(3,'2025-04-01 09:30:00','delivered',10.00,149.98),
(4,'2025-04-08 16:10:00','cancelled',0.00,0.00),
(5,'2025-04-10 11:20:00','delivered',3.00,33.98);

-- Insert order items for above orders (match order_id sequentially)
INSERT INTO order_items (order_id, product_id, quantity, unit_price) VALUES
(1, 1, 2, 19.99),    -- order 1: 2 x Wireless Mouse
(2, 2, 1, 79.50),    -- order 2: 1 x Running Shoes
(2, 3, 1, 9.99),     -- order 2: 1 x Coffee Mug
(3, 4, 1, 129.99),   -- order 3: 1 x Headphones
(3, 1, 1, 19.99),    -- order 3: 1 x Mouse
(5, 5, 1, 29.99),    -- order 5: Yoga Mat
(5, 3, 1, 9.99);     -- order 5: Coffee Mug

INSERT INTO payments (order_id, amount, method) VALUES
(1,44.98,'card'),
(2,89.49,'netbanking'),
(3,149.98,'card'),
(5,33.98,'upi');

INSERT INTO reviews (product_id, customer_id, rating, review_text) VALUES
(1,1,5,'Very good mouse for the price'),
(2,2,4,'Comfortable, size true'),
(4,3,5,'Excellent noise cancellation');

-- 4) Useful indexes for MySQL query performance
CREATE INDEX idx_orders_customer ON orders(customer_id);
CREATE INDEX idx_orders_order_date ON orders(order_date);
CREATE INDEX idx_oi_order ON order_items(order_id);
CREATE INDEX idx_oi_product ON order_items(product_id);
CREATE INDEX idx_products_category ON products(category);

-- 5) Views (MySQL) - customer lifetime metrics
DROP VIEW IF EXISTS vw_customer_lifetime;
CREATE VIEW vw_customer_lifetime AS
SELECT
  c.customer_id,
  CONCAT(c.first_name, ' ', c.last_name) AS customer_name,
  COUNT(o.order_id) AS total_orders,
  COALESCE(SUM(o.total_amount),0) AS total_spent,
  MAX(o.order_date) AS last_order_date
FROM customers c
LEFT JOIN orders o ON c.customer_id = o.customer_id
GROUP BY c.customer_id, customer_name;

-- 6) Example analysis queries (run these and capture screenshots)

-- Basic SELECT / WHERE / ORDER BY
-- A. Customers from India
SELECT customer_id, first_name, last_name, email, country, created_at
FROM customers
WHERE country = 'India'
ORDER BY created_at DESC;

-- B. Top 5 most expensive products
SELECT product_id, name, category, price
FROM products
ORDER BY price DESC
LIMIT 5;

-- Aggregates: revenue, counts, averages
-- C. Total revenue (sum of orders' total_amount)
SELECT COALESCE(SUM(total_amount),0) AS total_revenue FROM orders;

-- D. Orders per customer with total_spent
SELECT c.customer_id,
       CONCAT(c.first_name, ' ', c.last_name) AS customer_name,
       COUNT(o.order_id) AS orders_count,
       COALESCE(SUM(o.total_amount),0) AS total_spent
FROM customers c
LEFT JOIN orders o ON c.customer_id = o.customer_id
GROUP BY c.customer_id, customer_name
ORDER BY total_spent DESC;

-- E. Average Order Value (AOV)
SELECT ROUND(AVG(NULLIF(total_amount,0)),2) AS avg_order_value FROM orders;

-- ARPU (Average Revenue Per User)
SELECT
  ROUND(COALESCE(SUM(total_amount),0) / NULLIF(COUNT(DISTINCT customer_id),0),2) AS arpu
FROM orders;

-- JOINS
-- F. Order items joined to products and orders
SELECT oi.order_item_id, oi.order_id, o.order_date, p.product_id, p.name, oi.quantity, oi.unit_price, oi.line_total
FROM order_items oi
JOIN products p ON oi.product_id = p.product_id
JOIN orders o ON oi.order_id = o.order_id
ORDER BY o.order_date DESC;

-- G. All customers with their last order date (if any)
SELECT c.customer_id, CONCAT(c.first_name,' ',c.last_name) AS name, MAX(o.order_date) AS last_order_date
FROM customers c
LEFT JOIN orders o ON c.customer_id = o.customer_id
GROUP BY c.customer_id, name;

-- Subqueries
-- H. Products more expensive than average product price
SELECT product_id, name, price
FROM products
WHERE price > (SELECT AVG(price) FROM products);

-- I. Orders above customer's average order amount (correlated subquery)
SELECT o.order_id, o.customer_id, o.total_amount
FROM orders o
WHERE o.total_amount > (
  SELECT AVG(o2.total_amount) FROM orders o2 WHERE o2.customer_id = o.customer_id
);

-- Window-like approach 
-- J. Running total of revenue by order_date
SELECT order_id, order_date, total_amount,
       SUM(total_amount) OVER (ORDER BY order_date ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW) AS running_total
FROM orders
ORDER BY order_date;


-- K. Top 5 products by revenue
SELECT p.product_id, p.name, p.category,
       COALESCE(SUM(oi.quantity * oi.unit_price),0) AS product_revenue,
       COALESCE(SUM(oi.quantity),0) AS units_sold
FROM products p
LEFT JOIN order_items oi ON p.product_id = oi.product_id
GROUP BY p.product_id, p.name, p.category
ORDER BY product_revenue DESC
LIMIT 5;

-- Handling NULLs / Data cleanup examples
-- L. Show orders and safe total (ensure shipping_fee null-safe)
SELECT order_id,
       COALESCE(shipping_fee,0) AS shipping_fee_safe,
       total_amount
FROM orders;

