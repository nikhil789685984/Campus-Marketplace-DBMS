USE unitrade_campus;

INSERT INTO `USER` (StudentID,FirstName,LastName,InstitutionalEmail,Department,UserType) VALUES
(2510993201,'Nikhil','Student','nikhil@example.edu','CSE','Student'),
(2510993202,'Aarav','Sharma','aarav@example.edu','CSE','Student'),
(2510993203,'Meera','Kaur','meera@example.edu','ECE','Student')
ON DUPLICATE KEY UPDATE FirstName=VALUES(FirstName);

INSERT INTO USER_PHONE (StudentID,Phone_Number) VALUES
(2510993201,'9876500001'),(2510993202,'9876500002')
ON DUPLICATE KEY UPDATE Phone_Number=VALUES(Phone_Number);

INSERT INTO CATEGORY (CategoryID,CategoryName,DepartmentRestriction,TaxRate) VALUES
(1,'Textbooks',NULL,0),(2,'Electronics',NULL,5),(3,'Lab Equipment','Engineering',5)
ON DUPLICATE KEY UPDATE CategoryName=VALUES(CategoryName);

INSERT INTO LISTING (ListingID,SellerID,CategoryID,Title,Description,ListingType,BasePrice,`Condition`) VALUES
(1,2510993201,1,'DBMS Textbook','Database systems textbook','Sale',450.00,'Good'),
(2,2510993202,2,'Scientific Calculator','Engineering calculator','Sale',800.00,'Like New'),
(3,2510993203,3,'Arduino Kit','Starter lab kit','Rent',1200.00,'Good')
ON DUPLICATE KEY UPDATE Title=VALUES(Title);

INSERT INTO PICKUP_LOCATION (LocationID,BuildingName,RoomNumber,OperatingHours,SecurityInCharge) VALUES
(1,'Academic Block','A-101','09:00-17:00','Campus Security')
ON DUPLICATE KEY UPDATE BuildingName=VALUES(BuildingName);

INSERT INTO PICKUP_SLOT (LocationID,SlotID,SlotDate,StartTime,EndTime,IsBooked) VALUES
(1,1,'2026-12-20','10:00:00','10:30:00',FALSE),
(1,2,'2026-12-20','11:00:00','11:30:00',FALSE),
(1,3,'2026-12-20','12:00:00','12:30:00',FALSE)
ON DUPLICATE KEY UPDATE SlotDate=VALUES(SlotDate);

INSERT INTO BOOK_DETAILS (ListingID,ISBN,Author,Edition,Publisher,CourseCode) VALUES
(1,'9780133970777','Database Author','4th','Pearson','DBMS')
ON DUPLICATE KEY UPDATE ISBN=VALUES(ISBN);
