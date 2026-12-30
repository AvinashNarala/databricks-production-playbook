# Schema Evolution

No data contracts. A MongoDB source whose JSON shape drifts. A flattening job that breaks every time a new field appears.

Schema evolution is where "just infer it" goes to die in production.

## Topics queued here

- Flattening evolving JSON in Databricks without an explicit schema, and where that approach stops being safe
- Delta Lake schema evolution surprises, including why recreating an external table can fail after a merge
- Defensive patterns: schema hints, rescued data, contract tests at ingestion

See the [roadmap](../ROADMAP.md) for order.
