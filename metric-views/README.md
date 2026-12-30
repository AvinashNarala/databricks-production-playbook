# Databricks Metric Views

Same data. Same business metric. Different numbers across dashboards.

That is the problem metric views solve: define the metric once in Unity Catalog, and every dashboard, SQL query and Genie space computes it the same way.

## The two failure modes I keep seeing

1. **Definition drift.** Three dashboards each define "active customers" slightly differently. The numbers disagree and nobody trusts any of them. A metric view fixes this by holding one governed definition.
2. **Materialization surprises.** The metric view queries fine, but its materialization fails or never gets used. Materialization is a separate layer with its own requirements: serverless compute, a recent runtime, and a definition shape it can precompute. A working view does not guarantee a working materialization.

## Example

[orders_metric_view.sql](orders_metric_view.sql) defines an orders metric view over the built in `samples.tpch.orders` table, with an aggregated materialization for the monthly trend query. It runs in any workspace with Unity Catalog, after you replace the catalog and schema with your own.

Key points in the example:

- Dimensions are what you group by. Measures are what you aggregate.
- Query time uses `MEASURE(...)` and `GROUP BY ALL`, so the same definition works at any grain.
- The materialization block precomputes one aggregate. Queries that match it get rewritten automatically. Queries that do not match still work, they just read the source.
- Distinct count measures need care with aggregated materializations, because a distinct count precomputed at one grain cannot always be rolled up to a coarser grain correctly. Test the numbers at every grain you publish.

## Checklist before you publish a metric view

- One owner, one definition, one name the business recognises.
- Filter logic lives in the view, not copied into each dashboard.
- Every measure tested at the finest and coarsest grain consumers will use.
- Materialization checked separately: does it refresh, and do rewritten queries return identical numbers?
- Runtime and compute requirements confirmed for your workspace before you promise performance.

## Further reading

- My LinkedIn and Medium writing on metric views and materialization failure modes, linked from my profile: https://www.linkedin.com/in/avinash-narala/
