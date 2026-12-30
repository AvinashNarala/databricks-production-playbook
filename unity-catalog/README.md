# Unity Catalog in Production

Two Unity Catalog topics from my writing:

1. **Untitled lineage entries.** You open lineage for a table and find an "Untitled" entry where the Delta table should be. Lineage is only as good as the way jobs and tables were created and referenced.
2. **Managed vs external tables.** The decision quietly inflates or controls your cloud bill, and it affects who manages storage, lifecycle and cleanup.

## Decision prompts

- Who owns the storage location and its lifecycle policy?
- What happens to the data when the table is dropped?
- Which engines outside Databricks need to read this table?
- Is lineage captured from the actual production job, or from ad hoc notebooks?

A full decision table is next on the [roadmap](../ROADMAP.md).
