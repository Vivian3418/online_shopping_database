-- Online shopping v4 | MySQL 8.0.16+ (enforced CHECK constraints).
-- Run the complete script in MySQL Workbench.
-- This version creates a SEPARATE schema to preserve the existing online_shopping DB.
-- Re-running the script preserves its existing tables and rows.
-- This is fresh-schema DDL, NOT an ALTER TABLE migration from V3.
-- V4 adds hierarchical categories; V3 split shipment behavior is retained.
-- One shipment represents one package; a shipment may contain many order items.
-- The application must validate status transitions and cumulative allocation quantity.

CREATE DATABASE IF NOT EXISTS online_shopping_v4
    DEFAULT CHARACTER SET utf8mb4
    DEFAULT COLLATE utf8mb4_unicode_ci;
USE online_shopping_v4;

-- 1. Customers
CREATE TABLE IF NOT EXISTS customer (
    customer_id INT AUTO_INCREMENT,
    first_name VARCHAR(50) NOT NULL,
    last_name VARCHAR(50) NOT NULL,
    email VARCHAR(100) NOT NULL,
    phone VARCHAR(20),
    created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    customer_status TINYINT UNSIGNED NOT NULL DEFAULT 1
        COMMENT '0: Inactive, 1: Active, 2: Suspended',
    CONSTRAINT ck_customer_status CHECK (customer_status IN (0, 1, 2)),
    PRIMARY KEY (customer_id),
    CONSTRAINT uk_customer_email UNIQUE (email)
) ENGINE = InnoDB;

-- 2. Categories: adjacency list (NULL parent = a root category).
CREATE TABLE IF NOT EXISTS category (
    category_id INT AUTO_INCREMENT PRIMARY KEY,
    parent_category_id INT NULL DEFAULT NULL,
    category_name VARCHAR(100) NOT NULL,
    description TEXT,
    category_status TINYINT UNSIGNED NOT NULL DEFAULT 1
        COMMENT '0: Inactive, 1: Active',
    -- Only root rows produce a non-NULL key. Not an import column.
    root_category_name VARCHAR(100) GENERATED ALWAYS AS
        (CASE WHEN parent_category_id IS NULL THEN category_name ELSE NULL END) VIRTUAL,
    CONSTRAINT ck_category_status CHECK (category_status IN (0, 1)),
    UNIQUE KEY uk_category_sibling (parent_category_id, category_name),
    UNIQUE KEY uk_category_root (root_category_name),
    CONSTRAINT fk_category_parent FOREIGN KEY (parent_category_id)
        REFERENCES category (category_id) ON DELETE RESTRICT ON UPDATE RESTRICT
) ENGINE = InnoDB;

-- Use validated, serialized application writes for category creation/reparenting
-- and product category assignment: reject self-parenting, cycles, and products
-- on non-leaf categories. Parent existence and sibling/root uniqueness are
-- enforced by the DDL; a foreign key alone does not enforce a tree.

-- 3. Customer addresses
CREATE TABLE IF NOT EXISTS address (
    address_id INT AUTO_INCREMENT PRIMARY KEY,
    customer_id INT NOT NULL,
    street VARCHAR(150) NOT NULL,
    city VARCHAR(50) NOT NULL,
    state VARCHAR(50) NOT NULL,
    zip_code VARCHAR(10) NOT NULL,
    address_status TINYINT UNSIGNED NOT NULL DEFAULT 1
        COMMENT '0: Inactive, 1: Active',
    CONSTRAINT ck_address_status CHECK (address_status IN (0, 1)),
    UNIQUE KEY uk_address_owner (customer_id, address_id),
    FOREIGN KEY (customer_id) REFERENCES customer (customer_id)
) ENGINE = InnoDB;

-- 4. Products: assign each product to one leaf category (application rule).
CREATE TABLE IF NOT EXISTS product (
    product_id INT AUTO_INCREMENT PRIMARY KEY,
    category_id INT NOT NULL,
    product_name VARCHAR(150) NOT NULL,
    price DECIMAL(10,2) NOT NULL,
    stock_quantity INT NOT NULL,
    description TEXT,
    product_status TINYINT UNSIGNED NOT NULL DEFAULT 1
        COMMENT '0: Inactive, 1: Active, 2: Discontinued',
    CONSTRAINT ck_product_status CHECK (product_status IN (0, 1, 2)),
    FOREIGN KEY (category_id) REFERENCES category (category_id)
) ENGINE = InnoDB;

