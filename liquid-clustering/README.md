# Liquid Clustering vs ZORDER and Partitioning

A 12 second query became a 4 minute problem in production. The fix was not a bigger cluster. It was the data layout: moving from ZORDER to liquid clustering cut files scanned from 312 to 18 for that query pattern.

A related lesson from the same era: a single partitioning decision once turned a 12 minute Databricks job into a 2 hour nightmare. Layout choices are performance choices, and the wrong one compounds quietly.

## Decision guide

| Situation | Reach for |
| --- | --- |
| New Delta table on Databricks | Liquid clustering, explicit keys or `CLUSTER BY AUTO` |
| Query patterns still evolving | Liquid clustering, keys can change without rewriting history |
| Existing partitioned table that works | Leave it until you have a measured reason to migrate |
| Legacy table already on ZORDER | Migrate when maintenance cost or scan counts say so, measure first |

## Rules that bite people

- Liquid clustering does not combine with partitioning or ZORDER on the same table. Pick one layout strategy.
- Changing clustering keys is a metadata change. Existing data keeps the old layout until `OPTIMIZE ... FULL` reclusters it. Incremental `OPTIMIZE` only handles new data.
- `CLUSTER BY AUTO` needs predictive optimization on Unity Catalog managed tables. It is not magic on every table type.
- Clustering keys should match real filter and join columns, in a sensible order, up to four keys. More keys is not automatically better.

## Example

[liquid_clustering.sql](liquid_clustering.sql) covers create, auto, key change, and migration from ZORDER.

## Measure, do not guess

Before and after any layout change, record: files scanned, bytes scanned, query duration, and OPTIMIZE duration. If those numbers do not improve for your real queries, the migration was decoration.
