-- Unity Catalog: managed vs external tables
-- Synthetic names only. Replace catalog, schema and paths with your own.
-- The choice is about who controls the data files, not about governance:
-- Unity Catalog governs access, auditing and lineage for both types.

-- 1. Managed table: no LOCATION.
-- Unity Catalog stores the files in the managed storage location defined
-- on the schema, catalog or metastore, and manages their lifecycle.
-- Dropping this table deletes the data files after the recovery period
-- (7 days by default).
CREATE TABLE IF NOT EXISTS main.sales.orders_managed (
  order_id BIGINT,
  order_date DATE,
  customer_id BIGINT,
  amount DECIMAL(18, 2)
)
USING DELTA;

-- 2. External table: you specify LOCATION inside a registered
-- external location, so you own the files and their cleanup.
-- Dropping this table removes only the catalog metadata.
-- The files remain at the location until you delete them.
CREATE TABLE IF NOT EXISTS main.sales.orders_external (
  order_id BIGINT,
  order_date DATE,
  customer_id BIGINT,
  amount DECIMAL(18, 2)
)
USING DELTA
LOCATION 's3://example-bucket/sales/orders_external';

-- 3. Confirm what you actually created before you drop, move or
-- clean up any table. Look for the table type and its location
-- in the detailed information section of the output.
DESCRIBE EXTENDED main.sales.orders_managed;
DESCRIBE EXTENDED main.sales.orders_external;

-- 4. Audit a whole schema instead of checking tables one by one.
-- Count managed vs external so leftover external tables, whose files
-- nobody cleans up, are visible in one query.
SELECT
  table_catalog,
  table_schema,
  table_name,
  table_type
FROM main.information_schema.tables
WHERE table_schema = 'sales'
ORDER BY table_type, table_name;
