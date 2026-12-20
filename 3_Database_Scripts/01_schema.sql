-- Online shopping | MySQL 8.0.16+ for enforced CHECK constraints.
-- Run the whole file in Workbench. Existing tables and rows are preserved.
-- Use a separate ALTER TABLE migration to change an existing definition.

CREATE DATABASE IF NOT EXISTS online_shopping
    DEFAULT CHARACTER SET utf8mb4
    DEFAULT COLLATE utf8mb4_unicode_ci;
USE online_shopping;

-- 1. Customers
CREATE TABLE IF NOT EXISTS customer (
    customer_id INT AUTO_INCREMENT,
    first_name VARCHAR(50) NOT NULL,
    last_name VARCHAR(50) NOT NULL,
    email VARCHAR(100) NOT NULL,
    phone VARCHAR(20),
    created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (customer_id),
    CONSTRAINT uk_customer_email UNIQUE (email)
) ENGINE = InnoDB;

-- 2. Categories
CREATE TABLE IF NOT EXISTS category (
    category_id INT AUTO_INCREMENT PRIMARY KEY,
    category_name VARCHAR(100) NOT NULL UNIQUE,
    description TEXT
) ENGINE = InnoDB;

-- 3. A customer may save several addresses.
CREATE TABLE IF NOT EXISTS address (
    address_id INT AUTO_INCREMENT PRIMARY KEY,
    customer_id INT NOT NULL,
    street VARCHAR(150) NOT NULL,
    city VARCHAR(50) NOT NULL,
    state VARCHAR(50) NOT NULL,
    zip_code VARCHAR(10) NOT NULL,
    UNIQUE KEY uk_address_owner (customer_id, address_id),
    FOREIGN KEY (customer_id) REFERENCES customer (customer_id)
) ENGINE = InnoDB;

-- 4. Each product belongs to one category.
CREATE TABLE IF NOT EXISTS product (
    product_id INT AUTO_INCREMENT PRIMARY KEY,
    category_id INT NOT NULL,
    product_name VARCHAR(150) NOT NULL,
    price DECIMAL(10,2) NOT NULL,
    stock_quantity INT NOT NULL,
    description TEXT,
    FOREIGN KEY (category_id) REFERENCES category (category_id),
    CHECK (price >= 0),
    CHECK (stock_quantity >= 0)
) ENGINE = InnoDB;

-- 5. The composite foreign key verifies ownership of the selected address.
CREATE TABLE IF NOT EXISTS orders (
    order_id INT AUTO_INCREMENT PRIMARY KEY,
    customer_id INT NOT NULL,
    address_id INT NOT NULL,
    order_date DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    order_status VARCHAR(30) NOT NULL,
    FOREIGN KEY (customer_id) REFERENCES customer (customer_id),
    FOREIGN KEY (customer_id, address_id)
        REFERENCES address (customer_id, address_id)
) ENGINE = InnoDB;

-- 6. Store the purchase price here so later product price changes are harmless.
-- At checkout, insert the order and at least one item in the same transaction.
-- The application must enforce the minimum of one item per order.
CREATE TABLE IF NOT EXISTS order_item (
    order_id INT NOT NULL,
    product_id INT NOT NULL,
    quantity INT NOT NULL,
    unit_price DECIMAL(10,2) NOT NULL,
    PRIMARY KEY (order_id, product_id),
    FOREIGN KEY (order_id) REFERENCES orders (order_id),
    FOREIGN KEY (product_id) REFERENCES product (product_id),
    CHECK (quantity > 0),
    CHECK (unit_price >= 0)
) ENGINE = InnoDB;

-- 7. At most one payment per order.
CREATE TABLE IF NOT EXISTS payment (
    payment_id INT AUTO_INCREMENT PRIMARY KEY,
    order_id INT NOT NULL UNIQUE,
    payment_method VARCHAR(30) NOT NULL,
    amount DECIMAL(10,2) NOT NULL,
    payment_status VARCHAR(30) NOT NULL,
    payment_date DATETIME,
    FOREIGN KEY (order_id) REFERENCES orders (order_id)
) ENGINE = InnoDB;

-- 8. At most one shipment per order.
CREATE TABLE IF NOT EXISTS shipment (
    shipment_id INT AUTO_INCREMENT PRIMARY KEY,
    order_id INT NOT NULL UNIQUE,
    tracking_number VARCHAR(100) UNIQUE,
    carrier VARCHAR(50),
    shipped_date DATETIME,
    delivered_date DATETIME,
    shipment_status VARCHAR(30) NOT NULL,
    FOREIGN KEY (order_id) REFERENCES orders (order_id)
) ENGINE = InnoDB;

-- Verify that all eight tables appear.
SHOW TABLES;
