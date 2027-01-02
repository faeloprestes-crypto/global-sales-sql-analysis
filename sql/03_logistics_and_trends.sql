-- [Step 3.1 | Shipping Mode Economics]
-- Goal: evaluate revenue, profit, net margin, and shipping cost by Ship_Mode.
-- Check: unprofitable_rate_pct, net_margin_pct, total_shipping, and avg_shipping_cost.
-- Risk: join strictly on "Ship_id" to avoid the N:M fan-out observed in Step 1.2.
SELECT
    s."Ship_Mode" AS ship_mode,
    COUNT(*) AS order_lines,
    COUNT(*) FILTER (WHERE mf."Profit" < 0) AS unprofitable_rows,
    ROUND(
        (100.0 * COUNT(*) FILTER (WHERE mf."Profit" < 0) / NULLIF(COUNT(*), 0))::numeric,
        2
    ) AS unprofitable_rate_pct,
    ROUND(SUM(mf."Sales")::numeric, 2) AS total_revenue,
    ROUND(SUM(mf."Profit")::numeric, 2) AS total_profit,
    ROUND(
        (100.0 * SUM(mf."Profit") / NULLIF(SUM(mf."Sales"), 0))::numeric,
        2
    ) AS net_margin_pct,
    ROUND(SUM(mf."Shipping_Cost")::numeric, 2) AS total_shipping,
    ROUND(AVG(mf."Shipping_Cost")::numeric, 2) AS avg_shipping_cost
FROM db_global_sales.market_fact mf
JOIN db_global_sales.shipping_dimen s
    ON mf."Ship_id" = s."Ship_id"
GROUP BY s."Ship_Mode"
ORDER BY total_profit ASC;

-- [Step 3.2 | Order Priority Margin]
-- Goal: compare revenue, profit, and loss rate across Order_Priority tiers.
-- Check: whether CRITICAL/HIGH orders underperform LOW/NOT SPECIFIED on margin.
-- Risk: deduplicate orders_dimen by "Ord_id" first to preserve the 8,399-row fact grain.
WITH orders_dedup AS (
    SELECT DISTINCT ON ("Ord_id")
        "Ord_id",
        "Order_Priority"
    FROM db_global_sales.orders_dimen
    ORDER BY "Ord_id"
)
SELECT
    o."Order_Priority" AS order_priority,
    COUNT(*) AS order_lines,
    COUNT(*) FILTER (WHERE mf."Profit" < 0) AS unprofitable_rows,
    ROUND(
        (100.0 * COUNT(*) FILTER (WHERE mf."Profit" < 0) / NULLIF(COUNT(*), 0))::numeric,
        2
    ) AS unprofitable_rate_pct,
    ROUND(SUM(mf."Sales")::numeric, 2) AS total_revenue,
    ROUND(SUM(mf."Profit")::numeric, 2) AS total_profit,
    ROUND(
        (100.0 * SUM(mf."Profit") / NULLIF(SUM(mf."Sales"), 0))::numeric,
        2
    ) AS net_margin_pct
FROM db_global_sales.market_fact mf
JOIN orders_dedup o
    ON mf."Ord_id" = o."Ord_id"
GROUP BY o."Order_Priority"
ORDER BY total_profit ASC;

-- [Step 3.3 | Yearly Performance]
-- Goal: track annual revenue, profit, net margin, and average discount from 2009 to 2012.
-- Check: whether profit growth keeps pace with revenue and discount trends.
-- Risk: relies on valid DD-MM-YYYY strings; keep orders deduplicated by "Ord_id".
WITH orders_parsed AS (
    SELECT DISTINCT ON ("Ord_id")
        "Ord_id",
        EXTRACT(YEAR FROM TO_DATE("Order_Date", 'DD-MM-YYYY'))::int AS order_year
    FROM db_global_sales.orders_dimen
    WHERE "Order_Date" ~ '^\d{2}-\d{2}-\d{4}$'
    ORDER BY "Ord_id"
)
SELECT
    o.order_year,
    COUNT(*) AS order_lines,
    ROUND(SUM(mf."Sales")::numeric, 2) AS total_revenue,
    ROUND(SUM(mf."Profit")::numeric, 2) AS total_profit,
    ROUND(
        (100.0 * SUM(mf."Profit") / NULLIF(SUM(mf."Sales"), 0))::numeric,
        2
    ) AS net_margin_pct,
    ROUND(AVG(mf."Discount")::numeric, 4) AS avg_discount
FROM db_global_sales.market_fact mf
JOIN orders_parsed o
    ON mf."Ord_id" = o."Ord_id"
GROUP BY o.order_year
ORDER BY o.order_year;