-- 5. Orders: preserve v2 status codes; append Partially Shipped as code 6.
CREATE TABLE IF NOT EXISTS orders (
    order_id INT AUTO_INCREMENT PRIMARY KEY,
    customer_id INT NOT NULL,
    address_id INT NOT NULL,
    order_date DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    order_status TINYINT UNSIGNED NOT NULL DEFAULT 0
        COMMENT '0: Pending, 1: Confirmed, 2: Processing, 3: Shipped, 4: Delivered, 5: Cancelled, 6: Partially Shipped',
    CONSTRAINT ck_order_status CHECK (order_status IN (0, 1, 2, 3, 4, 5, 6)),
    FOREIGN KEY (customer_id) REFERENCES customer (customer_id),
    FOREIGN KEY (customer_id, address_id)
        REFERENCES address (customer_id, address_id)
) ENGINE = InnoDB;

-- 6. Order items: what the customer purchased.
-- The purchase price is retained, even when the product price later changes.
-- Tracking numbers are no longer stored here (one item can be split).
-- Insert an order and at least one item in the same application transaction.
CREATE TABLE IF NOT EXISTS order_item (
    order_id INT NOT NULL,
    product_id INT NOT NULL,
    quantity INT NOT NULL,
    unit_price DECIMAL(10,2) NOT NULL,
    CONSTRAINT ck_order_item_quantity CHECK (quantity > 0),
    PRIMARY KEY (order_id, product_id),
    FOREIGN KEY (order_id) REFERENCES orders (order_id),
    FOREIGN KEY (product_id) REFERENCES product (product_id)
) ENGINE = InnoDB;

-- 7. Payments: retain existing v2 assumption (at most one payment per order).
CREATE TABLE IF NOT EXISTS payment (
    payment_id INT AUTO_INCREMENT PRIMARY KEY,
    order_id INT NOT NULL UNIQUE,
    payment_method TINYINT UNSIGNED NOT NULL
        COMMENT '1: Credit card, 2: Debit card, 3: PayPal, 4: Bank transfer, 5: Cash, 6: Other',
    amount DECIMAL(10,2) NOT NULL,
    payment_status TINYINT UNSIGNED NOT NULL DEFAULT 0
        COMMENT '0: Pending, 1: Paid, 2: Failed, 3: Refunded, 4: Cancelled',
    payment_date DATETIME,
    CONSTRAINT ck_payment_method CHECK (payment_method IN (1, 2, 3, 4, 5, 6)),
    CONSTRAINT ck_payment_status CHECK (payment_status IN (0, 1, 2, 3, 4)),
    FOREIGN KEY (order_id) REFERENCES orders (order_id)
) ENGINE = InnoDB;

-- 8. Shipments: one row per package.
-- order_id is NOT UNIQUE: one order can have multiple packages.
-- A tracking number belongs to a package, not an order-item row.
CREATE TABLE IF NOT EXISTS shipment (
    shipment_id INT AUTO_INCREMENT PRIMARY KEY,
    order_id INT NOT NULL,
    carrier TINYINT UNSIGNED
        COMMENT '1: UPS, 2: FedEx, 3: USPS, 4: DHL, 5: Other; NULL: Not assigned',
    tracking_number VARCHAR(100)
        COMMENT 'Carrier tracking number for this package; NULL until assigned',
    shipped_date DATETIME,
    delivered_date DATETIME,
    shipment_status TINYINT UNSIGNED NOT NULL DEFAULT 0
        COMMENT '0: Pending, 1: Shipped, 2: In transit, 3: Delivered, 4: Exception, 5: Returned, 6: Cancelled',
    CONSTRAINT ck_shipment_carrier CHECK (carrier IN (1, 2, 3, 4, 5)),
    CONSTRAINT ck_shipment_status CHECK (shipment_status IN (0, 1, 2, 3, 4, 5, 6)),
    UNIQUE KEY uk_shipment_order (shipment_id, order_id),
    KEY idx_shipment_order_id (order_id),
    KEY idx_shipment_tracking (carrier, tracking_number),
    FOREIGN KEY (order_id) REFERENCES orders (order_id)
) ENGINE = InnoDB;

-- 9. Shipment items: which order items are allocated to each package.
-- shipped_quantity means the quantity assigned to this package, even if
-- the package is still Pending. Actual dispatch is indicated by shipment_status.
-- The composite keys ensure that both parent records belong to the same order.
CREATE TABLE IF NOT EXISTS shipment_item (
    shipment_id INT NOT NULL,
    order_id INT NOT NULL,
    product_id INT NOT NULL,
    shipped_quantity INT NOT NULL,
    CONSTRAINT ck_shipment_item_quantity CHECK (shipped_quantity > 0),
    PRIMARY KEY (shipment_id, order_id, product_id),
    KEY idx_shipment_item_order_product (order_id, product_id),
    CONSTRAINT fk_shipment_item_shipment
        FOREIGN KEY (shipment_id, order_id)
        REFERENCES shipment (shipment_id, order_id),
    CONSTRAINT fk_shipment_item_order_item
        FOREIGN KEY (order_id, product_id)
        REFERENCES order_item (order_id, product_id)
) ENGINE = InnoDB;

