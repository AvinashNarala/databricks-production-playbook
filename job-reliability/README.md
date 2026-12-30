# Job Reliability

We once found a Databricks job that had been running for 18 hours. Nobody had designed it to fail fast, so it failed slow and expensive instead.

## Principles queued here

- Every production job gets a timeout based on its real duration distribution, not hope
- Retries need a budget and a reason. Blind retries turn one failure into three bills
- Alert on duration drift before the SLA breach, not after
- A job that cannot explain what it is waiting on is already an incident

See the [roadmap](../ROADMAP.md) for order.
