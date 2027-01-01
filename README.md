# Databricks Production Playbook

Practical Databricks and Delta Lake patterns from real production problems, written for data engineers who run these systems every day.

By [Avinash Narala](https://www.linkedin.com/in/avinash-narala/), Specialist Data Engineer working with Databricks, PySpark, Python and SQL. These notes grow out of the topics I write about on LinkedIn and Medium: metric views, deletion vectors, liquid clustering, MERGE performance, Unity Catalog, and storage cost.

Every example here uses synthetic table names. Nothing in this repo contains client data or client code.

## Start here

| Topic | Production problem | Folder |
| --- | --- | --- |
| Metric Views | Same metric, different numbers across dashboards. Materialization fails while the view works. | [metric-views](metric-views/) |
| Deletion Vectors | A MERGE touching 180K rows took 22 minutes. Where does deleted data actually go? | [deletion-vectors](deletion-vectors/) |
| Liquid Clustering | A 12 second query became a 4 minute production problem. Files scanned dropped from 312 to 18 after the switch. | [liquid-clustering](liquid-clustering/) |
| Delta MERGE performance | MERGE silently eating the SLA, and when an overwrite is faster. | [delta-merge](delta-merge/) |
| Unity Catalog | Untitled lineage entries, and managed vs external table cost decisions. | [unity-catalog](unity-catalog/) |
| Storage growth | A table thought of as 35GB growing toward 400GB: OPTIMIZE without VACUUM, and retention nobody chose. | [storage-growth](storage-growth/) |
| Schema evolution | Flattening evolving JSON with no data contract, and external table recreate failures. | [schema-evolution](schema-evolution/) |
| Job reliability | An 18 hour job run, and designing smarter timeouts. | [job-reliability](job-reliability/) |

## How this repo grows

One small, useful addition at a time: a worked SQL example, a checklist, a failure mode, or a decision table. See [ROADMAP.md](ROADMAP.md) for what is coming next and [CONTRIBUTING.md](CONTRIBUTING.md) if you want to suggest a topic or fix an example.

## Related work

- Portfolio: https://avinashnarala.github.io
- Daily AI and data news digest: https://github.com/AvinashNarala/Daily_News_Summarizer_AI
- LinkedIn: https://www.linkedin.com/in/avinash-narala/

## License

MIT. Use these patterns in your own pipelines.
