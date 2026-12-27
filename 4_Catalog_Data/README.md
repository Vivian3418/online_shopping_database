# V4 catalog data

Synthetic merchandise data, not scraped from Amazon. Prices are in USD. The 38 categories consist of 11 roots, 24 second-level categories, and 3 third-level headphone categories. There are 192 products, all assigned to leaf categories. Existing mock product IDs are retained; headphone category assignments are split into the new third-level leaves. Category and product IDs are practice-data identifiers, not Amazon IDs.

- Recommended: run the V4 schema and then [02_catalog_seed_v4.sql](../3_Database_Scripts/02_catalog_seed_v4.sql) on an empty catalog. The procedure inserts roots, second-level nodes, third-level nodes, then products, and rolls back on error.
- Alternative: open the two CSV files in Excel or import them in Workbench. Resolve blank parent IDs as SQL NULL, not empty strings or zero; import roots first, then each child level, then products. Omit the generated root_category_name column. Do not import the CSVs after running the seed script.
- Expected: 38 categories, 192 products, no orphan or non-leaf product references.

The CSVs are Excel-readable import data. They replace the flat classification used in the earlier V3 workbook.
