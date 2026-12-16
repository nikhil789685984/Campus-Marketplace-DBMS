USE unitrade_campus;
DELIMITER $$

-- Function: calculate derived late fee for a rental.
CREATE FUNCTION fn_calculate_late_fee(
    p_expected_end DATE,
    p_actual_return DATE,
    p_daily_rate DECIMAL(10,2)
)
RETURNS DECIMAL(12,2)
DETERMINISTIC
BEGIN
    IF p_expected_end IS NULL OR p_daily_rate IS NULL OR p_daily_rate<0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Invalid rental fee inputs';
    END IF;
    IF p_actual_return IS NULL THEN
        RETURN 0.00;
    END IF;
    RETURN GREATEST(0,DATEDIFF(p_actual_return,p_expected_end))*p_daily_rate*1.5;
END$$

-- Procedure: show available campus pickup slots for a date.
CREATE PROCEDURE sp_show_available_pickup_slots(IN p_slot_date DATE)
BEGIN
    SELECT LocationID,SlotID,SlotDate,StartTime,EndTime
    FROM PICKUP_SLOT
    WHERE SlotDate=p_slot_date AND IsBooked=FALSE
    ORDER BY LocationID,StartTime;
END$$

-- Procedure: mark a completed exchange and update listing lifecycle.
CREATE PROCEDURE sp_complete_marketplace_transaction(IN p_transaction_id BIGINT)
BEGIN
    DECLARE v_listing_id BIGINT;
    DECLARE v_status VARCHAR(20);
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;
    START TRANSACTION;
    SELECT ListingID,PaymentStatus INTO v_listing_id,v_status
    FROM `TRANSACTION` WHERE TransactionID=p_transaction_id FOR UPDATE;
    IF v_listing_id IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Transaction not found';
    END IF;
    IF v_status NOT IN ('Escrow','Pending') THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Transaction is not eligible for completion';
    END IF;
    UPDATE `TRANSACTION` SET PaymentStatus='Completed'
    WHERE TransactionID=p_transaction_id;
    UPDATE LISTING SET Status=IF(ListingType='Rent','Rented','Sold')
    WHERE ListingID=v_listing_id AND Status='Reserved';
    COMMIT;
END$$

DELIMITER ;

-- Function use
SELECT RentalID,fn_calculate_late_fee(ExpectedEndDate,ActualReturnDate,DailyRate) AS LateFee
FROM RENTAL_AGREEMENT;

-- Procedure calls
CALL sp_show_available_pickup_slots('2026-12-20');
-- CALL sp_complete_marketplace_transaction(1); -- use a real eligible transaction ID
