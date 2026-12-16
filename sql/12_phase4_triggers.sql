-- Phase 4: two additional triggers for UniTrade Campus Marketplace.
-- These complement the existing business-rule triggers in sql/05_triggers.sql.
USE unitrade_campus;
DELIMITER $$

DROP TRIGGER IF EXISTS trg_listing_before_update_audit_validate$$
CREATE TRIGGER trg_listing_before_update_audit_validate
BEFORE UPDATE ON LISTING
FOR EACH ROW
BEGIN
    IF NEW.BasePrice IS NULL OR NEW.BasePrice<=0 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT='Listing base price must remain greater than zero';
    END IF;
    IF NEW.BasePrice<>OLD.BasePrice THEN
        INSERT INTO MARKETPLACE_AUDIT_LOG(TableName,RecordID,ActionType,Details)
        VALUES('LISTING',OLD.ListingID,'PRICE_CHANGED',
               CONCAT('Base price changed from ',OLD.BasePrice,' to ',NEW.BasePrice));
    END IF;
END$$

DROP TRIGGER IF EXISTS trg_transaction_after_insert_audit$$
CREATE TRIGGER trg_transaction_after_insert_audit
AFTER INSERT ON `TRANSACTION`
FOR EACH ROW
BEGIN
    INSERT INTO MARKETPLACE_AUDIT_LOG(TableName,RecordID,ActionType,Details)
    VALUES('TRANSACTION',NEW.TransactionID,'TRANSACTION_INSERTED',
           CONCAT('Buyer ',NEW.BuyerID,' created a marketplace transaction for listing ',
                  NEW.ListingID,' with status ',NEW.PaymentStatus,
                  ' and amount ',NEW.FinalAmount));
END$$
DELIMITER ;

-- Example trigger tests:
-- UPDATE LISTING SET BasePrice=BasePrice+25 WHERE ListingID=1;
-- SELECT * FROM MARKETPLACE_AUDIT_LOG ORDER BY AuditID DESC;
-- UPDATE LISTING SET BasePrice=-10 WHERE ListingID=1; -- expected SIGNAL error
