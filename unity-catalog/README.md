# Unity Catalog in Production

Two Unity Catalog topics from my writing:

1. **Untitled lineage entries.** You open lineage for a table and find an "Untitled" entry where the Delta table should be. Lineage is only as good as the way jobs and tables were created and referenced.
2. **Managed vs external tables.** The decision quietly inflates or controls your cloud bill, and it affects who manages storage, lifecycle and cleanup.

## The core idea

Unity Catalog governs every registered table: access control, auditing and lineage. The managed vs external choice is not about governance. It is about who controls the underlying data files in your cloud account: their storage location, file organization, optimization and deletion.

Get that one distinction right and most of the surprises disappear.

## Managed vs external: decision table

| Question | Managed table | External table |
| --- | --- | --- |
| Who picks the storage location? | Unity Catalog, in the managed storage location set on the schema, catalog or metastore | You, with `LOCATION` inside a registered external location |
| Who manages file lifecycle? | Unity Catalog: optimization, organization and deletion | You or an external system |
| What happens on `DROP TABLE`? | Metadata is removed and the data files are deleted after the recovery period, 7 days by default | Only the catalog metadata is removed. The data files remain where they are |
| Which formats? | Delta Lake and Apache Iceberg | Delta Lake, CSV, JSON, Avro, Parquet, ORC and TEXT |
| Typical fit | New tables that live primarily in Databricks. This is the default and recommended type | Data that must stay at a known path, is shared with tools outside Databricks, or already exists in your storage layout |

## Failure modes worth naming

- **Dropping an external table to free up space.** The table disappears from the catalog, the files stay in storage, and you keep paying for them. If the data must go, delete the files yourself after the drop.
- **Dropping a managed table assuming the files stay.** They stay only for the recovery window. After it expires, Unity Catalog deletes them permanently. Treat a managed drop as a data deletion with a grace period, not as unregistering a table.
- **Choosing external by habit.** Every external table is storage layout, cleanup and lifecycle work you now own. That is sometimes the right call, for shared paths and non-Databricks readers. It is rarely the right default.
- **Reading lineage as ground truth.** Lineage is captured from queries run on Databricks. Workloads outside Databricks, path based access and ad hoc notebooks can leave gaps or untitled entries. When lineage looks wrong, first check how the job actually references the table, by three part name or by path, before blaming the catalog.

## Example

[unity_catalog.sql](unity_catalog.sql) covers four steps:

1. Create a managed table with no `LOCATION`, so Unity Catalog owns the files.
2. Create an external table with `LOCATION` inside a registered external location, so you own the files.
3. Inspect any table with `DESCRIBE EXTENDED` to confirm its type and location before you drop, move or clean it up.
4. Audit a schema through `information_schema` to list which tables are managed and which are external, instead of checking one by one.

## Checklist before creating a table

- Will anything outside Databricks read these files directly by path? If yes, external has a real reason. If no, start managed.
- Who owns cleanup when this table is retired, and do they know a drop behaves differently for each type?
- Is the storage location part of a contract with another team or tool, or just a habit from the Hive metastore days?
- For external tables, is the path inside a registered external location with a storage credential, rather than passed around keys?
- After creation, does `DESCRIBE EXTENDED` show the type and location you intended?

## Questions to ask before blaming Unity Catalog

- Is this table managed or external, and who actually owns its files?
- Did the drop remove data, or only metadata?
- Is lineage missing because the workload runs outside Databricks, or references data by path?
- How many external tables in this schema exist for a stated reason, and how many are leftovers?

References: Databricks documentation, "Managed versus external assets in Unity Catalog" and "Databricks Unity Catalog table types", docs.databricks.com.
