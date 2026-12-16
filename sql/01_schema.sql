-- UniTrade Campus Portal - Campus Marketplace System
-- Source: DBMS Project Phase 2 relational schema in the submitted project PDF.
-- Target: MySQL 8.0+
-- Run this script in MySQL Workbench or the MySQL CLI.

CREATE DATABASE IF NOT EXISTS unitrade_campus;
USE unitrade_campus;

CREATE TABLE IF NOT EXISTS `USER` (
    StudentID BIGINT PRIMARY KEY,
    FirstName VARCHAR(60) NOT NULL,
    LastName VARCHAR(60) NOT NULL,
    InstitutionalEmail VARCHAR(254) NOT NULL UNIQUE,
    Department VARCHAR(100) NOT NULL,
    UserType ENUM('Student','Faculty','Admin') NOT NULL DEFAULT 'Student',
    RegistrationDate DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT chk_user_email CHECK (
        InstitutionalEmail LIKE '%@%.edu'
        OR InstitutionalEmail LIKE '%@%university%'
    )
);

CREATE TABLE IF NOT EXISTS USER_PHONE (
    StudentID BIGINT NOT NULL,
    Phone_Number VARCHAR(25) NOT NULL,
    PRIMARY KEY (StudentID, Phone_Number),
    CONSTRAINT fk_user_phone_user
        FOREIGN KEY (StudentID) REFERENCES `USER`(StudentID)
        ON DELETE CASCADE
);

CREATE TABLE IF NOT EXISTS CATEGORY (
    CategoryID INT AUTO_INCREMENT PRIMARY KEY,
    CategoryName VARCHAR(80) NOT NULL UNIQUE,
    DepartmentRestriction VARCHAR(100),
    TaxRate DECIMAL(5,2) NOT NULL DEFAULT 0.00,
    CONSTRAINT chk_category_tax CHECK (TaxRate >= 0 AND TaxRate <= 100)
);

CREATE TABLE IF NOT EXISTS LISTING (
    ListingID BIGINT AUTO_INCREMENT PRIMARY KEY,
    SellerID BIGINT NOT NULL,
    CategoryID INT NOT NULL,
    Title VARCHAR(160) NOT NULL,
    Description TEXT,
    ListingType ENUM('Sale','Rent') NOT NULL,
    BasePrice DECIMAL(10,2) NOT NULL,
    PostedDate DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    Status ENUM('Active','Reserved','Sold','Rented','Inactive') NOT NULL DEFAULT 'Active',
    `Condition` ENUM('New','Like New','Good','Fair') NOT NULL,
    CONSTRAINT chk_listing_price CHECK (BasePrice > 0),
    CONSTRAINT fk_listing_seller FOREIGN KEY (SellerID) REFERENCES `USER`(StudentID),
    CONSTRAINT fk_listing_category FOREIGN KEY (CategoryID) REFERENCES CATEGORY(CategoryID)
);

CREATE TABLE IF NOT EXISTS PICKUP_LOCATION (
    LocationID INT AUTO_INCREMENT PRIMARY KEY,
    BuildingName VARCHAR(100) NOT NULL,
    RoomNumber VARCHAR(30) NOT NULL,
    OperatingHours VARCHAR(100) NOT NULL,
    SecurityInCharge VARCHAR(120) NOT NULL,
    CONSTRAINT uq_location_room UNIQUE (BuildingName, RoomNumber)
);

CREATE TABLE IF NOT EXISTS PICKUP_SLOT (
    LocationID INT NOT NULL,
    SlotID INT NOT NULL,
    SlotDate DATE NOT NULL,
    StartTime TIME NOT NULL,
    EndTime TIME NOT NULL,
    IsBooked BOOLEAN NOT NULL DEFAULT FALSE,
    PRIMARY KEY (LocationID, SlotID),
    CONSTRAINT chk_slot_time CHECK (EndTime > StartTime),
    CONSTRAINT fk_slot_location
        FOREIGN KEY (LocationID) REFERENCES PICKUP_LOCATION(LocationID)
        ON DELETE CASCADE
);

CREATE TABLE IF NOT EXISTS `TRANSACTION` (
    TransactionID BIGINT AUTO_INCREMENT PRIMARY KEY,
    BuyerID BIGINT NOT NULL,
    ListingID BIGINT NOT NULL UNIQUE,
    LocationID INT NOT NULL,
    SlotID INT NOT NULL,
    TransactionDate DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    FinalAmount DECIMAL(10,2) NOT NULL,
    PaymentStatus ENUM('Pending','Escrow','Completed','Refunded') NOT NULL DEFAULT 'Pending',
    PaymentMethod VARCHAR(40) NOT NULL,
    CONSTRAINT chk_transaction_amount CHECK (FinalAmount > 0),
    CONSTRAINT uq_transaction_slot UNIQUE (LocationID, SlotID),
    CONSTRAINT fk_transaction_buyer FOREIGN KEY (BuyerID) REFERENCES `USER`(StudentID),
    CONSTRAINT fk_transaction_listing FOREIGN KEY (ListingID) REFERENCES LISTING(ListingID),
    CONSTRAINT fk_transaction_slot
        FOREIGN KEY (LocationID, SlotID) REFERENCES PICKUP_SLOT(LocationID, SlotID)
);

