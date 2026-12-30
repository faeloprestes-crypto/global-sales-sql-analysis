# Global Sales Profitability & Logistics Analysis (PostgreSQL)

## Executive Summary
An end-to-end SQL portfolio project analyzing **8,399 order line items** (2009–2012) from the `db_global_sales` star schema in PostgreSQL. Although the business generates healthy top-line revenue, **50.8% of order lines (4,264 rows) are unprofitable**. This study isolates the root causes across product categories, subcategories, discount tiers, shipping modes, and order priorities.

## Data Quality & Engineering Gotchas
- **Case-sensitive identifiers:** Column names in PostgreSQL required double quotes (e.g., "Ord_id", "Profit", "Order_Date").
- **Date parsing:** Order_Date and Ship_Date were stored as DD-MM-YYYY text strings and safely validated/converted via regex + TO_DATE (0 invalid dates, 0 shipments before order date, avg. lead time: **2.05 days**).
- **N:M Fan-out prevention:** orders_dimen (5,506 rows) and shipping_dimen (7,701 rows) share 5,496 Order_ID values. Chaining direct LEFT JOINs inflated the fact table from **8,399** to **142,783 rows**. Financial aggregations were protected by joining strictly on "Prod_id" / "Ship_id" and deduplicating orders_dimen via DISTINCT ON ("Ord_id").

## Key Findings
1. **Furniture & Concentrated Subcategory Losses**
   - TECHNOLOGY leads profitability (**14.81%** net margin; **886.3k** profit), while FURNITURE lags severely (**2.27%** net margin; **53.2k** shipping cost).
   - Only **4 of 17 subcategories** are net unprofitable, led by `TABLES` (**-99,062.50**) and `BOOKCASES` (**-33,582.13**).
2. **Delivery Truck Freight Compression**
   - DELIVERY TRUCK carries an average shipping cost of **45.35** (~6x higher than REGULAR AIR at **7.66**), resulting in a **59% unprofitable rate** and just **4.33%** net margin.
   - REGULAR AIR drives the bulk of profit (**1.10M**; **14.72%** net margin).
3. **Discounts & Priority Erosion**
   - Unprofitable line rates rise steadily with discounts: **46%** (no discount) → **48%** (≤5%) → **54%** (5–10%) → **80%** (>10%).
   - CRITICAL priority orders deliver the weakest margin (**6.71%**; **53%** unprofitable), vs. **12.46%** on `HIGH` priority.
4. **Customer Concentration (Pareto) & Yearly Trend**
   - The **top 20% of customers** generate **60.14%** of total revenue.
   - Net margin peaked in **2011 (11.10%)** and declined to **9.19%** in **2012** despite revenue recovery.

## Business Recommendations
- **Reprice or cap freight subsidies on DELIVERY TRUCK:** Review freight pass-through rules specifically for TABLES and BOOKCASES.
- **Implement discount guardrails:** Cap discounts above 5% on low-margin SKUs and require approval above 10%.
- **Audit `CRITICAL` order SLAs:** Introduce an urgency surcharge or minimum order value to prevent margin erosion.
- **Standardize data ingestion:** Cast `Order_Date` / `Ship_Date` to native `DATE` types and enforce lowercase snake_case column naming.

## Repository Structure
- `01_audit_and_dates.sql` — Baseline counts, dimension cardinality, fan-out check, and date validation.
- `02_profitability_analysis.sql` — Category/subcategory profitability, discount tiers, and customer Pareto.
- `03_logistics_and_trends.sql` — Shipping mode economics, order priority margins, and yearly performance.
