USE unitrade_campus;
DELIMITER $$

-- Prevent a user from buying their own listing and prevent duplicate slot booking.
CREATE TRIGGER trg_transaction_before_insert
BEFORE INSERT ON `TRANSACTION`
FOR EACH ROW
BEGIN
    DECLARE v_seller BIGINT;
    DECLARE v_booked BOOLEAN;
    SELECT SellerID INTO v_seller FROM LISTING WHERE ListingID=NEW.ListingID;
    IF v_seller IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Listing does not exist';
    END IF;
    IF v_seller=NEW.BuyerID THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='A seller cannot buy their own listing';
    END IF;
    SELECT IsBooked INTO v_booked FROM PICKUP_SLOT
    WHERE LocationID=NEW.LocationID AND SlotID=NEW.SlotID;
    IF v_booked IS NULL OR v_booked=TRUE THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Pickup slot is unavailable';
    END IF;
END$$

-- Keep slot and listing state synchronized after a transaction is created.
CREATE TRIGGER trg_transaction_after_insert
AFTER INSERT ON `TRANSACTION`
FOR EACH ROW
BEGIN
    UPDATE PICKUP_SLOT SET IsBooked=TRUE
    WHERE LocationID=NEW.LocationID AND SlotID=NEW.SlotID;
    UPDATE LISTING SET Status='Reserved'
    WHERE ListingID=NEW.ListingID AND Status='Active';
END$$

-- A review must be written by the buyer after transaction completion.
CREATE TRIGGER trg_review_before_insert
BEFORE INSERT ON REVIEW
FOR EACH ROW
BEGIN
    DECLARE v_buyer BIGINT;
    DECLARE v_status VARCHAR(20);
    SELECT BuyerID,PaymentStatus INTO v_buyer,v_status
    FROM `TRANSACTION` WHERE TransactionID=NEW.TransactionID;
    IF v_buyer IS NULL OR v_buyer<>NEW.AuthorUserID OR v_status<>'Completed' THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT='Only the buyer of a completed transaction can review it';
    END IF;
END$$

-- Prevent invalid listing state changes.
CREATE TRIGGER trg_listing_status_before_update
BEFORE UPDATE ON LISTING
FOR EACH ROW
BEGIN
    IF OLD.Status<>NEW.Status AND NOT (
       (OLD.Status='Active' AND NEW.Status IN ('Reserved','Inactive')) OR
       (OLD.Status='Reserved' AND NEW.Status IN ('Sold','Rented','Inactive'))
    ) THEN
       SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Invalid listing status transition';
    END IF;
END$$

DELIMITER ;