CREATE TABLE IF NOT EXISTS RENTAL_AGREEMENT (
    RentalID BIGINT AUTO_INCREMENT PRIMARY KEY,
    TransactionID BIGINT NOT NULL UNIQUE,
    StartDate DATE NOT NULL,
    ExpectedEndDate DATE NOT NULL,
    ActualReturnDate DATE,
    DailyRate DECIMAL(10,2) NOT NULL,
    SecurityDeposit DECIMAL(10,2) NOT NULL DEFAULT 0.00,
    CONSTRAINT chk_rental_dates CHECK (ExpectedEndDate > StartDate),
    CONSTRAINT chk_rental_rate CHECK (DailyRate > 0),
    CONSTRAINT chk_security_deposit CHECK (SecurityDeposit >= 0),
    CONSTRAINT fk_rental_transaction
        FOREIGN KEY (TransactionID) REFERENCES `TRANSACTION`(TransactionID)
        ON DELETE CASCADE
);

-- Late fee is derived, not stored:
-- GREATEST(0, DATEDIFF(ActualReturnDate, ExpectedEndDate)) * (DailyRate * 1.5)

CREATE TABLE IF NOT EXISTS REVIEW (
    ReviewID BIGINT AUTO_INCREMENT PRIMARY KEY,
    AuthorUserID BIGINT NOT NULL,
    TransactionID BIGINT NOT NULL UNIQUE,
    RatingStars TINYINT NOT NULL,
    CommentText TEXT,
    ReviewDate DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT chk_review_stars CHECK (RatingStars BETWEEN 1 AND 5),
    CONSTRAINT fk_review_author FOREIGN KEY (AuthorUserID) REFERENCES `USER`(StudentID),
    CONSTRAINT fk_review_transaction
        FOREIGN KEY (TransactionID) REFERENCES `TRANSACTION`(TransactionID)
        ON DELETE CASCADE
);

CREATE TABLE IF NOT EXISTS DISPUTE (
    DisputeID BIGINT AUTO_INCREMENT PRIMARY KEY,
    TransactionID BIGINT NOT NULL UNIQUE,
    Reason VARCHAR(500) NOT NULL,
    FilingDate DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    ResolutionStatus ENUM('Open','Under Review','Resolved','Dismissed') NOT NULL DEFAULT 'Open',
    ResolutionNotes TEXT,
    CONSTRAINT fk_dispute_transaction
        FOREIGN KEY (TransactionID) REFERENCES `TRANSACTION`(TransactionID)
        ON DELETE CASCADE
);

CREATE TABLE IF NOT EXISTS USER_FAVORITES (
    UserID BIGINT NOT NULL,
    ListingID BIGINT NOT NULL,
    DateSaved DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    NotificationPreference ENUM('Email','Push') NOT NULL DEFAULT 'Push',
    PRIMARY KEY (UserID, ListingID),
    CONSTRAINT fk_favorites_user
        FOREIGN KEY (UserID) REFERENCES `USER`(StudentID) ON DELETE CASCADE,
    CONSTRAINT fk_favorites_listing
        FOREIGN KEY (ListingID) REFERENCES LISTING(ListingID) ON DELETE CASCADE
);

CREATE TABLE IF NOT EXISTS BOOK_DETAILS (
    ListingID BIGINT PRIMARY KEY,
    ISBN CHAR(13) NOT NULL UNIQUE,
    Author VARCHAR(160) NOT NULL,
    Edition VARCHAR(40),
    Publisher VARCHAR(120),
    CourseCode VARCHAR(40),
    CONSTRAINT chk_isbn13 CHECK (ISBN REGEXP '^[0-9]{13}$'),
    CONSTRAINT fk_book_listing
        FOREIGN KEY (ListingID) REFERENCES LISTING(ListingID)
        ON DELETE CASCADE
);

-- Notes:
-- 1. Buyer must not purchase their own listing: validate BuyerID <> SellerID
--    in application logic or with a suitable trigger.
-- 2. A Rent transaction must have exactly one rental agreement. The UNIQUE
--    constraint enforces at most one; requiring one needs workflow/trigger logic.
-- 3. Only the buyer of a completed transaction may review it: validate with
--    application logic or a suitable trigger.
-- 4. Keep PICKUP_SLOT.IsBooked synchronized with transaction creation.
-- 5. Listing lifecycle transitions need additional application/trigger validation.
