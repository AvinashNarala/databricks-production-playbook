# Schema Evolution: Flattening Evolving JSON Without a Data Contract

No data contract. A source whose JSON shape drifts. A flattening job that breaks every time a new field appears, or worse, keeps running while the new field quietly disappears.

Schema evolution is where "just infer it" goes to die in production. The fix is not one option. It is deciding, per table, what a schema change should do: land as a new column, land in a rescue column for review, or stop the pipeline until a human decides.

## Two schemas have to agree

With Auto Loader there are two schemas in play, and they evolve independently:

1. The reader schema, which Auto Loader infers and stores at `cloudFiles.schemaLocation`.
2. The Delta table schema on the write side.

When Auto Loader evolves its schema, the Delta table must evolve too, or the write fails. That is what `mergeSchema` on the write side is for. Turning on only one of the two is a classic half-fix: the stream accepts the new column, then the table refuses it.

## Pick the evolution mode on purpose

`cloudFiles.schemaEvolutionMode` decides what a new column does. Choose it per table, not by default:

| Mode | What happens on a new column | Fits |
| --- | --- | --- |
| `addNewColumns` | The column is added to the stored schema, the stream stops, and a restart picks it up. | Bronze tables that should follow the source. Pair it with job retries so the restart is automatic, not an incident. |
| `addNewColumnsWithTypeWidening` | New columns are added and compatible type changes, such as int to long, are widened instead of rescued. Databricks Runtime 16.4 and above, public preview at the time of writing. | Sources where numeric types grow over time. |
| `rescue` | The schema does not change and the stream does not stop. Unexpected fields land in `_rescued_data` as JSON. | Tables whose downstream consumers rely on a fixed shape, where new fields should be reviewed before they become columns. |
| `failOnNewColumns` | The stream stops and stays stopped until someone acts. | Strict contracts, where a surprise column really should block the load. |
| `none` | New columns are ignored. | Rarely. Without a rescue column, data can be quietly lost. |

## Renames and drops are not what they look like

- A renamed column is treated as a new column added, with the old column populated with NULL for new rows. Nothing maps the old name to the new name for you. If a rename matters, plan it as a migration: add the new column, backfill or coalesce, then retire the old one.
- A dropped column is a soft delete. New rows get NULL in that column. A dashboard reading it will not error, it will just start showing blanks, so alert on null rates for columns you care about.
- A type change that is not a supported widening does not evolve. With rescue configured it lands in `_rescued_data`; otherwise it needs a manual schema change.

## Schema hints: pin what matters, infer the rest

Inference is a guess based on the first files it samples. For JSON, columns are inferred as strings by default unless `cloudFiles.inferColumnTypes` is on, and a column inferred from early files can still end up with the wrong type.

Use `cloudFiles.schemaHints` to pin the columns you know, and let inference handle the rest:

```python
.option("cloudFiles.schemaHints", "order_id BIGINT, amount DECIMAL(12,2), order_ts TIMESTAMP")
```

Hints only apply when you do not pass a full schema. A value that does not match its hinted type is not dropped: it goes to `_rescued_data` and the column is left NULL. That is safe, but only if someone is watching the rescue column.

## Flattening: explicit beats inferred downstream

Bronze can follow the source. Silver should not. When flattening nested JSON into a table other people query:

- Select fields explicitly with their types, instead of expanding whatever struct inference produced this week. A new nested field then changes nothing downstream until you choose to expose it.
- Keep the raw payload or the rescue column available in bronze, so a field you ignored today can be backfilled tomorrow without re-ingesting.
- Treat a new field as a contract question, not a parsing question: who owns it, what does it mean, and does it replace an existing field?

## Watch the rescue column

`_rescued_data` captures fields that do not match the current schema, including type mismatches and, in rescue mode, every new column. It is added automatically when Auto Loader infers the schema. It only helps if it is monitored. A daily check on rescued row share turns schema drift into a note in the morning instead of a broken dashboard. The example file includes that query.

## Example

[schema_evolution.py](schema_evolution.py) covers four steps:

1. Ingest JSON with Auto Loader in rescue mode, with schema hints pinning the columns that matter.
2. Write to a Delta bronze table with `mergeSchema` so accepted columns can land.
3. Flatten explicitly into a silver table with named, typed fields.
4. Monitor `_rescued_data` share per day so drift is visible.

## Checklist when a flattening job breaks on a new field

- Which schema refused it: the Auto Loader reader schema, or the Delta table on write?
- What is `cloudFiles.schemaEvolutionMode` set to, and was that a decision or a default?
- Is `mergeSchema` set on the write side to match?
- Did the field arrive as a rename, so the old column is now filling with NULL?
- What is in `_rescued_data` for the last day, and is the rescued share growing?
- Who owns the source change, and is the new field additive or a replacement?

References: Databricks documentation, "Schema evolution in Databricks", "Auto Loader best practices" and "Common data loading patterns", docs.databricks.com.
