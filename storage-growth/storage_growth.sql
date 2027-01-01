-- Storage growth: OPTIMIZE and VACUUM discipline
-- Synthetic names only. Replace catalog and schema with your own.
-- OPTIMIZE compacts small files but does not delete the files it
-- replaced. VACUUM deletes removed files once they age past the
-- retention window, 7 days by default.

-- 1. Start with live size: current file count and size in bytes.
-- Compare this with total storage for the table location.
-- A large gap means removed files are waiting on retention.
DESCRIBE DETAIL main.sales.orders;

-- 2. Check the retention properties before changing anything.
-- delta.deletedFileRetentionDuration is the VACUUM window.
-- delta.logRetentionDuration is how far back history is kept.
-- No row for a property means the default applies.
SHOW TBLPROPERTIES main.sales.orders;

-- 3. Compact small files. Scope with WHERE when only recent
-- data changed, so you do not rewrite the whole table.
-- Expect storage to rise right after this step, not fall:
-- the replaced files stay for time travel and concurrent readers.
OPTIMIZE main.sales.orders
WHERE order_date >= CURRENT_DATE() - INTERVAL 7 DAYS;

-- 4. Preview cleanup before deleting anything.
-- DRY RUN lists the files VACUUM would remove.
VACUUM main.sales.orders DRY RUN;

-- 5. Delete removed files older than the retention window.
-- Schedule this. A one off run does not keep up with a table
-- that rewrites files every day.
VACUUM main.sales.orders;

-- 6. Set retention explicitly only when your recovery need
-- differs from the 7 day default. On current Databricks
-- runtimes this table property is the dial, not a RETAIN
-- clause on VACUUM. Databricks recommends at least 7 days.
-- Example: 30 days because a stated recovery process needs it.
ALTER TABLE main.sales.orders
SET TBLPROPERTIES ('delta.deletedFileRetentionDuration' = '30 days');

-- 7. Confirm maintenance actually ran. Look for OPTIMIZE and
-- VACUUM operations in recent history instead of trusting
-- that a scheduled job did what its name says.
DESCRIBE HISTORY main.sales.orders LIMIT 20;
