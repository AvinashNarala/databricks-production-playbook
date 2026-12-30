# Deletion Vectors in Delta Lake

If deletion vectors avoid rewriting Parquet files, where does the deleted data actually go?

Short answer: nowhere, at first. A deletion vector is a soft delete. Delta marks rows as deleted in a companion structure and readers skip them. The old rows still sit in the original Parquet files until a rewrite physically applies the marks.

## Why this matters in production

- A MERGE updating just 180K rows was taking 22 minutes on a table where every touched file got rewritten. With deletion vectors, the same pattern dropped to about 6 minutes in my case, because unchanged rows in touched files no longer get copied.
- Soft delete is not physical delete. For privacy erasure or compliance, you must purge and then vacuum. Reporting "deleted" after a DELETE statement alone is wrong.
- Enabling deletion vectors upgrades the table protocol. Older readers that do not understand them can no longer read the table. Check every consumer before you flip the property.

## What physically applies the marks

- `OPTIMIZE` rewrites files it compacts, which applies marks in those files. It does not guarantee every marked file gets rewritten.
- `REORG TABLE ... APPLY (PURGE)` rewrites all files that carry deletion vector marks. This is the explicit, auditable option.
- Auto compaction during writes can also rewrite marked files.
- `VACUUM` then removes the old file versions, after the retention period. Purge without vacuum still leaves the old bytes in storage.

## Example

[deletion_vectors.sql](deletion_vectors.sql) shows enabling the property, a MERGE pattern, and the purge plus vacuum sequence for physical removal.

## Checklist

- Confirm reader compatibility across every engine that touches the table.
- Measure MERGE, UPDATE and DELETE before and after on your own data shape. Small scattered changes benefit most.
- Schedule purge deliberately. Do not let soft deletes accumulate forever and then surprise you in a scan.
- For erasure requests: purge, vacuum past retention, then verify.
