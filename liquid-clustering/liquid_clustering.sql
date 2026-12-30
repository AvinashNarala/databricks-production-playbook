-- Liquid clustering patterns. Synthetic table names.

-- 1. New table with explicit clustering keys.
--    Choose columns your queries actually filter and join on.
CREATE TABLE main.analytics.events (
  event_date  DATE,
  customer_id BIGINT,
  region      STRING,
  amount      DECIMAL(12, 2)
)
CLUSTER BY (event_date, customer_id);

-- 2. Or let Databricks choose and adapt keys.
--    CLUSTER BY AUTO requires predictive optimization on a
--    Unity Catalog managed table.
-- CREATE TABLE main.analytics.events_auto (...)
-- CLUSTER BY AUTO;

-- 3. Incremental clustering of new data.
OPTIMIZE main.analytics.events;

-- 4. Change keys when query patterns change.
--    This is metadata only. Existing files keep the old layout
--    until a FULL optimize reclusters them.
ALTER TABLE main.analytics.events
CLUSTER BY (event_date, region);

OPTIMIZE main.analytics.events FULL;

-- 5. Migrate an unpartitioned ZORDER table.
-- ALTER TABLE main.analytics.legacy_events
-- CLUSTER BY (event_date, customer_id);
-- OPTIMIZE main.analytics.legacy_events FULL;
-- After migration, stop running OPTIMIZE ... ZORDER BY on it.
-- Liquid clustering and ZORDER do not combine on one table.

-- 6. Inspect the layout you actually have.
DESCRIBE DETAIL main.analytics.events;
