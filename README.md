# online_shopping_database

A relational database for online shopping using MySQL.

## V4: hierarchical categories

V4 extends the V3 split-shipment design with a recursive Category entity, allowing nested merchandise departments and subcategories without changing the Product table structure.

- [DDS overview](1_DDS/1.0%20DDS%20Overview.md)
- [Conceptual design](1_DDS/1.1%20Conceptual%20Design.md)
- [Logical design](1_DDS/1.2%20Logical%20Design.md)
- [Physical design](1_DDS/1.3%20Physical%20Design.md)
- [Security and permissions](1_DDS/1.4%20Security%20and%20Permissions.md)
- [Data dictionary](2_Data_Dictionary/2.0%20Data%20Dictionary.md)

### Run in MySQL Workbench

1. Run [online_shopping_v4.sql](3_Database_Scripts/online_shopping_v4.sql) (MySQL 8.0.16+) to create the separate `online_shopping_v4` schema.
2. On a fresh, empty catalog, run [02_catalog_seed_v4.sql](3_Database_Scripts/02_catalog_seed_v4.sql) for 38 categories and 192 mock products. Alternatively use the [catalog CSV files](4_Catalog_Data/README.md).
3. Verify the category and product counts and the non-leaf product check (expected zero).

V4 is fresh-schema DDL, not an in-place migration. Existing V3 data is not copied or removed. Category cycle prevention, leaf-only product assignment and ancestor visibility require application validation.

### Previous versions

The [V3 SQL](3_Database_Scripts/online_shopping_v3.sql) is preserved. The original schema, demo and user scripts retain their original scope and should not be executed against V4 without adapting them.
