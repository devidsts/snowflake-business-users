/*-------- Hands-on #08 · Bring In New Data ---------------------------------------
Snowflake for Business Users · Copyright © 2026 Innovation In Software Corporation.
Before you start: load Data/store_targets.csv into SUMMIT.SANDBOX as a new table named
STORE_TARGETS_<your user>, for example STORE_TARGETS_STUDENT07 (Lab Guide, Exercise 8).
Replace STUDENT07 below with your own user name.
----------------------------------------------------------------------------------*/
USE ROLE summit_analyst;
USE WAREHOUSE summit_wh;

-- 1. Did the load work? Expect 100 rows (25 stores x 4 quarters).
SELECT COUNT(*) AS row_count, COUNT(DISTINCT store_id) AS stores
FROM summit.sandbox.store_targets_student07;

-- 2. Actual vs. target by store for 2026-Q1 to 2026-Q3
SELECT t.fiscal_quarter, s.store_name, s.region,
       t.sales_target,
       SUM(l.sales_amount) AS actual_sales,
       ROUND(SUM(l.sales_amount) / t.sales_target * 100, 1) AS pct_of_target
FROM summit.sandbox.store_targets_student07 t
JOIN summit.sales.stores s ON s.store_id = t.store_id
LEFT JOIN summit.sales.order_lines l
       ON l.store_id = t.store_id
      AND YEAR(l.order_date) || '-Q' || QUARTER(l.order_date) = t.fiscal_quarter
WHERE t.fiscal_quarter IN ('2026-Q1', '2026-Q2', '2026-Q3')
GROUP BY t.fiscal_quarter, s.store_name, s.region, t.sales_target
ORDER BY t.fiscal_quarter, pct_of_target;

-- 3. Shared data: does the weather line up with daily store sales?
--    WEATHER_SHARE simulates a database received through secure data sharing.
--    Join on city AND state: Summit has stores in Portland, OR and Portland, ME.
SELECT d.store_city, d.store_state,
       CASE WHEN w.avg_temp_f >= 70 THEN '70F and up'
            WHEN w.avg_temp_f >= 50 THEN '50-69F'
            ELSE 'Below 50F' END AS temperature_band,
       COUNT(*) AS store_days,
       ROUND(AVG(d.sales_amount), 0) AS avg_daily_sales
FROM summit.sales.daily_store_sales d
JOIN weather_share.public.daily_weather w
  ON w.city = d.store_city AND w.state_code = d.store_state AND w.date = d.sales_date
GROUP BY d.store_city, d.store_state, temperature_band
ORDER BY d.store_city, d.store_state, temperature_band;

-- 4. If you got a free Marketplace listing, find its database in the Catalog and
--    preview one table here:
-- SELECT * FROM <listing_database>.<schema>.<table> LIMIT 10;

-- 5. NOT USED IN THIS CLASS (no Cortex AI): skip this step. Kept for reference.
-- Ask CoCo: "Chart actual vs. target by region for 2026-Q2 from the query above."
