-- Phase 4 support objects for UniTrade Campus Marketplace.
-- Uses the SAME unitrade_campus database and existing USER/LISTING/TRANSACTION tables.
USE unitrade_campus;

CREATE TABLE IF NOT EXISTS USER_MARKETPLACE_PROFILE (
    UserID BIGINT PRIMARY KEY,
    LifetimeCompletedSpend DECIMAL(12,2) NOT NULL DEFAULT 0.00,
    MarketplaceTier ENUM('STANDARD','SILVER','GOLD') NOT NULL DEFAULT 'STANDARD',
    LastTierReview DATETIME NULL,
    CONSTRAINT fk_marketplace_profile_user
        FOREIGN KEY (UserID) REFERENCES `USER`(StudentID) ON DELETE CASCADE,
    CONSTRAINT chk_profile_spend CHECK (LifetimeCompletedSpend >= 0)
);

CREATE TABLE IF NOT EXISTS MARKETPLACE_AUDIT_LOG (
    AuditID BIGINT AUTO_INCREMENT PRIMARY KEY,
    TableName VARCHAR(64) NOT NULL,
    RecordID BIGINT NOT NULL,
    ActionType VARCHAR(40) NOT NULL,
    Details VARCHAR(1000) NOT NULL,
    CreatedAt DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- Create one STANDARD profile for every existing campus user.
INSERT INTO USER_MARKETPLACE_PROFILE (UserID)
SELECT StudentID FROM `USER`
ON DUPLICATE KEY UPDATE UserID=VALUES(UserID);
