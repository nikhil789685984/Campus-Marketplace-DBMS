# DBMS Projects — UniTrade Campus Marketplace & Phase 4 E-Commerce

**Student:** Nikhil  
**Roll Number:** 2510993201  
**Section:** G-12  
**SQL dialect:** MySQL 8.0+

This repository keeps two distinct DBMS coursework deliverables in separate folders. The Phase 4 E-Commerce routines are intentionally not mixed into the Campus Marketplace database.

## 1. Campus Marketplace — UniTrade Campus Portal

### SQL files

| File | Contents |
|---|---|
| `sql/01_schema.sql` | Relational schema, primary/foreign keys, unique and check constraints |
| `sql/02_sample_data.sql` | Demonstration records |
| `sql/03_joins_subqueries.sql` | Joins, subqueries, grouping and set queries |
| `sql/04_views_indexes.sql` | Views and secondary indexes |
| `sql/05_triggers.sql` | Business-rule validation and automatic status updates |
| `sql/06_transactions.sql` | Transaction, commit, rollback and savepoint examples |
| `sql/07_functions_procedures.sql` | Stored function and stored procedures |
| `docs/normalization-notes.md` | Normalization notes |

### Run order

1. Run `sql/01_schema.sql`.
2. Run `sql/02_sample_data.sql`.
3. Run `sql/03_joins_subqueries.sql`.
4. Run `sql/04_views_indexes.sql`.
5. Run `sql/05_triggers.sql`.
6. Run `sql/07_functions_procedures.sql`.
7. Run `sql/06_transactions.sql` when ready to demonstrate transaction control.

Select the database created by the schema script before running subsequent files.

## 2. Phase 4 — E-Commerce Order & Inventory Management

Folder: `phase4_ecommerce/`

| File | Contents |
|---|---|
| `01_schema_seed.sql` | Creates `phase4_ecommerce`, its five tables and demo data |
| `02_cursors.sql` | Cursor procedures: `sp_cursor_recalculate_customer_tiers`, `sp_cursor_generate_low_stock_alerts` |
| `03_procedures.sql` | `sp_place_order_item`, `sp_cancel_order_and_restore_stock` |
| `04_functions.sql` | `fn_calculate_tier_discount`, `fn_get_stock_health_status` |
| `05_triggers.sql` | `trg_products_before_update_validate`, `trg_orders_after_insert_audit` |

### Run order

1. Run `phase4_ecommerce/01_schema_seed.sql`.
2. Run `phase4_ecommerce/04_functions.sql` (the order-placement procedure calls the discount function).
3. Run `phase4_ecommerce/02_cursors.sql`.
4. Run `phase4_ecommerce/03_procedures.sql`.
5. Run `phase4_ecommerce/05_triggers.sql`.

Example calls and test statements are included as SQL comments in the relevant files.

## Important notes

- The two project domains use separate databases and are kept separate intentionally.
- The Phase 4 folder contains all eight stored-program objects requested in its submission: 2 cursors (implemented as cursor-based procedures), 2 stored procedures, 2 functions and 2 triggers.
- The scripts have been added to the repository but have **not been executed against a live MySQL server in this workflow**. Run them in MySQL Workbench and verify the output before describing them as runtime-tested.
- For a clean repeatable Phase 4 setup, use a fresh database or remove existing Phase 4 objects/tables before rerunning the schema file. The schema uses `CREATE TABLE IF NOT EXISTS` and seed inserts are guarded against duplicate sample rows.

## Source documents

- Campus Marketplace / UniTrade Campus Portal Phase 2 relational schema and Phase 3 normalization documentation.
- Phase 4 DBMS Project Submission — Applied Stored Programs in MySQL (E-Commerce Order & Inventory Management System).
