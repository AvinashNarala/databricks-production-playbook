# Roadmap

Small additions, one at a time, each tied to a real production problem.

## Done

- Metric Views: definition drift, materialization failure modes, worked example with materialized aggregate
- Deletion Vectors: soft delete vs physical delete, MERGE pattern, purge and vacuum sequence
- Liquid Clustering: decision guide vs ZORDER and partitioning, migration pattern
- Delta MERGE performance: when MERGE loses to overwrite, file rewrite behaviour, SLA checklist, worked SQL
- Unity Catalog: untitled lineage entries, managed vs external table decision table, worked SQL
- Storage growth: OPTIMIZE and VACUUM discipline, retention as the dial, worked SQL
- Schema evolution: flattening evolving JSON without a data contract, evolution modes, schema hints, rescued data monitoring, worked PySpark

## Next

- Job reliability: timeouts that catch 18 hour runs early, retry and alerting patterns
- PySpark patterns: skew handling, broadcast decisions, and reading a query plan without guessing

## Suggest a topic

Open an issue with the production problem, what you tried, and what the numbers did. Concrete beats theoretical here.
