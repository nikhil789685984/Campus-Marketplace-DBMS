# Normalization notes — UniTrade Campus Portal

The Phase 3 project document describes normalization of the Campus Marketplace universal relation and decomposition into entity-based relations. The implemented relational schema is provided separately in `sql/01_schema.sql`.

The schema separates independent entities and relationships, including:
- USER and USER_PHONE (multivalued phone numbers are stored separately)
- CATEGORY and LISTING
- PICKUP_LOCATION and PICKUP_SLOT (weak entity represented with a composite key)
- TRANSACTION and RENTAL_AGREEMENT
- REVIEW and DISPUTE
- USER_FAVORITES (many-to-many association)
- BOOK_DETAILS (textbook subtype/details)

Primary keys, candidate/alternate uniqueness where specified, and foreign keys represent the dependencies described in the project documentation.

This note summarizes the documented design; it is not a substitute for a formal normalization proof. The full functional-dependency analysis and decomposition should be retained in the submitted Phase 3 PDF.
