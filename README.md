# UniTrade Campus Marketplace — DBMS Project

**Project:** Campus Marketplace System (UniTrade Campus Portal)  
**Student:** Nikhil  
**Roll Number:** 2510993201  
**Section:** G-12  
**SQL dialect:** MySQL 8.0+

This repository contains ONE integrated DBMS project and ONE database: `unitrade_campus`. Phase 4 is part of the Campus Marketplace project; it is not a separate E-Commerce application or database.

## Project domain

UniTrade is a campus-only peer-to-peer marketplace for students and faculty to buy or rent textbooks, electronics, lab equipment and other items. It supports user verification, listings, buyer/seller transactions, campus pickup scheduling, rental agreements, reviews, disputes and favorites.

## SQL files and run order

Run each file in the following order in MySQL Workbench:

| Order | File | Contents |
|---:|---|---|
| 1 | `sql/01_schema.sql` | Main `unitrade_campus` database and core tables, keys and constraints |
| 2 | `sql/02_sample_data.sql` | Campus users, categories, listings, pickup locations/slots and book details |
| 3 | `sql/03_joins_subqueries.sql` | Joins, subqueries, grouping and set queries |
| 4 | `sql/04_views_indexes.sql` | Views and indexes |
| 5 | `sql/05_triggers.sql` | Core marketplace validation and listing/slot lifecycle triggers |
| 6 | `sql/07_functions_procedures.sql` | Core late-fee function and pickup/completion procedures |
| 7 | `sql/08_phase4_support_tables.sql` | Phase 4 marketplace profile and audit-log support tables |
| 8 | `sql/09_phase4_functions.sql` | Phase 4 functions: tier discount and listing availability classification |
| 9 | `sql/10_phase4_cursors.sql` | Phase 4 cursor procedures: marketplace tier recalculation and pickup-slot alerts |
| 10 | `sql/11_phase4_procedures.sql` | Phase 4 transaction creation and cancellation/refund procedures |
| 11 | `sql/12_phase4_triggers.sql` | Phase 4 listing-price validation/audit and transaction audit triggers |
| 12 | `sql/06_transactions.sql` | Manual COMMIT, ROLLBACK and SAVEPOINT demonstration (run when ready) |

All Phase 4 scripts use the existing `USER`, `LISTING`, `TRANSACTION`, `PICKUP_LOCATION` and `PICKUP_SLOT` tables. The support tables `USER_MARKETPLACE_PROFILE` and `MARKETPLACE_AUDIT_LOG` extend the same database; they do not create another business domain.

## Phase 4 requirements mapping

The original Phase 4 submission asks for 2 cursors, 2 stored procedures, 2 functions and 2 triggers with exception handling. Their Campus Marketplace implementations are:

| Required object | Integrated implementation |
|---|---|
| Cursor 1 — customer tier recalculation | `sp_cursor_recalculate_marketplace_tiers`: derives buyer tiers from completed campus transaction spend and audits changes |
| Cursor 2 — low-stock alerts | `sp_cursor_generate_pickup_slot_alerts`: scans campus pickup locations and logs low availability for the next 7 days |
| Procedure 1 — place order item | `sp_create_marketplace_transaction`: validates buyer/listing/slot, applies tier discount, creates the transaction and creates a rental agreement for Rent listings |
| Procedure 2 — cancel order and restore stock | `sp_cancel_marketplace_transaction`: safely refunds eligible Pending/Escrow transactions and marks the reserved listing Inactive |
| Function 1 — tier discount | `fn_calculate_marketplace_tier_discount`: applies STANDARD 0%, SILVER 5%, GOLD 10% discount |
| Function 2 — stock health | `fn_get_listing_availability_status`: maps Active/Reserved/Sold/Rented/Inactive to marketplace availability labels |
| Trigger 1 — product update validation/audit | `trg_listing_before_update_audit_validate`: prevents invalid listing prices and logs price changes |
| Trigger 2 — order insert audit | `trg_transaction_after_insert_audit`: records each new marketplace transaction |

The cursor and procedure implementations use MySQL handlers and `SIGNAL SQLSTATE '45000'` for validation/error handling. The second procedure retains the historical pickup-slot reservation because the original schema has a unique transaction-to-slot key; it does not falsely release a slot that remains referenced by the transaction record.

## Useful Phase 4 calls

```sql
CALL sp_cursor_recalculate_marketplace_tiers(@updated);
SELECT @updated AS users_whose_tier_changed;

CALL sp_cursor_generate_pickup_slot_alerts(@alerts);
SELECT @alerts AS pickup_alerts_created;

SELECT fn_calculate_marketplace_tier_discount(1000,'GOLD') AS discount_amount;
SELECT fn_get_listing_availability_status('Active') AS availability;
SELECT * FROM MARKETPLACE_AUDIT_LOG ORDER BY AuditID DESC;
```

For a sale listing, call the transaction procedure with NULL rental fields. For a Rent listing, provide valid rental dates, daily rate and security deposit. Use real, currently available listing and pickup-slot IDs from your database.

## Important testing note

The files have been committed to GitHub and reviewed statically, but they have **not** been executed against a live MySQL server in this workflow. Run them in MySQL Workbench in the order above and verify the outputs before claiming runtime testing. Use a test database or backup before trying transaction/cancellation examples.

## Source documents

- UniTrade Campus Portal DBMS project phases 1–3.
- Phase 4 Applied Stored Programs in MySQL submission requirements (2 cursors, 2 procedures, 2 functions and 2 triggers).
