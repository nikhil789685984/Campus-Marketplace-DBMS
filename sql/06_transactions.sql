USE unitrade_campus;

-- Example transaction pattern. Use an available test listing and pickup slot.
START TRANSACTION;
-- Inspect before making changes
SELECT ListingID,Status FROM LISTING WHERE ListingID=2 FOR UPDATE;
SELECT LocationID,SlotID,IsBooked FROM PICKUP_SLOT
WHERE LocationID=1 AND SlotID=2 FOR UPDATE;

-- Example insert: change BuyerID if needed; own-listing purchase is blocked by trigger.
-- INSERT INTO `TRANSACTION`
-- (BuyerID,ListingID,LocationID,SlotID,FinalAmount,PaymentStatus,PaymentMethod)
-- VALUES (2510993201,2,1,2,800.00,'Pending','Campus Wallet');

-- If all checks are successful:
-- COMMIT;
-- If validation fails or you are only testing:
ROLLBACK;

-- Explicit transaction demonstration with a savepoint
START TRANSACTION;
SAVEPOINT before_listing_update;
UPDATE LISTING SET BasePrice=BasePrice+10 WHERE ListingID=1;
-- Undo only the update after the savepoint:
ROLLBACK TO SAVEPOINT before_listing_update;
COMMIT;

-- Transaction status and audit verification
SELECT * FROM `TRANSACTION` ORDER BY TransactionDate DESC;
SELECT * FROM PICKUP_SLOT ORDER BY LocationID,SlotID;
