-- Phase 4: two scalar functions
USE phase4_ecommerce;
DELIMITER //

DROP FUNCTION IF EXISTS fn_calculate_tier_discount//
CREATE FUNCTION fn_calculate_tier_discount(
    p_subtotal DECIMAL(12,2),
    p_tier ENUM('STANDARD','SILVER','GOLD')
)
RETURNS DECIMAL(12,2)
DETERMINISTIC
BEGIN
    DECLARE v_rate DECIMAL(4,2) DEFAULT 0.00;
    IF p_subtotal IS NULL OR p_subtotal<0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Subtotal cannot be negative or NULL';
    END IF;
    CASE p_tier
        WHEN 'GOLD' THEN SET v_rate=0.10;
        WHEN 'SILVER' THEN SET v_rate=0.05;
        WHEN 'STANDARD' THEN SET v_rate=0.00;
        ELSE SET v_rate=0.00;
    END CASE;
    RETURN ROUND(p_subtotal*v_rate,2);
END//

DROP FUNCTION IF EXISTS fn_get_stock_health_status//
CREATE FUNCTION fn_get_stock_health_status(
    p_stock_qty INT,
    p_reorder_level INT
)
RETURNS VARCHAR(20)
DETERMINISTIC
BEGIN
    IF p_stock_qty IS NULL OR p_reorder_level IS NULL THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT='Stock quantity and reorder level must be non-NULL';
    END IF;
    IF p_stock_qty<0 OR p_reorder_level<0 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT='Stock quantity and reorder level cannot be negative';
    END IF;
    IF p_stock_qty=0 THEN
        RETURN 'OUT_OF_STOCK';
    ELSEIF p_stock_qty<=p_reorder_level THEN
        RETURN 'LOW_STOCK';
    ELSE
        RETURN 'HEALTHY';
    END IF;
END//
DELIMITER ;

-- Examples:
-- SELECT fn_calculate_tier_discount(50000.00,'GOLD') AS gold_discount;
-- SELECT fn_get_stock_health_status(6,10) AS stock_status;
