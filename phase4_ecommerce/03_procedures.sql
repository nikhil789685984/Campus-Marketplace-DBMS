-- Phase 4: two transactional stored procedures
USE phase4_ecommerce;
DELIMITER //

DROP PROCEDURE IF EXISTS sp_place_order_item//
CREATE PROCEDURE sp_place_order_item(
    IN p_order_id INT,
    IN p_product_id INT,
    IN p_quantity INT,
    OUT p_new_order_total DECIMAL(12,2)
)
BEGIN
    DECLARE v_status ENUM('PENDING','CONFIRMED','CANCELLED');
    DECLARE v_customer_id INT;
    DECLARE v_old_total DECIMAL(12,2);
    DECLARE v_row_count INT DEFAULT 0;
    DECLARE v_tier ENUM('STANDARD','SILVER','GOLD');
    DECLARE v_price DECIMAL(10,2);
    DECLARE v_stock INT;
    DECLARE v_subtotal DECIMAL(12,2);
    DECLARE v_discount DECIMAL(12,2);
    DECLARE v_sqlstate VARCHAR(5) DEFAULT '00000';
    DECLARE v_err_msg VARCHAR(255) DEFAULT '';

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        GET DIAGNOSTICS CONDITION 1
            v_sqlstate=RETURNED_SQLSTATE, v_err_msg=MESSAGE_TEXT;
        ROLLBACK;
        SET p_new_order_total=NULL;
        SELECT CONCAT('Order item failed [',v_sqlstate,']: ',v_err_msg) AS error_message;
    END;

    SET p_new_order_total=NULL;
    IF p_quantity IS NULL OR p_quantity<=0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Quantity must be greater than zero';
    END IF;

    START TRANSACTION;
    SELECT COUNT(*) INTO v_row_count FROM orders WHERE order_id=p_order_id;
    IF v_row_count=0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Order ID does not exist';
    END IF;
    SELECT status,customer_id,total_amount INTO v_status,v_customer_id,v_old_total
    FROM orders WHERE order_id=p_order_id FOR UPDATE;
    IF v_status='CANCELLED' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Cannot add items to a CANCELLED order';
    END IF;

    SELECT COUNT(*) INTO v_row_count FROM products WHERE product_id=p_product_id;
    IF v_row_count=0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Product ID does not exist';
    END IF;
    SELECT unit_price,stock_qty INTO v_price,v_stock
    FROM products WHERE product_id=p_product_id FOR UPDATE;
    IF v_stock<p_quantity THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Insufficient stock';
    END IF;

    SELECT tier INTO v_tier FROM customers WHERE customer_id=v_customer_id;
    INSERT INTO order_items(order_id,product_id,quantity,unit_price)
    VALUES(p_order_id,p_product_id,p_quantity,v_price);
    UPDATE products SET stock_qty=stock_qty-p_quantity WHERE product_id=p_product_id;

    SELECT COALESCE(SUM(quantity*unit_price),0.00)
    INTO v_subtotal FROM order_items WHERE order_id=p_order_id;
    SET v_discount=fn_calculate_tier_discount(v_subtotal,v_tier);
    UPDATE orders
    SET subtotal=v_subtotal,discount_amount=v_discount,total_amount=v_subtotal-v_discount
    WHERE order_id=p_order_id;

    SET p_new_order_total=v_subtotal-v_discount;
    UPDATE customers
    SET total_spent=GREATEST(0,total_spent+(p_new_order_total-COALESCE(v_old_total,0.00)))
    WHERE customer_id=v_customer_id;
    COMMIT;
END//

DROP PROCEDURE IF EXISTS sp_cancel_order_and_restore_stock//
CREATE PROCEDURE sp_cancel_order_and_restore_stock(
    IN p_order_id INT,
    OUT p_items_restored INT
)
BEGIN
    DECLARE v_status ENUM('PENDING','CONFIRMED','CANCELLED');
    DECLARE v_customer_id INT;
    DECLARE v_order_total DECIMAL(12,2);
    DECLARE v_row_count INT DEFAULT 0;
    DECLARE v_sqlstate VARCHAR(5) DEFAULT '00000';
    DECLARE v_err_msg VARCHAR(255) DEFAULT '';

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        GET DIAGNOSTICS CONDITION 1
            v_sqlstate=RETURNED_SQLSTATE, v_err_msg=MESSAGE_TEXT;
        ROLLBACK;
        SET p_items_restored=0;
        SELECT CONCAT('Cancel order failed [',v_sqlstate,']: ',v_err_msg) AS error_message;
    END;

    SET p_items_restored=0;
    START TRANSACTION;
    SELECT COUNT(*) INTO v_row_count FROM orders WHERE order_id=p_order_id;
    IF v_row_count=0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Order not found';
    END IF;
    SELECT status,customer_id,total_amount
    INTO v_status,v_customer_id,v_order_total
    FROM orders WHERE order_id=p_order_id FOR UPDATE;
    IF v_status='CANCELLED' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Order is already cancelled';
    END IF;

    UPDATE products p
    INNER JOIN order_items oi ON p.product_id=oi.product_id
    SET p.stock_qty=p.stock_qty+oi.quantity
    WHERE oi.order_id=p_order_id;

    SELECT COALESCE(SUM(quantity),0) INTO p_items_restored
    FROM order_items WHERE order_id=p_order_id;

    UPDATE customers SET total_spent=GREATEST(0,total_spent-v_order_total)
    WHERE customer_id=v_customer_id;
    UPDATE orders SET status='CANCELLED' WHERE order_id=p_order_id;

    INSERT INTO audit_log(table_name,record_id,action_type,details)
    VALUES('orders',p_order_id,'ORDER_CANCELLED',
           CONCAT('Cancelled order; restored ',p_items_restored,' item units.'));
    COMMIT;
END//
DELIMITER ;

-- Example:
-- CALL sp_place_order_item(1,1,2,@order_total);
-- SELECT @order_total AS updated_order_total;
-- CALL sp_cancel_order_and_restore_stock(1,@restored_units);
-- SELECT @restored_units AS units_restored;
