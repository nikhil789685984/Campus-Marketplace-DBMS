USE unitrade_campus;

-- Views
CREATE OR REPLACE VIEW vw_active_listings AS
SELECT l.ListingID,l.Title,l.Description,l.ListingType,l.BasePrice,l.`Condition`,
       c.CategoryName,l.SellerID
FROM LISTING l JOIN CATEGORY c ON c.CategoryID=l.CategoryID
WHERE l.Status='Active';

CREATE OR REPLACE VIEW vw_listing_seller_details AS
SELECT l.ListingID,l.Title,l.BasePrice,l.Status,
       CONCAT(u.FirstName,' ',u.LastName) AS SellerName,u.InstitutionalEmail,
       c.CategoryName
FROM LISTING l
JOIN `USER` u ON u.StudentID=l.SellerID
JOIN CATEGORY c ON c.CategoryID=l.CategoryID;

CREATE OR REPLACE VIEW vw_transaction_details AS
SELECT t.TransactionID,t.TransactionDate,t.FinalAmount,t.PaymentStatus,
       CONCAT(b.FirstName,' ',b.LastName) AS BuyerName,l.Title,
       p.BuildingName,p.RoomNumber,s.SlotDate,s.StartTime,s.EndTime
FROM `TRANSACTION` t
JOIN `USER` b ON b.StudentID=t.BuyerID
JOIN LISTING l ON l.ListingID=t.ListingID
JOIN PICKUP_LOCATION p ON p.LocationID=t.LocationID
JOIN PICKUP_SLOT s ON s.LocationID=t.LocationID AND s.SlotID=t.SlotID;

-- Indexes for common filters and joins
CREATE INDEX idx_listing_category_status ON LISTING(CategoryID,Status);
CREATE INDEX idx_listing_seller ON LISTING(SellerID);
CREATE INDEX idx_listing_price ON LISTING(BasePrice);
CREATE INDEX idx_transaction_buyer_date ON `TRANSACTION`(BuyerID,TransactionDate);
CREATE INDEX idx_transaction_payment_status ON `TRANSACTION`(PaymentStatus);
CREATE INDEX idx_dispute_status ON DISPUTE(ResolutionStatus);

-- View usage
SELECT * FROM vw_active_listings;
SELECT * FROM vw_listing_seller_details;
SELECT * FROM vw_transaction_details;

-- Index verification
SHOW INDEX FROM LISTING;
SHOW INDEX FROM `TRANSACTION`;