-- Allocation summary: cancelled packages do not reserve quantities.
-- Returned packages are still counted as original allocations.
-- Replacements/re-shipment after returns need additional business rules.
CREATE OR REPLACE VIEW v_order_item_allocation AS
SELECT
    oi.order_id,
    oi.product_id,
    oi.quantity AS ordered_quantity,
    COALESCE(SUM(CASE WHEN s.shipment_status <> 6
                      THEN si.shipped_quantity ELSE 0 END), 0) AS allocated_quantity,
    oi.quantity - COALESCE(SUM(CASE WHEN s.shipment_status <> 6
                      THEN si.shipped_quantity ELSE 0 END), 0) AS unallocated_quantity,
    COALESCE(SUM(CASE WHEN s.shipment_status = 3
                      THEN si.shipped_quantity ELSE 0 END), 0) AS delivered_quantity
FROM order_item AS oi
LEFT JOIN shipment_item AS si
    ON si.order_id = oi.order_id AND si.product_id = oi.product_id
LEFT JOIN shipment AS s
    ON s.shipment_id = si.shipment_id AND s.order_id = si.order_id
GROUP BY oi.order_id, oi.product_id, oi.quantity;

-- Optional safe insertion routine for a NEW package-item allocation.
-- Call outside an existing transaction. The routine owns its transaction.
-- All allocation writers must follow the same order_item row-lock protocol.
-- Direct INSERT/UPDATE, order-quantity changes, and shipment reactivation
-- must also be mediated by validated transactions; this is not a universal
-- database-level quantity constraint. Cancelled packages are excluded.
DROP PROCEDURE IF EXISTS add_shipment_item;
DELIMITER $$
CREATE PROCEDURE add_shipment_item(
    IN p_shipment_id INT,
    IN p_order_id INT,
    IN p_product_id INT,
    IN p_quantity INT
)
SQL SECURITY INVOKER
BEGIN
    DECLARE v_ordered INT DEFAULT NULL;
    DECLARE v_status TINYINT DEFAULT NULL;
    DECLARE v_allocated BIGINT DEFAULT 0;
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    IF p_quantity IS NULL OR p_quantity <= 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Allocation quantity must be positive';
    END IF;

    SET TRANSACTION ISOLATION LEVEL READ COMMITTED;
    START TRANSACTION;

    -- Serialize concurrent allocations of the same order item.
    SELECT quantity INTO v_ordered
    FROM order_item
    WHERE order_id = p_order_id AND product_id = p_product_id
    FOR UPDATE;

    IF v_ordered IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Order item does not exist';
    END IF;

    -- Confirm that the package belongs to this order and is still pending.
    SELECT shipment_status INTO v_status
    FROM shipment
    WHERE shipment_id = p_shipment_id AND order_id = p_order_id
    FOR UPDATE;

    IF v_status IS NULL OR v_status <> 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Package must belong to this order and be pending';
    END IF;

    SELECT COALESCE(SUM(si.shipped_quantity), 0) INTO v_allocated
    FROM shipment_item AS si
    JOIN shipment AS s
        ON s.shipment_id = si.shipment_id AND s.order_id = si.order_id
    WHERE si.order_id = p_order_id
      AND si.product_id = p_product_id
      AND s.shipment_status <> 6;

    IF v_allocated + p_quantity > v_ordered THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Allocation exceeds purchased quantity';
    END IF;

    INSERT INTO shipment_item (shipment_id, order_id, product_id, shipped_quantity)
    VALUES (p_shipment_id, p_order_id, p_product_id, p_quantity);

    COMMIT;
END$$
DELIMITER ;

-- Example after inserting actual customer, order, item and pending packages:
-- CALL add_shipment_item(801, 1001, 101, 2);
-- CALL add_shipment_item(802, 1001, 101, 3);
-- SELECT * FROM v_order_item_allocation WHERE order_id = 1001;
-- Actual ORDER status changes are managed by application workflow.

-- Example of a hierarchy traversal; paths are presentation values, not keys.
-- Application validation must prevent cycles. This example bounds display depth
-- and path width; choose limits appropriate to the actual catalog.
WITH RECURSIVE category_tree AS (
    SELECT category_id, parent_category_id, category_name, 1 AS category_level,
           CAST(category_name AS CHAR(4000)) AS category_path
    FROM category WHERE parent_category_id IS NULL
    UNION ALL
    SELECT c.category_id, c.parent_category_id, c.category_name,
           t.category_level + 1, CONCAT(t.category_path, ' / ', c.category_name)
    FROM category AS c JOIN category_tree AS t
        ON c.parent_category_id = t.category_id
    WHERE t.category_level < 30
)
SELECT category_id, category_level, category_path
FROM category_tree ORDER BY category_path;

SHOW FULL TABLES;
