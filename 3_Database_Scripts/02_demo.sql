-- UTF-8. Run alone on a fresh practice schema. Stop on error and ROLLBACK.
SET NAMES utf8mb4;
USE online_shopping;
START TRANSACTION;
SET @seed = NOT EXISTS (SELECT 1 FROM customer)
 AND NOT EXISTS (SELECT 1 FROM category)
 AND NOT EXISTS (SELECT 1 FROM address)
 AND NOT EXISTS (SELECT 1 FROM product)
 AND NOT EXISTS (SELECT 1 FROM orders)
 AND NOT EXISTS (SELECT 1 FROM order_item)
 AND NOT EXISTS (SELECT 1 FROM payment)
 AND NOT EXISTS (SELECT 1 FROM shipment);

INSERT INTO customer (customer_id, first_name, last_name, email, phone, created_at)
SELECT 1,'Mia','Lin','mia@example.com',NULL,'2026-12-01 09:00:00' FROM DUAL WHERE @seed = 1;

INSERT INTO category (category_id, category_name, description)
SELECT 1,'Office Supplies',NULL FROM DUAL WHERE @seed = 1;

INSERT INTO address (address_id, customer_id, street, city, state, zip_code)
SELECT 1,1,'10 Sample Lane','Davis','CA','95616' FROM DUAL WHERE @seed = 1;

INSERT INTO product (product_id, category_id, product_name, price, stock_quantity, description)
SELECT 1,1,'Mouse',29.00,12,NULL FROM DUAL WHERE @seed = 1
UNION ALL
SELECT 2,1,'Keyboard',80.00,8,NULL FROM DUAL WHERE @seed = 1;

INSERT INTO orders (order_id, customer_id, address_id, order_date, order_status)
SELECT 101,1,1,'2026-12-02 10:00:00','shipped' FROM DUAL WHERE @seed = 1
UNION ALL
SELECT 102,1,1,'2026-12-03 11:00:00','pending' FROM DUAL WHERE @seed = 1;

INSERT INTO order_item (order_id, product_id, quantity, unit_price)
SELECT 101,1,2,25.00 FROM DUAL WHERE @seed = 1
UNION ALL
SELECT 101,2,1,80.00 FROM DUAL WHERE @seed = 1
UNION ALL
SELECT 102,1,1,29.00 FROM DUAL WHERE @seed = 1;

INSERT INTO payment (payment_id, order_id, payment_method, amount, payment_status, payment_date)
SELECT 1,101,'card',130.00,'paid','2026-12-02 10:05:00' FROM DUAL WHERE @seed = 1;

INSERT INTO shipment (shipment_id, order_id, tracking_number, carrier, shipped_date, delivered_date, shipment_status)
SELECT 1,101,'DEMO-101','Demo Express','2026-12-02 15:00:00',NULL,'in_transit' FROM DUAL WHERE @seed = 1;

COMMIT;
SELECT @seed AS inserted_demo;
SELECT o.order_id, o.order_status,
       SUM(i.quantity * i.unit_price) AS subtotal,
       p.amount, p.payment_status, s.shipment_status
FROM orders AS o
JOIN order_item AS i ON i.order_id = o.order_id
LEFT JOIN payment AS p ON p.order_id = o.order_id
LEFT JOIN shipment AS s ON s.order_id = o.order_id
GROUP BY o.order_id, o.order_status, p.amount,
         p.payment_status, s.shipment_status
ORDER BY o.order_id;
