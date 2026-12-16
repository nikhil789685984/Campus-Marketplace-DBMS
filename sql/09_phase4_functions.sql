-- Phase 4: two UniTrade Campus Marketplace functions.
USE unitrade_campus;
DELIMITER $$

DROP FUNCTION IF EXISTS fn_calculate_marketplace_tier_discount$$
CREATE FUNCTION fn_calculate_marketplace_tier_discount(
    p_subtotal DECIMAL(12,2),
    p_tier VARCHAR(20)
)
RETURNS DECIMAL(12,2)
DETERMINISTIC
BEGIN
    DECLARE v_rate DECIMAL(4,2) DEFAULT 0.00;
    IF p_subtotal IS NULL OR p_subtotal < 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Subtotal cannot be NULL or negative';
    END IF;
    CASE UPPER(COALESCE(p_tier,'STANDARD'))
        WHEN 'GOLD' THEN SET v_rate=0.10;
        WHEN 'SILVER' THEN SET v_rate=0.05;
        WHEN 'STANDARD' THEN SET v_rate=0.00;
        ELSE SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Invalid marketplace tier';
    END CASE;
    RETURN ROUND(p_subtotal*v_rate,2);
END$$

DROP FUNCTION IF EXISTS fn_get_listing_availability_status$$
CREATE FUNCTION fn_get_listing_availability_status(p_listing_status VARCHAR(20))
RETURNS VARCHAR(24)
DETERMINISTIC
BEGIN
    IF p_listing_status IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Listing status cannot be NULL';
    END IF;
    CASE p_listing_status
        WHEN 'Active' THEN RETURN 'AVAILABLE';
        WHEN 'Reserved' THEN RETURN 'RESERVED';
        WHEN 'Sold' THEN RETURN 'SOLD';
        WHEN 'Rented' THEN RETURN 'RENTED';
        WHEN 'Inactive' THEN RETURN 'UNAVAILABLE';
        ELSE SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Unknown listing status';
    END CASE;
END$$
DELIMITER ;

-- Examples:
-- SELECT fn_calculate_marketplace_tier_discount(1000,'GOLD') AS discount_amount;
-- SELECT ListingID, fn_get_listing_availability_status(Status) FROM LISTING;
