# Schema evolution patterns for evolving JSON on Databricks.
# Synthetic names only. Replace catalog, schema, volume and table names
# with your own before running.

# Step 1: ingest JSON with Auto Loader in rescue mode.
# The schema stays fixed, the stream does not stop on drift, and anything
# unexpected lands in _rescued_data for review. Schema hints pin the
# columns that matter while inference handles the rest.
bronze_stream = (
    spark.readStream.format("cloudFiles")
    .option("cloudFiles.format", "json")
    .option("cloudFiles.schemaLocation", "/Volumes/main/bronze/checkpoints/orders_schema")
    .option("cloudFiles.schemaEvolutionMode", "rescue")
    .option(
        "cloudFiles.schemaHints",
        "order_id BIGINT, amount DECIMAL(12,2), order_ts TIMESTAMP",
    )
    .load("/Volumes/main/bronze/landing/orders")
)

# Step 2: write to Delta with mergeSchema, so a column the reader accepts
# can also land in the table. Reader and table schemas evolve separately;
# both sides need to agree.
(
    bronze_stream.writeStream
    .option("checkpointLocation", "/Volumes/main/bronze/checkpoints/orders")
    .option("mergeSchema", "true")
    .trigger(availableNow=True)
    .toTable("main.bronze.orders")
)

# Step 3: flatten explicitly into silver. Named, typed fields mean a new
# nested field changes nothing downstream until you choose to expose it.
# The raw bronze table keeps _rescued_data, so ignored fields can be
# backfilled later without re-ingesting.
spark.sql(
    """
    CREATE OR REPLACE TABLE main.silver.orders AS
    SELECT
        order_id,
        amount,
        order_ts,
        customer.id   AS customer_id,
        customer.tier AS customer_tier
    FROM main.bronze.orders
    WHERE _rescued_data IS NULL
    """
)

# Step 4: monitor rescued data share per day. Drift should show up here
# before it shows up as blanks in a dashboard.
spark.sql(
    """
    SELECT
        date(order_ts) AS load_date,
        count(*) AS total_rows,
        count_if(_rescued_data IS NOT NULL) AS rescued_rows,
        round(100 * count_if(_rescued_data IS NOT NULL) / count(*), 2) AS rescued_pct
    FROM main.bronze.orders
    WHERE order_ts >= current_date() - INTERVAL 7 DAYS
    GROUP BY 1
    ORDER BY 1 DESC
    """
).show()

# Inspect what actually got rescued, with the source file for tracing.
spark.sql(
    """
    SELECT _rescued_data, count(*) AS rows_affected
    FROM main.bronze.orders
    WHERE _rescued_data IS NOT NULL
      AND order_ts >= current_date() - INTERVAL 1 DAY
    GROUP BY 1
    ORDER BY 2 DESC
    LIMIT 20
    """
).show(truncate=False)
