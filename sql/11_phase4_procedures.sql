-- Phase 4: two transactional stored procedures for UniTrade Campus Marketplace.
USE unitrade_campus;
DELIMITER $$

DROP PROCEDURE IF EXISTS sp_create_marketplace_transaction$$
CREATE PROCEDURE sp_create_marketplace_transaction(
    IN p_buyer_id BIGINT,
    IN p_listing_id BIGINT,
    IN p_location_id INT,
    IN p_slot_id INT,
    IN p_payment_method VARCHAR(40),
    IN p_rental_start DATE,
    IN p_rental_end DATE,
    IN p_daily_rate DECIMAL(10,2),
    IN p_security_deposit DECIMAL(10,2),
    OUT p_transaction_id BIGINT
)
BEGIN
    DECLARE v_seller_id BIGINT DEFAULT NULL;
    DECLARE v_price DECIMAL(10,2);
    DECLARE v_listing_type VARCHAR(10);
    DECLARE v_listing_status VARCHAR(20);
    DECLARE v_slot_booked BOOLEAN DEFAULT TRUE;
    DECLARE v_tier VARCHAR(20) DEFAULT 'STANDARD';
    DECLARE v_discount DECIMAL(12,2);
    DECLARE v_final_amount DECIMAL(10,2);
    DECLARE v_count INT DEFAULT 0;

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        SET p_transaction_id=NULL;
        RESIGNAL;
    END;

    SET p_transaction_id=NULL;
    IF p_buyer_id IS NULL OR p_listing_id IS NULL OR p_location_id IS NULL
       OR p_slot_id IS NULL OR p_payment_method IS NULL OR TRIM(p_payment_method)='' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Buyer, listing, pickup slot and payment method are required';
    END IF;

    START TRANSACTION;
    SELECT COUNT(*) INTO v_count FROM `USER` WHERE StudentID=p_buyer_id;
    IF v_count=0 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Buyer does not exist'; END IF;

    SELECT COUNT(*) INTO v_count FROM LISTING WHERE ListingID=p_listing_id;
    IF v_count=0 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Listing does not exist'; END IF;
    SELECT SellerID,BasePrice,ListingType,Status
      INTO v_seller_id,v_price,v_listing_type,v_listing_status
    FROM LISTING WHERE ListingID=p_listing_id FOR UPDATE;
    IF v_seller_id=p_buyer_id THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='A user cannot buy their own listing'; END IF;
    IF v_listing_status<>'Active' THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Listing is not available'; END IF;

    SELECT COUNT(*) INTO v_count FROM PICKUP_SLOT
    WHERE LocationID=p_location_id AND SlotID=p_slot_id;
    IF v_count=0 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Pickup slot does not exist'; END IF;
    SELECT IsBooked INTO v_slot_booked
    FROM PICKUP_SLOT WHERE LocationID=p_location_id AND SlotID=p_slot_id FOR UPDATE;
    IF v_slot_booked=TRUE THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Pickup slot does not exist or is already booked';
    END IF;

    SELECT COALESCE(MAX(MarketplaceTier),'STANDARD') INTO v_tier
    FROM USER_MARKETPLACE_PROFILE WHERE UserID=p_buyer_id;
    SET v_discount=fn_calculate_marketplace_tier_discount(v_price,v_tier);
    SET v_final_amount=ROUND(v_price-v_discount,2);
    IF v_final_amount<=0 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Final amount must be positive'; END IF;

    IF v_listing_type='Rent' THEN
        IF p_rental_start IS NULL OR p_rental_end IS NULL OR p_daily_rate IS NULL
           OR p_rental_end<=p_rental_start OR p_daily_rate<=0
           OR COALESCE(p_security_deposit,0)<0 THEN
            SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Valid rental dates, daily rate and deposit are required for a rental listing';
        END IF;
    END IF;

    INSERT INTO `TRANSACTION`
        (BuyerID,ListingID,LocationID,SlotID,FinalAmount,PaymentStatus,PaymentMethod)
    VALUES(p_buyer_id,p_listing_id,p_location_id,p_slot_id,v_final_amount,'Pending',p_payment_method);
    SET p_transaction_id=LAST_INSERT_ID();

    IF v_listing_type='Rent' THEN
        INSERT INTO RENTAL_AGREEMENT
            (TransactionID,StartDate,ExpectedEndDate,DailyRate,SecurityDeposit)
        VALUES(p_transaction_id,p_rental_start,p_rental_end,p_daily_rate,COALESCE(p_security_deposit,0));
    END IF;

    INSERT INTO MARKETPLACE_AUDIT_LOG(TableName,RecordID,ActionType,Details)
    VALUES('TRANSACTION',p_transaction_id,'TRANSACTION_CREATED',
           CONCAT('Buyer=',p_buyer_id,', Listing=',p_listing_id,
                  ', tier=',v_tier,', discount=',v_discount,', amount=',v_final_amount));
    COMMIT;
END$$

DROP PROCEDURE IF EXISTS sp_cancel_marketplace_transaction$$
CREATE PROCEDURE sp_cancel_marketplace_transaction(
    IN p_transaction_id BIGINT,
    OUT p_result VARCHAR(100)
)
BEGIN
    DECLARE v_listing_id BIGINT DEFAULT NULL;
    DECLARE v_status VARCHAR(20) DEFAULT NULL;
    DECLARE v_listing_type VARCHAR(10) DEFAULT NULL;
    DECLARE v_count INT DEFAULT 0;

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        SET p_result='CANCELLATION_FAILED';
        RESIGNAL;
    END;

    SET p_result='CANCELLATION_FAILED';
    START TRANSACTION;
    SELECT COUNT(*) INTO v_count
    FROM `TRANSACTION` WHERE TransactionID=p_transaction_id;
    IF v_count=0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Marketplace transaction not found';
    END IF;
    SELECT t.ListingID,t.PaymentStatus,l.ListingType
      INTO v_listing_id,v_status,v_listing_type
    FROM `TRANSACTION` t
    JOIN LISTING l ON l.ListingID=t.ListingID
    WHERE t.TransactionID=p_transaction_id
    FOR UPDATE;
    IF v_status NOT IN ('Pending','Escrow') THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Only Pending or Escrow transactions can be cancelled';
    END IF;

    UPDATE `TRANSACTION` SET PaymentStatus='Refunded'
    WHERE TransactionID=p_transaction_id;
    UPDATE LISTING SET Status='Inactive'
    WHERE ListingID=v_listing_id AND Status='Reserved';

    -- Keep the pickup slot booked as part of the transaction history because
    -- TRANSACTION has a unique (LocationID,SlotID) key in the original schema.
    INSERT INTO MARKETPLACE_AUDIT_LOG(TableName,RecordID,ActionType,Details)
    VALUES('TRANSACTION',p_transaction_id,'TRANSACTION_CANCELLED',
           CONCAT('Refunded transaction; listing ',v_listing_id,
                  ' marked Inactive. Historical pickup slot remains reserved.'));
    SET p_result='CANCELLED_AND_REFUNDED';
    COMMIT;
END$$
DELIMITER ;

-- Examples:
-- CALL sp_create_marketplace_transaction(2510993202,1,1,1,'Campus Wallet',
--      NULL,NULL,NULL,0,@new_transaction_id); -- Sale listing example
-- SELECT @new_transaction_id;
-- CALL sp_cancel_marketplace_transaction(1,@cancel_result);
-- SELECT @cancel_result;
