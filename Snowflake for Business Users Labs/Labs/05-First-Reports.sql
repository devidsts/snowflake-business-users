/*-------- Hands-on #05 · Your First Reports ---------------------------------------
Snowflake for Business Users · Copyright © 2026 Innovation In Software Corporation.
Fill in the blanks marked ____ . Answers: Labs/05-First-Reports-ANSWERS.sql
Run one statement at a time (Ctrl+Enter).
----------------------------------------------------------------------------------*/
USE ROLE summit_analyst;
USE WAREHOUSE summit_wh;
USE SCHEMA summit.sales;

-- 1. Look first: 10 rows from ORDER_LINES
SELECT * FROM order_lines LIMIT 10;

-- 2. Filter and sort: the 20 largest West lines in October 2026
SELECT order_date, store_id, product_name, quantity, sales_amount
FROM order_lines
WHERE region = '____'
  AND order_date BETWEEN '2026-10-01' AND '2026-10-31'
ORDER BY sales_amount ____
LIMIT 20;

-- 3. Total: revenue and number of orders in 2026-Q1
SELECT SUM(____) AS revenue,
       COUNT(DISTINCT ____) AS orders
FROM order_lines
WHERE order_date BETWEEN '2026-01-01' AND '2026-03-31';

-- 4. Group: revenue by region for 2026-Q1, largest first
SELECT region, SUM(sales_amount) AS revenue
FROM order_lines
WHERE order_date BETWEEN '2026-01-01' AND '2026-03-31'
GROUP BY ____
ORDER BY revenue DESC;

-- 5. Compare: Central by quarter. Which quarter stands out?
--    Complete quarters only: the data ends on 2026-10-31, so 2026-Q4 would hold October only.
SELECT YEAR(order_date) || '-Q' || QUARTER(order_date) AS quarter, SUM(sales_amount) AS revenue
FROM order_lines
WHERE region = 'Central'
  AND order_date < '2026-10-01'
GROUP BY quarter
ORDER BY quarter;

-- 6. Join: revenue by product LAUNCH YEAR. Run this version first and note the total ...
SELECT YEAR(p.launch_date) AS launch_year, SUM(l.sales_amount) AS revenue
FROM order_lines l
JOIN products p ON p.product_name = l.product_name      -- joins on the NAME
GROUP BY launch_year
ORDER BY launch_year;

-- 7. Sanity check: does the joined total match the plain total?
SELECT SUM(sales_amount) AS plain_total FROM order_lines;

SELECT SUM(l.sales_amount) AS joined_total
FROM order_lines l
JOIN products p ON p.product_name = l.product_name;

-- 8. Fix the join from step 6 so the totals match (hint: which column is the real key?)
SELECT YEAR(p.launch_date) AS launch_year, SUM(l.sales_amount) AS revenue
FROM order_lines l
JOIN products p ON p.____ = l.____
GROUP BY launch_year
ORDER BY launch_year;

-- 9. Official revenue from the semantic view (net of returns)
SELECT * FROM SEMANTIC_VIEW(summit.sales.sales_sv
    DIMENSIONS stores.region
    METRICS lines.net_revenue, lines.order_count
    WHERE lines.order_quarter = '2026-Q1')
ORDER BY net_revenue DESC;
--    Why is NET_REVENUE lower than the revenue in step 4?

-- 10. NOT USED IN THIS CLASS (no Cortex AI): skip this step. Kept for reference.
-- CoCo: open Cortex Code in Workspaces and ask:
--     "Using SUMMIT.SALES.ORDER_LINES, show the top 5 categories by revenue in 2026."
--     Run what it writes, then ask CoCo to explain it. Paste the query below:


-- 11. Your own question: write a query that answers it. Paste it below:

