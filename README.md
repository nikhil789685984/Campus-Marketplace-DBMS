# UniTrade Campus Portal — Campus Marketplace DBMS

**Project:** Campus Marketplace System (UniTrade Campus Portal)  
**Student:** Nikhil  
**Roll Number:** 2510993201  
**Section:** G-12  
**SQL dialect:** MySQL 8.0+

## Repository contents

- `sql/01_schema.sql` — relational schema from the Phase 2 project document, including table definitions, primary keys, foreign keys, unique constraints, and CHECK constraints.

## How to run

1. Open MySQL Workbench or connect using the MySQL command-line client.
2. Open `sql/01_schema.sql`.
3. Execute the script from top to bottom.
4. Confirm that the `unitrade_campus` database and its tables were created.

## Database design

The schema models users, phone numbers, categories, listings, transactions, rental agreements, campus pickup locations and slots, reviews, disputes, favorites, and textbook-specific details.

## Important implementation notes

Some business rules are identified in the project document as requiring additional trigger or application-level validation. These are documented in comments in the SQL file and are not claimed as implemented by this schema alone.

**Not included/verified in this repository yet:** project-specific views, stored procedures/functions, triggers, cursors, transaction demonstrations, and explicit secondary indexes. Add and test their separate SQL scripts before marking those concepts as implemented in a submission checklist.

## Source

Prepared from the Campus Marketplace / UniTrade Campus Portal DBMS Project Phase 2 relational schema and its associated Phase 3 normalization documentation.
