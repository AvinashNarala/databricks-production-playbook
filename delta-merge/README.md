# Delta MERGE Performance

Is your Databricks MERGE silently eating your SLA?

MERGE feels like the correct incremental pattern, right up until it rewrites far more data than the change set justifies. In one case I wrote about, MERGE was about 5x slower than an overwrite for the same job, and the hidden mistake was in how much of the table each run touched.

The core idea: MERGE cost follows the files it touches, not the rows it changes. A small change set scattered across many files can rewrite far more than it updates, unless deletion vectors or good pruning stop it.

## Example

[delta_merge.sql](delta_merge.sql) covers four steps:

1. Deduplicate the source, because two source rows matching one target row fail the MERGE.
2. Prune in the `ON` clause with a date predicate, so Delta can skip files outside the window the change set can touch.
3. Measure the rewrite with `DESCRIBE HISTORY`: compare `numTargetRowsCopied` with inserted, updated and deleted rows, and check `numTargetDeletionVectorsAdded`.
4. Consider a partition scoped overwrite when one run rebuilds a whole recent partition anyway.

## MERGE or overwrite: decision table

| Situation | Reach for |
| --- | --- |
| Small change set, keys clustered, deletion vectors on | MERGE, and verify copied rows stay low |
| Change set rebuilds most of a recent partition | Partition scoped overwrite, measured against MERGE |
| Updates scattered across the full table history | Fix layout or pruning first, MERGE will keep rewriting |
| Full snapshot sync with deletes | MERGE with `WHEN NOT MATCHED BY SOURCE`, bounded by a condition so it does not scan everything |

## SLA checklist

- Record rows changed, files removed, rows copied unchanged, deletion vectors added, bytes written and duration for every run.
- Alert when copied rows grow faster than changed rows. That ratio is the early warning, not cluster size.
- Deduplicate the source on the merge key before every MERGE.
- Keep a pruning predicate in the `ON` clause that matches how the table is clustered or partitioned.
- Check whether deletion vectors are enabled, and whether the MERGE actually wrote them. A partitioned table can rewrite touched files instead.
- Re-test MERGE against overwrite whenever the change set size or layout changes. Yesterday's winner is not a permanent answer.

## Questions to ask before blaming the cluster

- How many rows change per run, and how many files do those rows live in?
- Are deletion vectors enabled, so unchanged rows in touched files are not copied?
- Does the merge condition let Delta prune files, or does it scan everything?
- Would a partition scoped overwrite touch less data than the MERGE?
- What do files scanned, bytes written and duration say, run over run?
