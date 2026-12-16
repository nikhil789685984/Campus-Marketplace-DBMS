-- Phase 4: two triggers
USE phase4_ecommerce;
DELIMITER //

DROP TRIGGER IF EXISTS trg_products_before_update_validate//
CREATE TRIGGER trg_products_before_update_validate
BEFORE UPDATE ON products
FOR EACH ROW
BEGIN
    IF NEW.stock_qty<0 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT='Trigger blocked update: stock_qty cannot be negative';
    END IF;
    IF NEW.unit_price<0 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT='Trigger blocked update: unit_price cannot be negative';
    END IF;
    IF NEW.unit_price<>OLD.unit_price THEN
        INSERT INTO audit_log(table_name,record_id,action_type,details)
        VALUES('products',OLD.product_id,'PRICE_CHANGE',
               CONCAT('Price changed from ',OLD.unit_price,' to ',NEW.unit_price));
    END IF;
END//

DROP TRIGGER IF EXISTS trg_orders_after_insert_audit//
CREATE TRIGGER trg_orders_after_insert_audit
AFTER INSERT ON orders
FOR EACH ROW
BEGIN
    IF NEW.total_amount<0 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT='Trigger error: order total_amount cannot be negative';
    END IF;
    INSERT INTO audit_log(table_name,record_id,action_type,details)
    VALUES('orders',NEW.order_id,'ORDER_CREATED',
           CONCAT('Customer ',NEW.customer_id,' created order with status ',
                  NEW.status,' and total ',NEW.total_amount));
END//
DELIMITER ;

-- Example tests:
-- UPDATE products SET unit_price=1600.00 WHERE product_id=2;
-- UPDATE products SET stock_qty=-5 WHERE product_id=2; -- expected to be rejected
