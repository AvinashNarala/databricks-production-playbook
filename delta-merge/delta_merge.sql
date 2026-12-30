-- Delta MERGE performance: worked patterns with synthetic tables.
-- Replace catalog, schema and table names with your own.
-- Syntax checked against Databricks MERGE INTO and table history docs.

-- 1. Deduplicate the source first.
-- Two source rows matching one target row fail the MERGE with
-- DELTA_MULTIPLE_SOURCE_ROW_MATCHING_TARGET_ROW_IN_MERGE.
-- Keep the latest change per key before merging.
CREATE OR REPLACE TEMP VIEW order_changes_dedup AS
SELECT *
FROM (
  SELECT
    *,
    ROW_NUMBER() OVER (
      PARTITION BY order_id
      ORDER BY updated_at DESC
    ) AS rn
  FROM main.bronze.order_changes
)
WHERE rn = 1;

-- 2. Prune in the ON clause, not only in WHEN clauses.
-- The event_date predicate lets Delta skip files outside the window
-- the change set can touch. Without it, a small change set can scan
-- and rewrite files across the whole table.
MERGE INTO main.silver.orders AS t
USING order_changes_dedup AS s
ON t.order_id = s.order_id
   AND t.event_date >= current_date() - INTERVAL 7 DAYS
WHEN MATCHED AND s.updated_at > t.updated_at THEN
  UPDATE SET
    status = s.status,
    amount = s.amount,
    updated_at = s.updated_at
WHEN NOT MATCHED THEN
  INSERT (order_id, event_date, status, amount, updated_at)
  VALUES (s.order_id, s.event_date, s.status, s.amount, s.updated_at);

-- 3. Measure what the MERGE actually rewrote.
-- Compare numTargetRowsCopied with the rows changed. A copied count
-- far larger than inserted plus updated plus deleted means touched
-- files were rewritten. If numTargetDeletionVectorsAdded is 0 at the
-- same time, deletion vectors did not save the rewrite.
SELECT
  version,
  timestamp,
  operation,
  operationMetrics.numTargetRowsInserted AS rows_inserted,
  operationMetrics.numTargetRowsUpdated AS rows_updated,
  operationMetrics.numTargetRowsDeleted AS rows_deleted,
  operationMetrics.numTargetRowsCopied AS rows_copied_unchanged,
  operationMetrics.numTargetFilesRemoved AS files_removed,
  operationMetrics.numTargetDeletionVectorsAdded AS deletion_vectors_added
FROM (DESCRIBE HISTORY main.silver.orders)
WHERE operation = 'MERGE'
ORDER BY version DESC
LIMIT 10;

-- 4. Partition scoped overwrite, when it touches less data.
-- If one run rebuilds a whole recent partition anyway, replacing that
-- partition can be cheaper than a MERGE that rewrites the same files
-- row by row. Measure both with the history query above before
-- switching a production job.
-- INSERT OVERWRITE main.silver.orders
-- SELECT ... FROM main.bronze.orders_rebuilt
-- WHERE event_date = current_date() - INTERVAL 1 DAY;
