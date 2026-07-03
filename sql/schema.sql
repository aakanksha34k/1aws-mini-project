-- =========================================================
-- KuCL Mini Project - RDS (MySQL) Schema
-- Run this against your RDS instance to set up the demo tables.
-- Example:  mysql -h <RDS_HOST> -u <RDS_USER> -p < schema.sql
-- =========================================================

CREATE DATABASE IF NOT EXISTS kucl_mini_project
    CHARACTER SET utf8mb4
    COLLATE utf8mb4_unicode_ci;

USE kucl_mini_project;

-- Products catalog (structured, relational data -> good fit for RDS)
CREATE TABLE IF NOT EXISTS products (
    id          INT AUTO_INCREMENT PRIMARY KEY,
    name        VARCHAR(150)      NOT NULL,
    description TEXT              NULL,
    price       DECIMAL(10,2)     NOT NULL DEFAULT 0.00,
    stock_qty   INT               NOT NULL DEFAULT 0,
    category    VARCHAR(80)       NULL,
    created_at  TIMESTAMP         DEFAULT CURRENT_TIMESTAMP,
    updated_at  TIMESTAMP         DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
) ENGINE=InnoDB;

-- Orders (references products; user_id refers to the DynamoDB user's UUID/id, stored as string)
CREATE TABLE IF NOT EXISTS orders (
    id          INT AUTO_INCREMENT PRIMARY KEY,
    user_id     VARCHAR(64)       NOT NULL,     -- maps to DynamoDB KuCL_Users.user_id
    product_id  INT               NOT NULL,
    quantity    INT               NOT NULL DEFAULT 1,
    total_price DECIMAL(10,2)     NOT NULL,
    status      ENUM('PENDING','CONFIRMED','SHIPPED','DELIVERED','CANCELLED') DEFAULT 'PENDING',
    created_at  TIMESTAMP         DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (product_id) REFERENCES products(id) ON DELETE CASCADE
) ENGINE=InnoDB;

-- Sample seed data
INSERT INTO products (name, description, price, stock_qty, category) VALUES
('Wireless Mouse', 'Ergonomic 2.4GHz wireless mouse', 799.00, 120, 'Electronics'),
('Cotton T-Shirt', 'Unisex round-neck cotton t-shirt', 499.00, 300, 'Apparel'),
('Notebook Set',  'Pack of 3 ruled notebooks', 199.00, 500, 'Stationery');
