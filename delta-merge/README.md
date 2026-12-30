# Delta MERGE Performance

Is your Databricks MERGE silently eating your SLA?

MERGE feels like the correct incremental pattern, right up until it rewrites far more data than the change set justifies. In one case I wrote about, MERGE was about 5x slower than an overwrite for the same job, and the hidden mistake was in how much of the table each run touched.

## Questions to ask before blaming the cluster

- How many rows change per run, and how many files do those rows live in?
- Are deletion vectors enabled, so unchanged rows in touched files are not copied?
- Does the merge condition let Delta prune files, or does it scan everything?
- Would a partition scoped overwrite touch less data than the MERGE?
- What do files scanned, bytes written and duration say, run over run?

Worked examples and a measurement checklist are next on the [roadmap](../ROADMAP.md).
