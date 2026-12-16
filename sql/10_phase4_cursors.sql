-- Phase 4: two cursor-based procedures for UniTrade Campus Marketplace.
USE unitrade_campus;
DELIMITER $$

DROP PROCEDURE IF EXISTS sp_cursor_recalculate_marketplace_tiers$$
CREATE PROCEDURE sp_cursor_recalculate_marketplace_tiers(OUT p_updated_count INT)
BEGIN
    DECLARE v_done INT DEFAULT 0;
    DECLARE v_user_id BIGINT;
    DECLARE v_spend DECIMAL(12,2);
    DECLARE v_old_tier VARCHAR(20);
    DECLARE v_new_tier VARCHAR(20);
    DECLARE v_sqlstate CHAR(5) DEFAULT '00000';
    DECLARE v_message VARCHAR(255) DEFAULT '';

    DECLARE cur_users CURSOR FOR
        SELECT u.StudentID,
               COALESCE(SUM(CASE WHEN t.PaymentStatus='Completed' THEN t.FinalAmount ELSE 0 END),0),
               COALESCE(p.MarketplaceTier,'STANDARD')
        FROM `USER` u
        LEFT JOIN `TRANSACTION` t ON t.BuyerID=u.StudentID
        LEFT JOIN USER_MARKETPLACE_PROFILE p ON p.UserID=u.StudentID
        GROUP BY u.StudentID,p.MarketplaceTier
        ORDER BY u.StudentID;
    DECLARE CONTINUE HANDLER FOR NOT FOUND SET v_done=1;
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        GET DIAGNOSTICS CONDITION 1 v_sqlstate=RETURNED_SQLSTATE,v_message=MESSAGE_TEXT;
        ROLLBACK;
        SET p_updated_count=0;
        RESIGNAL;
    END;

    SET p_updated_count=0;
    START TRANSACTION;
    OPEN cur_users;
    user_loop: LOOP
        FETCH cur_users INTO v_user_id,v_spend,v_old_tier;
        IF v_done=1 THEN LEAVE user_loop; END IF;

        IF v_spend >= 75000.00 THEN
            SET v_new_tier='GOLD';
        ELSEIF v_spend >= 25000.00 THEN
            SET v_new_tier='SILVER';
        ELSE
            SET v_new_tier='STANDARD';
        END IF;

        INSERT INTO USER_MARKETPLACE_PROFILE(UserID,LifetimeCompletedSpend,MarketplaceTier,LastTierReview)
        VALUES(v_user_id,v_spend,v_new_tier,NOW())
        ON DUPLICATE KEY UPDATE
            LifetimeCompletedSpend=VALUES(LifetimeCompletedSpend),
            MarketplaceTier=VALUES(MarketplaceTier),
            LastTierReview=VALUES(LastTierReview);

        IF v_new_tier<>v_old_tier THEN
            INSERT INTO MARKETPLACE_AUDIT_LOG(TableName,RecordID,ActionType,Details)
            VALUES('USER_MARKETPLACE_PROFILE',v_user_id,'TIER_CHANGED',
                   CONCAT('Marketplace tier changed from ',v_old_tier,' to ',v_new_tier,
                          '; completed spend=',v_spend));
            SET p_updated_count=p_updated_count+1;
        END IF;
    END LOOP;
    CLOSE cur_users;
    COMMIT;
END$$

DROP PROCEDURE IF EXISTS sp_cursor_generate_pickup_slot_alerts$$
CREATE PROCEDURE sp_cursor_generate_pickup_slot_alerts(OUT p_alerts_created INT)
BEGIN
    DECLARE v_done INT DEFAULT 0;
    DECLARE v_location_id INT;
    DECLARE v_building VARCHAR(100);
    DECLARE v_available INT;
    DECLARE v_sqlstate CHAR(5) DEFAULT '00000';
    DECLARE v_message VARCHAR(255) DEFAULT '';

    DECLARE cur_locations CURSOR FOR
        SELECT l.LocationID,l.BuildingName,
               SUM(CASE WHEN s.IsBooked=FALSE THEN 1 ELSE 0 END) AS available_slots
        FROM PICKUP_LOCATION l
        LEFT JOIN PICKUP_SLOT s
          ON s.LocationID=l.LocationID
         AND s.SlotDate BETWEEN CURDATE() AND DATE_ADD(CURDATE(),INTERVAL 7 DAY)
        GROUP BY l.LocationID,l.BuildingName
        ORDER BY l.LocationID;
    DECLARE CONTINUE HANDLER FOR NOT FOUND SET v_done=1;
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        GET DIAGNOSTICS CONDITION 1 v_sqlstate=RETURNED_SQLSTATE,v_message=MESSAGE_TEXT;
        ROLLBACK;
        SET p_alerts_created=0;
        RESIGNAL;
    END;

    SET p_alerts_created=0;
    START TRANSACTION;
    OPEN cur_locations;
    location_loop: LOOP
        FETCH cur_locations INTO v_location_id,v_building,v_available;
        IF v_done=1 THEN LEAVE location_loop; END IF;
        IF COALESCE(v_available,0)<=1 THEN
            INSERT INTO MARKETPLACE_AUDIT_LOG(TableName,RecordID,ActionType,Details)
            VALUES('PICKUP_LOCATION',v_location_id,'LOW_SLOT_AVAILABILITY',
                   CONCAT('Only ',COALESCE(v_available,0),
                          ' unbooked pickup slot(s) remain in the next 7 days at ',v_building));
            SET p_alerts_created=p_alerts_created+1;
        END IF;
    END LOOP;
    CLOSE cur_locations;
    COMMIT;
END$$
DELIMITER ;

-- Examples:
-- CALL sp_cursor_recalculate_marketplace_tiers(@updated);
-- SELECT @updated AS users_whose_tier_changed;
-- CALL sp_cursor_generate_pickup_slot_alerts(@alerts);
-- SELECT @alerts AS pickup_alerts_created;
-- SELECT * FROM MARKETPLACE_AUDIT_LOG ORDER BY AuditID DESC;
