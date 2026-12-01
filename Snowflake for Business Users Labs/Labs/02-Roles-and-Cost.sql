/*-------- Hands-on #02 · Roles, Warehouses and Cost ------------------------------
Snowflake for Business Users · Copyright © 2026 Innovation In Software Corporation.
Upload this file in Workspaces (+ Add New » Upload Files) and run one statement
at a time: put the cursor in a statement and press Ctrl+Enter.
----------------------------------------------------------------------------------*/

-- 1. Who am I, and what am I using right now?
SELECT CURRENT_USER(), CURRENT_ROLE(), CURRENT_WAREHOUSE(), CURRENT_DATABASE(), CURRENT_SCHEMA();

-- 2. Which roles do I hold?
SELECT CURRENT_AVAILABLE_ROLES();

-- 3. Use the class role and the X-Small warehouse
USE ROLE summit_analyst;
USE WAREHOUSE summit_wh;
USE SCHEMA summit.sales;

-- 4. Which warehouses can I use, and what size are they?
SHOW WAREHOUSES LIKE 'SUMMIT%';
--    Look at the "size", "state" and "auto_suspend" columns.

-- 5. Masking in action: what do you see in the EMAIL column?
SELECT customer_id, first_name, last_name, email, loyalty_tier
FROM customers
LIMIT 10;

-- 6. Run a summary query. Note the duration shown under the results.
SELECT region, COUNT(*) AS lines, SUM(sales_amount) AS revenue
FROM order_lines
GROUP BY region
ORDER BY revenue DESC;

-- 7. Run step 6 again, unchanged. Is it faster? (Result cache: no warehouse time used.)

-- 8. Turn the result cache off for this session, then run step 6 on each warehouse
ALTER SESSION SET USE_CACHED_RESULT = FALSE;
USE WAREHOUSE summit_wh;        -- X-Small (Gen1): 1 credit per hour while running
--    ... run step 6 and note the time ...
USE WAREHOUSE summit_small_wh;  -- Small (Gen1): 2 credits per hour while running
--    ... run step 6 and note the time ...
ALTER SESSION SET USE_CACHED_RESULT = TRUE;
USE WAREHOUSE summit_wh;

-- 9. Find your recent queries (also: Monitoring » Query History in the left menu)
SELECT query_text, warehouse_name, warehouse_size, total_elapsed_time / 1000 AS seconds, start_time
FROM TABLE(INFORMATION_SCHEMA.QUERY_HISTORY_BY_USER(RESULT_LIMIT => 20))
ORDER BY start_time DESC;

-- Questions to answer in the Lab Guide:
--   Did the Small warehouse make a noticeable difference on this query?
--   Was the difference worth twice the credits per hour?
