-- Databricks Metric View example over the built in samples.tpch data.
-- Replace main.analytics with a catalog and schema you can write to.
-- Metric views need Unity Catalog and a recent Databricks Runtime.
-- Materialization additionally needs serverless compute. Check the
-- current requirements in the Databricks docs for your workspace.

CREATE OR REPLACE VIEW main.analytics.orders_metric_view
WITH METRICS
LANGUAGE YAML
AS $$
version: 1.1
comment: Orders metrics, defined once for every dashboard
source: samples.tpch.orders
dimensions:
  - name: order_month
    expr: DATE_TRUNC('MONTH', o_orderdate)
  - name: order_status
    expr: o_orderstatus
  - name: order_priority
    expr: o_orderpriority
measures:
  - name: order_count
    expr: COUNT(1)
  - name: total_revenue
    expr: SUM(o_totalprice)
  - name: unique_customers
    expr: COUNT(DISTINCT o_custkey)
materialization:
  schedule: every 6 hours
  mode: relaxed
  materialized_views:
    - name: monthly_status_revenue
      type: aggregated
      dimensions:
        - order_month
        - order_status
      measures:
        - order_count
        - total_revenue
$$;

-- Query at month grain. The optimizer can rewrite this to the
-- materialized aggregate above.
SELECT
  order_month,
  MEASURE(order_count)   AS order_count,
  MEASURE(total_revenue) AS total_revenue
FROM main.analytics.orders_metric_view
GROUP BY ALL
ORDER BY order_month;

-- Query at a different grain with the same definition.
-- Note: unique_customers is a distinct count. Verify it at every
-- grain you publish, because distinct counts do not always roll up
-- from a precomputed aggregate.
SELECT
  order_priority,
  MEASURE(unique_customers) AS unique_customers,
  MEASURE(total_revenue)    AS total_revenue
FROM main.analytics.orders_metric_view
GROUP BY ALL
ORDER BY order_priority;
