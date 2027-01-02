-- [Step 0.1 | Fact Table Baseline]
-- Goal: capture the true grain of market_fact, distinct keys, loss count, and sales range.
-- Check: total_lines_fact (expected 8,399), unprofitable rows, and min/max sales.
-- Risk: DBeaver tree row estimates (e.g., 1000K) can be approximate; always verify with COUNT(*).
SELECT
    COUNT(*) AS total_lines_fact,
    COUNT(DISTINCT "Ord_id") AS distinct_orders,
    COUNT(DISTINCT "Prod_id") AS distinct_products,
    COUNT(DISTINCT "Ship_id") AS distinct_ships,
    COUNT(DISTINCT "Cust_id") AS distinct_customers,
    COUNT(*) FILTER (WHERE "Profit" < 0) AS unprofitable_rows,
    MIN("Sales") AS min_sales,
    MAX("Sales") AS max_sales
FROM db_global_sales.market_fact;

-- [Step 1.1 | Dimension Cardinality]
-- Goal: confirm the grain and key uniqueness of dimension tables before building JOINs.
-- Check: total_lines vs. distinct technical keys and shared Order_IDs.
-- Risk: repeated Order_IDs across dimensions indicate N:M relationships that can inflate joins.
SELECT
    'orders_dimen' AS table_name,
    COUNT(*) AS total_lines,
    COUNT(DISTINCT "Ord_id") AS ord_id_distinct,
    COUNT(DISTINCT "Order_ID") AS order_id_distinct
FROM db_global_sales.orders_dimen
UNION ALL
SELECT
    'shipping_dimen',
    COUNT(*),
    COUNT(DISTINCT "Ship_id"),
    COUNT(DISTINCT "Order_ID")
FROM db_global_sales.shipping_dimen
UNION ALL
SELECT
    'prod_dimen',
    COUNT(*),
    COUNT(DISTINCT "Prod_id"),
    COUNT(DISTINCT "Product_Sub_Category")
FROM db_global_sales.prod_dimen;

-- [Step 1.2 | Referential Integrity & Fan-out Check]
-- Goal: detect orphan foreign keys and measure row multiplication when chaining LEFT JOINs.
-- Check: no_match_* counts (expected 0) and whether total_fact stays at 8,399.
-- Risk: DO NOT use chained LEFT JOINs directly for Sales/Profit sums; 142,783 rows was observed here.
SELECT
    COUNT(*) AS total_fact,
    COUNT(*) FILTER (WHERE p."Prod_id" IS NULL) AS no_match_prod,
    COUNT(*) FILTER (WHERE o."Ord_id" IS NULL) AS no_match_orders,
    COUNT(*) FILTER (WHERE s."Ship_id" IS NULL) AS no_match_shipping
FROM db_global_sales.market_fact mf
LEFT JOIN db_global_sales.prod_dimen p
    ON mf."Prod_id" = p."Prod_id"
LEFT JOIN db_global_sales.orders_dimen o
    ON mf."Ord_id" = o."Ord_id"
LEFT JOIN db_global_sales.shipping_dimen s
    ON mf."Ship_id" = s."Ship_id";

-- [Step 1.3 | Date Validation & Lead Time]
-- Goal: safely parse DD-MM-YYYY text dates into DATE, verify date range, and compute shipping lead time.
-- Check: invalid date counts (expected 0), shipping_before_order (expected 0), min/max dates, and avg days.
-- Risk: joining orders_dimen and shipping_dimen on Order_ID evaluates pairs, not pure fact grain.
WITH converted_dates AS (
    SELECT
        o."Order_ID",
        s."Ship_id",
        CASE
            WHEN o."Order_Date" ~ '^\d{2}-\d{2}-\d{4}$'
            THEN TO_DATE(o."Order_Date", 'DD-MM-YYYY')
        END AS order_date,
        CASE
            WHEN s."Ship_Date" ~ '^\d{2}-\d{2}-\d{4}$'
            THEN TO_DATE(s."Ship_Date", 'DD-MM-YYYY')
        END AS ship_date
    FROM db_global_sales.orders_dimen o
    LEFT JOIN db_global_sales.shipping_dimen s
        ON o."Order_ID" = s."Order_ID"
)
SELECT
    COUNT(*) AS evaluated_lines,
    COUNT(*) FILTER (WHERE order_date IS NULL) AS order_invalid_date,
    COUNT(*) FILTER (WHERE ship_date IS NULL) AS ship_invalid_date,
    MIN(order_date) AS start_orders,
    MAX(order_date) AS end_orders,
    COUNT(*) FILTER (WHERE ship_date < order_date) AS shipping_before_order,
    ROUND(AVG(ship_date - order_date)::numeric, 2) AS average_shipping_days
FROM converted_dates;
