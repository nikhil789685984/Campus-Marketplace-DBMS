USE unitrade_campus;

-- 1. INNER JOIN: listings with seller and category
SELECT l.ListingID,l.Title,l.BasePrice,l.ListingType,
       CONCAT(u.FirstName,' ',u.LastName) AS Seller,c.CategoryName
FROM LISTING l
JOIN `USER` u ON u.StudentID=l.SellerID
JOIN CATEGORY c ON c.CategoryID=l.CategoryID;

-- 2. LEFT JOIN: all categories, including categories with no listings
SELECT c.CategoryName,COUNT(l.ListingID) AS ListingCount
FROM CATEGORY c LEFT JOIN LISTING l ON l.CategoryID=c.CategoryID
GROUP BY c.CategoryID,c.CategoryName;

-- 3. Transactions with buyer, listing and pickup place
SELECT t.TransactionID,t.TransactionDate,t.FinalAmount,t.PaymentStatus,
       CONCAT(u.FirstName,' ',u.LastName) AS Buyer,l.Title,
       p.BuildingName,p.RoomNumber
FROM `TRANSACTION` t
JOIN `USER` u ON u.StudentID=t.BuyerID
JOIN LISTING l ON l.ListingID=t.ListingID
JOIN PICKUP_LOCATION p ON p.LocationID=t.LocationID;

-- 4. Subquery: listings priced above the marketplace average
SELECT ListingID,Title,BasePrice
FROM LISTING
WHERE BasePrice>(SELECT AVG(BasePrice) FROM LISTING);

-- 5. EXISTS: users who have posted at least one listing
SELECT u.StudentID,u.FirstName,u.LastName
FROM `USER` u
WHERE EXISTS (SELECT 1 FROM LISTING l WHERE l.SellerID=u.StudentID);

-- 6. NOT EXISTS: listings not yet transacted
SELECT l.ListingID,l.Title
FROM LISTING l
WHERE NOT EXISTS (SELECT 1 FROM `TRANSACTION` t WHERE t.ListingID=l.ListingID);

-- 7. GROUP BY / HAVING: sellers with more than one listing
SELECT SellerID,COUNT(*) AS TotalListings
FROM LISTING GROUP BY SellerID HAVING COUNT(*)>1;

-- 8. UNION: distinct user IDs appearing as sellers or buyers
SELECT SellerID AS StudentID FROM LISTING
UNION
SELECT BuyerID FROM `TRANSACTION`;

-- 9. Rental late-fee calculation (derived attribute)
SELECT RentalID,TransactionID,
       GREATEST(0,DATEDIFF(ActualReturnDate,ExpectedEndDate))*(DailyRate*1.5) AS LateFeeCharged
FROM RENTAL_AGREEMENT
WHERE ActualReturnDate IS NOT NULL;
