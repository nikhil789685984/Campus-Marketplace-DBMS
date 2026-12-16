-- Phase 4: two cursor programs
USE phase4_ecommerce;
DELIMITER //

DROP PROCEDURE IF EXISTS sp_cursor_recalculate_customer_tiers//
CREATE PROCEDURE sp_cursor_recalculate_customer_tiers(OUT p_updated_count INT)
BEGIN
    DECLARE v_done INT DEFAULT 0;
    DECLARE v_customer_id INT;
    DECLARE v_spent DECIMAL(12,2);
    DECLARE v_old_tier ENUM('STANDARD','SILVER','GOLD');
    DECLARE v_new_tier ENUM('STANDARD','SILVER','GOLD');
    DECLARE v_sqlstate VARCHAR(5) DEFAULT '00000';
    DECLARE v_err_msg VARCHAR(255) DEFAULT '';

    DECLARE cur_customers CURSOR FOR
        SELECT customer_id,total_spent,tier FROM customers;
    DECLARE CONTINUE HANDLER FOR NOT FOUND SET v_done=1;
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        GET DIAGNOSTICS CONDITION 1
            v_sqlstate=RETURNED_SQLSTATE, v_err_msg=MESSAGE_TEXT;
        ROLLBACK;
        SET p_updated_count=0;
        SELECT CONCAT('Error [',v_sqlstate,']: ',v_err_msg) AS error_report;
    END;

    SET p_updated_count=0;
    START TRANSACTION;
    OPEN cur_customers;
    read_loop: LOOP
        FETCH cur_customers INTO v_customer_id,v_spent,v_old_tier;
        IF v_done=1 THEN LEAVE read_loop; END IF;

        IF v_spent>=75000.00 THEN
            SET v_new_tier='GOLD';
        ELSEIF v_spent>=25000.00 THEN
            SET v_new_tier='SILVER';
        ELSE
            SET v_new_tier='STANDARD';
        END IF;

        IF v_new_tier<>v_old_tier THEN
            UPDATE customers SET tier=v_new_tier WHERE customer_id=v_customer_id;
            INSERT INTO audit_log(table_name,record_id,action_type,details)
            VALUES('customers',v_customer_id,'TIER_CHANGED',
                   CONCAT('Tier changed from ',v_old_tier,' to ',v_new_tier));
            SET p_updated_count=p_updated_count+1;
        END IF;
    END LOOP;
    CLOSE cur_customers;
    COMMIT;
END//

DROP PROCEDURE IF EXISTS sp_cursor_generate_low_stock_alerts//
CREATE PROCEDURE sp_cursor_generate_low_stock_alerts(OUT p_alerts_created INT)
BEGIN
    DECLARE v_done INT DEFAULT 0;
    DECLARE v_product_id INT;
    DECLARE v_sku VARCHAR(40);
    DECLARE v_name VARCHAR(120);
    DECLARE v_stock INT;
    DECLARE v_reorder INT;
    DECLARE v_restock_qty INT;
    DECLARE v_sqlstate VARCHAR(5) DEFAULT '00000';
    DECLARE v_err_msg VARCHAR(255) DEFAULT '';

    DECLARE cur_low_stock CURSOR FOR
        SELECT product_id,sku,product_name,stock_qty,reorder_level
        FROM products WHERE stock_qty<=reorder_level;
    DECLARE CONTINUE HANDLER FOR NOT FOUND SET v_done=1;
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        GET DIAGNOSTICS CONDITION 1
            v_sqlstate=RETURNED_SQLSTATE, v_err_msg=MESSAGE_TEXT;
        ROLLBACK;
        SET p_alerts_created=0;
        SELECT CONCAT('Low-stock cursor failed [',v_sqlstate,']: ',v_err_msg) AS error_report;
    END;

    SET p_alerts_created=0;
    START TRANSACTION;
    OPEN cur_low_stock;
    stock_loop: LOOP
        FETCH cur_low_stock INTO v_product_id,v_sku,v_name,v_stock,v_reorder;
        IF v_done=1 THEN LEAVE stock_loop; END IF;

        SET v_restock_qty=(v_reorder*2)-v_stock;
        IF v_restock_qty<1 THEN SET v_restock_qty=v_reorder; END IF;

        INSERT INTO audit_log(table_name,record_id,action_type,details)
        VALUES('products',v_product_id,'LOW_STOCK_ALERT',
               CONCAT('SKU ',v_sku,' (',v_name,') stock=',v_stock,
                      ', reorder_level=',v_reorder,
                      ', suggested_order=',v_restock_qty));
        SET p_alerts_created=p_alerts_created+1;
    END LOOP;
    CLOSE cur_low_stock;
    COMMIT;
END//
DELIMITER ;

-- Example:
-- CALL sp_cursor_recalculate_customer_tiers(@updated);
-- SELECT @updated AS customers_updated;
-- CALL sp_cursor_generate_low_stock_alerts(@alerts);
-- SELECT @alerts AS low_stock_alerts_logged;
-- SELECT * FROM audit_log ORDER BY audit_id DESC;
