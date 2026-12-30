-- Deletion vectors: enable, merge, purge, vacuum.
-- Synthetic table names. Adapt catalog, schema and keys to your table.

-- 1. Enable deletion vectors on an existing Delta table.
--    This upgrades the table protocol, so confirm every reader
--    supports deletion vectors first.
ALTER TABLE main.analytics.customer_events
SET TBLPROPERTIES ('delta.enableDeletionVectors' = true);

-- Or at creation time:
-- CREATE TABLE main.analytics.customer_events (...)
-- TBLPROPERTIES ('delta.enableDeletionVectors' = true);

-- 2. A typical incremental MERGE. With deletion vectors, rows that
--    change are soft deleted in their original files and only the
--    new row versions are written, instead of rewriting whole files.
MERGE INTO main.analytics.customer_events AS target
USING main.analytics.customer_events_updates AS source
ON target.event_id = source.event_id
WHEN MATCHED THEN UPDATE SET *
WHEN NOT MATCHED THEN INSERT *;

-- 3. Physically apply soft deletes when you need them gone,
--    for example for an erasure request or a scheduled cleanup.
REORG TABLE main.analytics.customer_events APPLY (PURGE);

-- 4. Remove old file versions that still contain the deleted rows.
--    VACUUM respects the retention threshold, so physical removal
--    completes only after that window passes.
VACUUM main.analytics.customer_events;

-- Routine maintenance alternative: OPTIMIZE compacts small files
-- and applies deletion vector marks in the files it rewrites.
-- OPTIMIZE main.analytics.customer_events;
