/*-------- Hands-on #05 · ANSWERS -------------------------------------------------*/
USE ROLE summit_analyst;
USE WAREHOUSE summit_wh;
USE SCHEMA summit.sales;

-- 2.
SELECT order_date, store_id, product_name, quantity, sales_amount
FROM order_lines
WHERE region = 'West'
  AND order_date BETWEEN '2026-10-01' AND '2026-10-31'
ORDER BY sales_amount DESC
LIMIT 20;

-- 3.
SELECT SUM(sales_amount) AS revenue,
       COUNT(DISTINCT order_id) AS orders
FROM order_lines
WHERE order_date BETWEEN '2026-01-01' AND '2026-03-31';

-- 4.
SELECT region, SUM(sales_amount) AS revenue
FROM order_lines
WHERE order_date BETWEEN '2026-01-01' AND '2026-03-31'
GROUP BY region
ORDER BY revenue DESC;

-- 5. Among complete quarters, 2026-Q1 is noticeably lower for Central (the spring campaign
--    started late: see MARKETING.CAMPAIGNS). The step leaves out 2026-Q4, which holds October only.

-- 6-7. Joining on PRODUCT_NAME matches products 1 and 2 twice (discontinued versions 59 and 60
--      reuse those names), so their lines are counted twice and the joined total is too high.

-- 8.
SELECT YEAR(p.launch_date) AS launch_year, SUM(l.sales_amount) AS revenue
FROM order_lines l
JOIN products p ON p.product_id = l.product_id
GROUP BY launch_year
ORDER BY launch_year;

-- 9. NET_REVENUE subtracts RETURN_AMOUNT. It is Finance's official definition of revenue.

-- 10. NOT USED IN THIS CLASS (no Cortex AI). Kept for reference.
-- One possible CoCo answer:
-- SELECT category, SUM(sales_amount) AS revenue
-- FROM summit.sales.order_lines
-- WHERE order_date >= '2026-01-01' AND order_date < '2027-01-01'
-- GROUP BY category
-- ORDER BY revenue DESC
-- LIMIT 5;
