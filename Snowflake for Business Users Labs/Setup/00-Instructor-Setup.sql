/*----------------Snowflake for Business Users · 1-day class · Instructor setup--------------
Copyright © 2026 Innovation In Software Corporation. All rights reserved.

Builds the Summit Outfitters class environment in ONE Snowflake account:
  roles, warehouses + resource monitor, database SUMMIT (SALES, MARKETING, SUPPORT,
  FINANCE, SANDBOX), synthetic data, masking policy, semantic view SALES_SV,
  a simulated weather share, and one user per student.

Cortex AI is NOT used in this class. The Cortex Search service, Cortex agent, CoWork
setup and AI schema (Steps 9 and 10 and related lines) are kept below as comments.

Run as ACCOUNTADMIN, top to bottom, the day before class (about 5 minutes on X-Small).
Account: Enterprise Edition or higher (Setup/Account-Checklist.md).
Synthetic data only: every name, email and number is generated.
----------------------------------------------------------------------------------*/

USE ROLE accountadmin;

-- ──────────────────────────────────────────────────────────────────────────────
-- STEP 1 │ Roles, warehouses and a resource monitor
-- ──────────────────────────────────────────────────────────────────────────────
CREATE ROLE IF NOT EXISTS summit_analyst COMMENT = 'Students: read Summit data, build in SANDBOX';
CREATE ROLE IF NOT EXISTS summit_manager COMMENT = 'Sees unmasked customer email (demo only)';
GRANT ROLE summit_analyst TO ROLE summit_manager;
GRANT ROLE summit_manager TO ROLE sysadmin;

-- GENERATION = '1' pins the Gen1 credit rates taught on slide 26 (X-Small = 1 credit/hour).
-- New standard warehouses otherwise default to Gen2 where available. SQL only, not in Snowsight.
CREATE WAREHOUSE IF NOT EXISTS summit_wh
    WAREHOUSE_SIZE = 'XSMALL' GENERATION = '1' AUTO_SUSPEND = 60 AUTO_RESUME = TRUE INITIALLY_SUSPENDED = TRUE
    COMMENT = 'Class warehouse (X-Small)';
CREATE WAREHOUSE IF NOT EXISTS summit_small_wh
    WAREHOUSE_SIZE = 'SMALL' GENERATION = '1' AUTO_SUSPEND = 60 AUTO_RESUME = TRUE INITIALLY_SUSPENDED = TRUE
    COMMENT = 'Used in Hands-on #02 to compare sizes';

CREATE OR REPLACE RESOURCE MONITOR summit_class_monitor
    WITH CREDIT_QUOTA = 40 FREQUENCY = DAILY START_TIMESTAMP = IMMEDIATELY
    TRIGGERS ON 75 PERCENT DO NOTIFY
             ON 100 PERCENT DO SUSPEND;
ALTER WAREHOUSE summit_wh       SET RESOURCE_MONITOR = summit_class_monitor;
ALTER WAREHOUSE summit_small_wh SET RESOURCE_MONITOR = summit_class_monitor;

GRANT USAGE ON WAREHOUSE summit_wh       TO ROLE summit_analyst;
GRANT USAGE ON WAREHOUSE summit_small_wh TO ROLE summit_analyst;

-- ──────────────────────────────────────────────────────────────────────────────
-- STEP 2 │ Database and schemas
-- ──────────────────────────────────────────────────────────────────────────────
USE WAREHOUSE summit_wh;
CREATE OR REPLACE DATABASE summit COMMENT = 'Summit Outfitters (fictional outdoor-gear retailer) · class data';
CREATE SCHEMA summit.sales     COMMENT = 'Curated sales data · owner: Sales Analytics';
CREATE SCHEMA summit.marketing COMMENT = 'Campaigns and web traffic · owner: Marketing Ops';
CREATE SCHEMA summit.support   COMMENT = 'Support tickets and product guides · owner: Customer Care';
CREATE SCHEMA summit.finance   COMMENT = 'Restricted finance data (students request access in Hands-on #04)';
CREATE SCHEMA summit.sandbox   COMMENT = 'Students: your own tables, apps and uploads';
-- CREATE SCHEMA summit.ai        COMMENT = 'Cortex agent for CoWork';   -- not used in this class (no Cortex AI)
DROP SCHEMA IF EXISTS summit.public;
USE SCHEMA summit.sales;

-- ──────────────────────────────────────────────────────────────────────────────
-- STEP 3 │ Stores, products, customers
-- ──────────────────────────────────────────────────────────────────────────────
CREATE OR REPLACE TABLE stores (
    store_id    NUMBER(3)   PRIMARY KEY,
    store_name  VARCHAR(40),
    city        VARCHAR(30),
    state_code  VARCHAR(2),
    region      VARCHAR(10),
    store_type  VARCHAR(10),
    opened_date DATE
) COMMENT = 'One row per store; store 25 is the online shop';
INSERT INTO stores VALUES
 ( 1,'Summit Denver','Denver','CO','West','Store','2015-04-01'), ( 2,'Summit Boulder','Boulder','CO','West','Store','2017-06-15'),
 ( 3,'Summit Seattle','Seattle','WA','West','Store','2016-03-01'), ( 4,'Summit Portland','Portland','OR','West','Store','2018-05-20'),
 ( 5,'Summit Salt Lake','Salt Lake City','UT','West','Store','2019-09-10'), ( 6,'Summit Boise','Boise','ID','West','Store','2021-04-01'),
 ( 7,'Summit Reno','Reno','NV','West','Store','2022-08-15'), ( 8,'Summit Phoenix','Phoenix','AZ','West','Store','2020-02-01'),
 ( 9,'Summit Chicago','Chicago','IL','Central','Store','2016-10-01'), (10,'Summit Minneapolis','Minneapolis','MN','Central','Store','2017-03-15'),
 (11,'Summit Madison','Madison','WI','Central','Store','2019-05-01'), (12,'Summit Kansas City','Kansas City','MO','Central','Store','2020-06-01'),
 (13,'Summit Austin','Austin','TX','Central','Store','2018-11-01'), (14,'Summit Dallas','Dallas','TX','Central','Store','2021-09-01'),
 (15,'Summit Columbus','Columbus','OH','Central','Store','2022-03-01'), (16,'Summit Detroit','Detroit','MI','Central','Store','2023-04-15'),
 (17,'Summit Boston','Boston','MA','East','Store','2016-05-01'), (18,'Summit Burlington','Burlington','VT','East','Store','2018-04-01'),
 (19,'Summit Portland ME','Portland','ME','East','Store','2019-06-01'), (20,'Summit Albany','Albany','NY','East','Store','2020-09-15'),
 (21,'Summit Asheville','Asheville','NC','East','Store','2017-08-01'), (22,'Summit Atlanta','Atlanta','GA','East','Store','2019-02-01'),
 (23,'Summit Charlotte','Charlotte','NC','East','Store','2021-05-01'), (24,'Summit Richmond','Richmond','VA','East','Store','2023-03-01'),
 (25,'Summit Online','Online',NULL,'Online','Online','2015-01-01');

CREATE OR REPLACE TABLE products (
    product_id   NUMBER(4)    PRIMARY KEY,
    product_name VARCHAR(60),
    category     VARCHAR(20),
    list_price   NUMBER(8,2),
    launch_date  DATE,
    is_active    BOOLEAN
) COMMENT = 'Product catalog. Note: discontinued versions 59 and 60 reuse the names of products 1 and 2 (join on PRODUCT_ID, not on PRODUCT_NAME)';
INSERT INTO products
WITH g AS (SELECT ROW_NUMBER() OVER (ORDER BY SEQ4()) AS n FROM TABLE(GENERATOR(ROWCOUNT => 58))),
     c AS (SELECT ARRAY_CONSTRUCT('Camping','Footwear','Apparel','Climbing','Water Sports','Accessories') AS cats,
                  ARRAY_CONSTRUCT('Ridge','Alpine','Trail','Canyon','Summit','Glacier','Pine','Basecamp','Granite','Cascade') AS adj,
                  ARRAY_CONSTRUCT(ARRAY_CONSTRUCT('Tent 2P','Tent 4P','Sleeping Bag','Camp Stove','Headlamp','Camp Chair','Cooler 45L','Pack 40L','Pack 65L','Water Filter'),
                                  ARRAY_CONSTRUCT('Hiking Boot','Trail Runner','Approach Shoe','Camp Sandal','Winter Boot','Wool Sock 3-Pack','Gaiter','Insole','Rain Boot','Hiking Shoe'),
                                  ARRAY_CONSTRUCT('Rain Jacket','Fleece','Down Jacket','Base Layer','Hiking Pant','Sun Hoodie','Softshell','Beanie','Gloves','Shorts'),
                                  ARRAY_CONSTRUCT('Harness','Rope 60m','Belay Device','Quickdraw Set','Chalk Bag','Helmet','Crash Pad','Carabiner 6-Pack','Climbing Shoe','Sling Set'),
                                  ARRAY_CONSTRUCT('Kayak Paddle','PFD','Dry Bag 20L','Paddle Board','Spray Skirt','Wetsuit','Water Shoe','Dry Bag 10L','Kayak Seat','Bilge Pump'),
                                  ARRAY_CONSTRUCT('Trekking Poles','Water Bottle','Map Case','First Aid Kit','Multi-Tool','Sunglasses','Bear Canister','Compass','Duffel 60L','Hammock')) AS items,
                  ARRAY_CONSTRUCT(ARRAY_CONSTRUCT(329,489,199,89,39,59,249,179,239,49),
                                  ARRAY_CONSTRUCT(189,149,159,69,219,29,45,39,79,129),
                                  ARRAY_CONSTRUCT(179,89,259,59,85,55,149,29,39,49),
                                  ARRAY_CONSTRUCT(69,249,35,129,22,69,199,59,159,45),
                                  ARRAY_CONSTRUCT(119,99,29,799,89,229,59,24,49,35),
                                  ARRAY_CONSTRUCT(119,25,19,39,79,129,89,29,99,69)) AS prices)
SELECT g.n,
       GET(c.adj, MOD(g.n * 7, 10))::STRING || ' ' || GET(GET(c.items, MOD(g.n - 1, 6)), FLOOR((g.n - 1) / 6))::STRING,
       GET(c.cats, MOD(g.n - 1, 6))::STRING,
       GET(GET(c.prices, MOD(g.n - 1, 6)), FLOOR((g.n - 1) / 6))::NUMBER(8,2),
       DATEADD(month, -MOD(g.n * 5, 60), '2026-06-01'::DATE),
       TRUE
FROM g, c;
-- Two discontinued versions that share names with products 1 and 2 (the "duplicate join" trap in Hands-on #05)
INSERT INTO products
SELECT 58 + product_id, product_name, category, ROUND(list_price * 0.8, 2), '2014-03-01', FALSE
FROM products WHERE product_id IN (1, 2);

CREATE OR REPLACE TABLE customers (
    customer_id  NUMBER(6)   PRIMARY KEY,
    first_name   VARCHAR(30),
    last_name    VARCHAR(30),
    email        VARCHAR(80),
    loyalty_tier VARCHAR(10),
    home_region  VARCHAR(10),
    signup_date  DATE
) COMMENT = 'Loyalty members (synthetic). EMAIL is masked for SUMMIT_ANALYST';
INSERT INTO customers
WITH g AS (SELECT ROW_NUMBER() OVER (ORDER BY SEQ4()) AS n FROM TABLE(GENERATOR(ROWCOUNT => 5000))),
     a AS (SELECT ARRAY_CONSTRUCT('Avery','Jordan','Taylor','Morgan','Riley','Casey','Jamie','Quinn','Drew','Skyler',
                                  'Maya','Noah','Liam','Emma','Olivia','Ethan','Ava','Lucas','Mia','Elena') AS fn,
                  ARRAY_CONSTRUCT('Rivera','Chen','Okafor','Patel','Nguyen','Johnson','Garcia','Kim','Brooks','Silva',
                                  'Murphy','Haddad','Larsen','Tanaka','Cohen','Ward','Ortiz','Singh','Novak','Reyes') AS ln)
SELECT g.n,
       GET(a.fn, UNIFORM(0, 19, RANDOM(11)))::STRING,
       GET(a.ln, UNIFORM(0, 19, RANDOM(12)))::STRING,
       NULL,
       CASE WHEN UNIFORM(1, 100, RANDOM(13)) <= 60 THEN 'Base' WHEN UNIFORM(1, 100, RANDOM(14)) <= 70 THEN 'Silver' ELSE 'Gold' END,
       GET(ARRAY_CONSTRUCT('West','West','Central','East','East'), UNIFORM(0, 4, RANDOM(15)))::STRING,
       DATEADD(day, -UNIFORM(0, 2500, RANDOM(16)), '2026-10-31'::DATE)
FROM g, a;
UPDATE customers SET email = LOWER(first_name || '.' || last_name || customer_id || '@example.com');

-- ──────────────────────────────────────────────────────────────────────────────
-- STEP 4 │ Orders and order lines (Jan 2025 – Oct 2026)
-- ──────────────────────────────────────────────────────────────────────────────
CREATE OR REPLACE TABLE orders (
    order_id    NUMBER(8)  PRIMARY KEY,
    order_date  DATE,
    customer_id NUMBER(6),
    store_id    NUMBER(3),
    channel     VARCHAR(10)
) COMMENT = 'One row per order placed in a store or online';
INSERT INTO orders
WITH g AS (SELECT ROW_NUMBER() OVER (ORDER BY SEQ4()) AS n FROM TABLE(GENERATOR(ROWCOUNT => 40000))),
     o AS (SELECT n, DATEADD(day, UNIFORM(0, 668, RANDOM(21)), '2025-01-01'::DATE) AS d,
                  UNIFORM(1, 5000, RANDOM(22)) AS cust, UNIFORM(1, 32, RANDOM(23)) AS s FROM g)
SELECT 100000 + n, d, cust, IFF(s > 24, 25, s), IFF(s > 24, 'Online', 'Store')
FROM o;

CREATE OR REPLACE TABLE order_lines (
    line_id       NUMBER(9)    PRIMARY KEY,
    order_id      NUMBER(8),
    order_date    DATE,
    customer_id   NUMBER(6),
    store_id      NUMBER(3),
    region        VARCHAR(10),
    channel       VARCHAR(10),
    product_id    NUMBER(4),
    product_name  VARCHAR(60),
    category      VARCHAR(20),
    quantity      NUMBER(3),
    unit_price    NUMBER(8,2),
    discount_pct  NUMBER(4,2),
    sales_amount  NUMBER(10,2),
    return_amount NUMBER(10,2)
) COMMENT = 'One row per item sold. SALES_AMOUNT is after discount; RETURN_AMOUNT is refunded value';
INSERT INTO order_lines
WITH g AS (SELECT ROW_NUMBER() OVER (ORDER BY SEQ4()) AS n FROM TABLE(GENERATOR(ROWCOUNT => 100000))),
     l AS (SELECT n, 100000 + UNIFORM(1, 40000, RANDOM(31)) AS oid, UNIFORM(1, 58, RANDOM(32)) AS pid,
                  UNIFORM(1, 3, RANDOM(33)) AS qty, UNIFORM(1, 10, RANDOM(34)) AS disc, UNIFORM(1, 100, RANDOM(35)) AS ret FROM g)
SELECT l.n, o.order_id, o.order_date, o.customer_id, o.store_id, s.region, o.channel,
       p.product_id, p.product_name, p.category, l.qty, p.list_price,
       IFF(l.disc = 1, 0.15, 0),
       ROUND(l.qty * p.list_price * IFF(l.disc = 1, 0.85, 1), 2),
       IFF(l.ret <= 4, ROUND(l.qty * p.list_price * IFF(l.disc = 1, 0.85, 1), 2), 0)
FROM l
JOIN orders o   ON o.order_id = l.oid
JOIN stores s   ON s.store_id = o.store_id
JOIN products p ON p.product_id = l.pid;

-- Story for Hands-on #05: Central sales dip in Q1 2026 (delayed spring campaign)
DELETE FROM order_lines
WHERE region = 'Central' AND order_date BETWEEN '2026-01-01' AND '2026-03-31' AND MOD(line_id, 4) = 0;
-- Seasonality: more camping and water sports in summer
INSERT INTO order_lines
SELECT 200000 + ROW_NUMBER() OVER (ORDER BY line_id), order_id, order_date, customer_id, store_id, region, channel,
       product_id, product_name, category, quantity, unit_price, discount_pct, sales_amount, 0
FROM order_lines
WHERE category IN ('Camping', 'Water Sports') AND MONTH(order_date) IN (6, 7, 8) AND MOD(line_id, 3) = 0;

CREATE OR REPLACE VIEW daily_store_sales
    COMMENT = 'Revenue per store city, state and day (used with WEATHER_SHARE in Hands-on #08). Two stores are in a city named Portland (OR and ME), so join on city AND state' AS
SELECT s.city AS store_city, s.state_code AS store_state, l.order_date AS sales_date, SUM(l.sales_amount) AS sales_amount
FROM order_lines l JOIN stores s ON s.store_id = l.store_id
WHERE s.store_type = 'Store'
GROUP BY s.city, s.state_code, l.order_date;

CREATE OR REPLACE TABLE region_targets (
    region         VARCHAR(10),
    fiscal_quarter VARCHAR(7),
    revenue_target NUMBER(12,2)
) COMMENT = 'Quarterly revenue targets by region (calendar quarters)';
INSERT INTO region_targets
SELECT region, YEAR(order_date) || '-Q' || QUARTER(order_date), ROUND(SUM(sales_amount) * 1.05, -3)
FROM order_lines
WHERE order_date < '2026-01-01'
GROUP BY 1, 2;
INSERT INTO region_targets
SELECT region, '2026-' || SPLIT_PART(fiscal_quarter, '-', 2), ROUND(revenue_target * 1.08, -3)
FROM region_targets WHERE fiscal_quarter LIKE '2025-%';

-- A table that looks useful but should NOT be trusted (Hands-on #04)
CREATE OR REPLACE TABLE orders_temp_old AS
SELECT order_id AS col1, order_date AS col2, store_id AS col3, channel AS col4
FROM orders WHERE order_date < '2025-06-01' AND MOD(order_id, 3) = 0;

-- ──────────────────────────────────────────────────────────────────────────────
-- STEP 5 │ Marketing, support, finance
-- ──────────────────────────────────────────────────────────────────────────────
CREATE OR REPLACE TABLE summit.marketing.campaigns (
    campaign_id   NUMBER(3) PRIMARY KEY,
    campaign_name VARCHAR(50),
    region        VARCHAR(10),
    channel       VARCHAR(15),
    start_date    DATE,
    end_date      DATE,
    budget_usd    NUMBER(10,2)
) COMMENT = 'Marketing campaigns. The Central spring campaign started late (April instead of February 2026)';
INSERT INTO summit.marketing.campaigns VALUES
 (1,'Spring Trails 2025','All','Email','2025-03-01','2025-04-15',40000), (2,'Summer Camp Out 2025','All','Social','2025-06-01','2025-07-31',65000),
 (3,'Paddle Season 2025','West','Social','2025-05-15','2025-07-15',30000), (4,'Back to School 2025','East','Search','2025-08-01','2025-09-05',25000),
 (5,'Fall Layers 2025','All','Email','2025-09-15','2025-10-31',35000), (6,'Holiday Gear Guide 2025','All','Social','2025-11-20','2025-12-24',90000),
 (7,'New Year Reset 2026','All','Email','2026-01-02','2026-01-31',20000), (8,'Spring Trails West 2026','West','Social','2026-02-01','2026-03-31',30000),
 (9,'Spring Trails East 2026','East','Social','2026-02-01','2026-03-31',30000), (10,'Spring Trails Central 2026','Central','Social','2026-04-01','2026-05-15',30000),
 (11,'Summer Camp Out 2026','All','Social','2026-06-01','2026-07-31',70000), (12,'Fall Layers 2026','All','Email','2026-09-15','2026-10-31',38000);

CREATE OR REPLACE TABLE summit.marketing.web_traffic (
    traffic_date DATE,
    region       VARCHAR(10),
    sessions     NUMBER(8),
    orders       NUMBER(6)
) COMMENT = 'Daily online sessions and orders by visitor region';
INSERT INTO summit.marketing.web_traffic
WITH d AS (SELECT DATEADD(day, ROW_NUMBER() OVER (ORDER BY SEQ4()) - 1, '2025-01-01'::DATE) AS dt FROM TABLE(GENERATOR(ROWCOUNT => 669))),
     r AS (SELECT column1 AS region FROM VALUES ('West'), ('Central'), ('East'))
SELECT d.dt, r.region, UNIFORM(1800, 3200, RANDOM(41)), UNIFORM(25, 70, RANDOM(42))
FROM d, r;

CREATE OR REPLACE TABLE summit.support.tickets (
    ticket_id    NUMBER(6) PRIMARY KEY,
    created_date DATE,
    product_id   NUMBER(4),
    product_name VARCHAR(60),
    category     VARCHAR(20),
    region       VARCHAR(10),
    issue_type   VARCHAR(20),
    status       VARCHAR(10),
    ticket_text  VARCHAR(600)
) COMMENT = 'Customer support tickets (synthetic text)';
INSERT INTO summit.support.tickets
WITH g AS (SELECT ROW_NUMBER() OVER (ORDER BY SEQ4()) AS n FROM TABLE(GENERATOR(ROWCOUNT => 1500))),
     t AS (SELECT n, UNIFORM(1, 58, RANDOM(51)) AS pid, UNIFORM(0, 5, RANDOM(52)) AS it, UNIFORM(0, 2, RANDOM(53)) AS rg,
                  DATEADD(day, UNIFORM(0, 668, RANDOM(54)), '2025-01-01'::DATE) AS d, UNIFORM(1, 10, RANDOM(55)) AS st FROM g)
SELECT 50000 + t.n, t.d, p.product_id, p.product_name, p.category,
       GET(ARRAY_CONSTRUCT('West','Central','East'), t.rg)::STRING,
       GET(ARRAY_CONSTRUCT('Sizing','Defect','Shipping delay','Return request','How-to','Warranty'), t.it)::STRING,
       IFF(t.st <= 8, 'Closed', 'Open'),
       CASE t.it
         WHEN 0 THEN 'Customer ordered the ' || p.product_name || ' and says it runs small. Asked for help choosing a size and an exchange.'
         WHEN 1 THEN 'The ' || p.product_name || ' arrived with a defect: a seam split after two uses. Customer wants a replacement.'
         WHEN 2 THEN 'Online order with the ' || p.product_name || ' is late. Tracking has not updated for five days.'
         WHEN 3 THEN 'Customer wants to return the ' || p.product_name || '. Unused, within 60 days, original receipt.'
         WHEN 4 THEN 'Customer asked how to set up and care for the ' || p.product_name || ' before a weekend trip.'
         ELSE 'Warranty claim for the ' || p.product_name || ' after normal use for about a year. Photos attached.'
       END
FROM t JOIN products p ON p.product_id = t.pid;

CREATE OR REPLACE TABLE summit.support.product_guides (
    product_id   NUMBER(4) PRIMARY KEY,
    product_name VARCHAR(60),
    category     VARCHAR(20),
    title        VARCHAR(80),
    guide_text   VARCHAR(800)
) COMMENT = 'Short product care and fit guides (synthetic)';
INSERT INTO summit.support.product_guides
SELECT product_id, product_name, category, product_name || ' · care and fit guide',
       'Category: ' || category || '. Before first use, check every part against the packing list. '
       || CASE category
            WHEN 'Footwear' THEN 'Sizing: most customers order their usual size; choose a half size up for thick socks. Break in over 3 to 5 short walks. Clean with a soft brush and air dry away from heat.'
            WHEN 'Apparel'  THEN 'Sizing follows the Summit size chart; layers are athletic fit. Wash cold on a gentle cycle and line dry. Re-apply water repellent every season.'
            WHEN 'Camping'  THEN 'Practice setup at home once. Dry completely before storage to prevent mildew. Store loosely, not compressed, between trips.'
            WHEN 'Climbing' THEN 'Inspect before every use and retire after a hard fall or visible damage. Keep away from chemicals. Follow the manufacturer retirement schedule.'
            WHEN 'Water Sports' THEN 'Rinse with fresh water after every use, especially after salt water. Dry in the shade; UV light shortens fabric life.'
            ELSE 'Clean after each trip and store in a cool, dry place. Contact Summit support for parts and repairs.'
          END
       || ' Returns: unused items within 60 days with receipt. Warranty: 2 years against defects.'
FROM summit.sales.products WHERE is_active;

-- NOT USED IN THIS CLASS (no Cortex AI). Kept for reference: remove the leading "-- " to restore.
-- CREATE OR REPLACE VIEW summit.support.knowledge
--     COMMENT = 'Tickets and guides combined for Cortex Search' AS
-- SELECT 'TICKET-' || ticket_id AS doc_id, 'Ticket' AS doc_type, 'Ticket ' || ticket_id || ' · ' || issue_type AS title,
--        product_name, category, ticket_text AS body
-- FROM summit.support.tickets
-- UNION ALL
-- SELECT 'GUIDE-' || product_id, 'Guide', title, product_name, category, guide_text
-- FROM summit.support.product_guides;

CREATE OR REPLACE TABLE summit.finance.product_margins
    COMMENT = 'Restricted: product cost and margin' AS
SELECT product_id, product_name, list_price, ROUND(list_price * 0.55, 2) AS unit_cost,
       ROUND(1 - 0.55, 2) AS margin_pct
FROM summit.sales.products;

-- Simulated share: in a real account this database would come from a partner or the Marketplace
CREATE OR REPLACE DATABASE weather_share COMMENT = 'Simulates a database received through secure data sharing (read-only for students)';
CREATE OR REPLACE TABLE weather_share.public.daily_weather (
    city       VARCHAR(30),
    state_code VARCHAR(2),
    date       DATE,
    avg_temp_f NUMBER(5,1),
    precip_in  NUMBER(4,2)
) COMMENT = 'Daily weather by city and state (synthetic)';
INSERT INTO weather_share.public.daily_weather
WITH d AS (SELECT DATEADD(day, ROW_NUMBER() OVER (ORDER BY SEQ4()) - 1, '2025-01-01'::DATE) AS dt FROM TABLE(GENERATOR(ROWCOUNT => 669)))
SELECT s.city, s.state_code, d.dt,
       ROUND(55 + 25 * SIN((DAYOFYEAR(d.dt) - 105) / 365 * 2 * PI()) + UNIFORM(-8, 8, RANDOM(61))
             + IFF(s.region = 'West' AND s.state_code IN ('AZ', 'NV'), 15, 0) - IFF(s.state_code IN ('MN', 'VT', 'ME'), 8, 0), 1),
       IFF(UNIFORM(1, 10, RANDOM(62)) <= 3, UNIFORM(1, 120, RANDOM(63)) / 100, 0)
FROM d, (SELECT DISTINCT city, region, state_code FROM summit.sales.stores WHERE store_type = 'Store') s;

-- ──────────────────────────────────────────────────────────────────────────────
-- STEP 6 │ Descriptions (what students read in Catalog » Explorer)
-- ──────────────────────────────────────────────────────────────────────────────
COMMENT ON COLUMN summit.sales.order_lines.sales_amount  IS 'Revenue for the line after discount, USD';
COMMENT ON COLUMN summit.sales.order_lines.return_amount IS 'Refunded amount for returned items, USD (0 if not returned)';
COMMENT ON COLUMN summit.sales.order_lines.region        IS 'Store region at time of sale: West, Central, East or Online';
COMMENT ON COLUMN summit.sales.order_lines.order_date    IS 'Date the order was placed';
COMMENT ON COLUMN summit.sales.products.category         IS 'Merchandise department';
COMMENT ON COLUMN summit.sales.customers.loyalty_tier    IS 'Base, Silver or Gold';
COMMENT ON COLUMN summit.sales.customers.email           IS 'PII: masked for analysts';

-- ──────────────────────────────────────────────────────────────────────────────
-- STEP 7 │ Governance: email masking
-- ──────────────────────────────────────────────────────────────────────────────
CREATE OR REPLACE MASKING POLICY summit.sales.email_mask AS (val STRING) RETURNS STRING ->
    CASE WHEN IS_ROLE_IN_SESSION('SUMMIT_MANAGER') OR IS_ROLE_IN_SESSION('ACCOUNTADMIN') THEN val
         ELSE '*****@' || SPLIT_PART(val, '@', 2) END;
ALTER TABLE summit.sales.customers MODIFY COLUMN email SET MASKING POLICY summit.sales.email_mask;

-- ──────────────────────────────────────────────────────────────────────────────
-- STEP 8 │ Semantic view: agreed business definitions (Hands-on #05 and #07)
-- ──────────────────────────────────────────────────────────────────────────────
CREATE OR REPLACE SEMANTIC VIEW summit.sales.sales_sv
  TABLES (
    lines AS summit.sales.order_lines PRIMARY KEY (line_id)
      WITH SYNONYMS ('sales', 'order lines', 'items sold') COMMENT = 'One row per item sold',
    products AS summit.sales.products PRIMARY KEY (product_id) COMMENT = 'Product catalog',
    stores AS summit.sales.stores PRIMARY KEY (store_id) COMMENT = 'Stores and the online shop',
    customers AS summit.sales.customers PRIMARY KEY (customer_id) COMMENT = 'Loyalty members'
  )
  RELATIONSHIPS (
    lines_to_products AS lines (product_id) REFERENCES products,
    lines_to_stores AS lines (store_id) REFERENCES stores,
    lines_to_customers AS lines (customer_id) REFERENCES customers
  )
  FACTS (
    lines.line_sales AS sales_amount COMMENT = 'Revenue for the line after discount',
    lines.line_returns AS return_amount COMMENT = 'Refunded amount',
    lines.line_quantity AS quantity
  )
  DIMENSIONS (
    lines.order_date AS order_date COMMENT = 'Date the order was placed',
    lines.order_month AS DATE_TRUNC('month', order_date) COMMENT = 'First day of the order month',
    lines.order_quarter AS YEAR(order_date) || '-Q' || QUARTER(order_date)
      WITH SYNONYMS ('quarter') COMMENT = 'Calendar quarter, for example 2026-Q1',
    lines.channel AS channel COMMENT = 'Store or Online',
    products.category AS category WITH SYNONYMS ('department', 'product category'),
    products.product_name AS product_name WITH SYNONYMS ('product', 'item'),
    stores.region AS region WITH SYNONYMS ('territory', 'sales region'),
    stores.store_name AS store_name,
    stores.city AS city,
    customers.loyalty_tier AS loyalty_tier WITH SYNONYMS ('tier', 'membership level')
  )
  METRICS (
    lines.gross_revenue AS SUM(lines.line_sales) COMMENT = 'Revenue after discount, before returns',
    lines.returns AS SUM(lines.line_returns) COMMENT = 'Refunded value of returns',
    lines.net_revenue AS SUM(lines.line_sales) - SUM(lines.line_returns)
      WITH SYNONYMS ('revenue', 'net sales') COMMENT = 'Official revenue: sales after discount minus returns (owner: Finance)',
    lines.units_sold AS SUM(lines.line_quantity),
    lines.order_count AS COUNT(DISTINCT order_id) WITH SYNONYMS ('orders', 'number of orders')
  )
  COMMENT = 'Summit Outfitters sales. Use NET_REVENUE for official revenue.';

-- Quick check (expect one row per region):
SELECT * FROM SEMANTIC_VIEW(summit.sales.sales_sv
    DIMENSIONS stores.region
    METRICS lines.net_revenue, lines.order_count
    WHERE lines.order_quarter = '2026-Q1')
ORDER BY region;

-- NOT USED IN THIS CLASS (no Cortex AI). Kept for reference: remove the leading "-- " to restore.
-- -- ──────────────────────────────────────────────────────────────────────────────
-- -- STEP 9 │ Cortex Search over tickets and guides
-- -- ──────────────────────────────────────────────────────────────────────────────
-- ALTER TABLE summit.support.tickets        SET CHANGE_TRACKING = TRUE;
-- ALTER TABLE summit.support.product_guides SET CHANGE_TRACKING = TRUE;
-- CREATE OR REPLACE CORTEX SEARCH SERVICE summit.support.knowledge_search
--     ON body
--     ATTRIBUTES doc_type, category, product_name
--     WAREHOUSE = summit_wh
--     TARGET_LAG = '1 hour'
--     COMMENT = 'Support tickets and product guides'
-- AS SELECT doc_id, doc_type, title, product_name, category, body FROM summit.support.knowledge;

-- -- ──────────────────────────────────────────────────────────────────────────────
-- -- STEP 10 │ Cortex agent for Snowflake CoWork
-- -- ──────────────────────────────────────────────────────────────────────────────
-- -- Per the CREATE AGENT reference, successful creation doesn't guarantee valid tool
-- -- specifications: ask the agent a sample question before class. If numeric answers
-- -- fail, open the agent in AI & ML » Agents and set warehouse SUMMIT_WH on the
-- -- SalesAnalyst tool (the CoWork getting-started flow sets one for Analyst tools). Agents can also be
-- -- created in Snowsight under AI & ML » Agents with the same two tools.
-- CREATE OR REPLACE AGENT summit.ai.summit_assistant
--   COMMENT = 'Summit Outfitters sales and support assistant (class)'
--   FROM SPECIFICATION
--   $$
--   models:
--     orchestration: auto
--   instructions:
--     response: "Answer for business users in plain language. Give numbers with units and say which metric you used. Use NET_REVENUE when asked about revenue."
--     sample_questions:
--       - question: "Which region had the highest net revenue in 2026-Q1?"
--       - question: "How did Central net revenue in 2026-Q1 compare with 2025-Q4?"
--       - question: "What do support tickets say about sizing for footwear?"
--   tools:
--     - tool_spec:
--         type: "cortex_analyst_text_to_sql"
--         name: "SalesAnalyst"
--         description: "Summit Outfitters sales: net revenue, returns, orders and units by date, quarter, region, store, city, category, product, channel and loyalty tier."
--     - tool_spec:
--         type: "cortex_search"
--         name: "SupportSearch"
--         description: "Summit Outfitters support tickets and product care and fit guides."
--   tool_resources:
--     SalesAnalyst:
--       semantic_view: "SUMMIT.SALES.SALES_SV"
--     SupportSearch:
--       search_service: "SUMMIT.SUPPORT.KNOWLEDGE_SEARCH"
--       id_column: "DOC_ID"
--       title_column: "TITLE"
--       max_results: "5"
--   $$;

-- -- Make the agent appear in CoWork. Only one CoWork object can exist per account, and
-- -- Snowsight creates it automatically the first time an admin changes CoWork settings.
-- -- Run SHOW first. ONLY IF it returns no rows, run the commented CREATE line by hand.
-- SHOW SNOWFLAKE INTELLIGENCES;
-- -- CREATE SNOWFLAKE INTELLIGENCE SNOWFLAKE_INTELLIGENCE_OBJECT_DEFAULT;
-- ALTER SNOWFLAKE INTELLIGENCE SNOWFLAKE_INTELLIGENCE_OBJECT_DEFAULT ADD AGENT summit.ai.summit_assistant;
-- GRANT USAGE ON SNOWFLAKE INTELLIGENCE SNOWFLAKE_INTELLIGENCE_OBJECT_DEFAULT TO ROLE summit_analyst;

-- ──────────────────────────────────────────────────────────────────────────────
-- STEP 11 │ Grants for the student role
-- ──────────────────────────────────────────────────────────────────────────────
GRANT USAGE ON DATABASE summit TO ROLE summit_analyst;
GRANT USAGE ON SCHEMA summit.sales     TO ROLE summit_analyst;
GRANT USAGE ON SCHEMA summit.marketing TO ROLE summit_analyst;
GRANT USAGE ON SCHEMA summit.support   TO ROLE summit_analyst;
GRANT USAGE ON SCHEMA summit.sandbox   TO ROLE summit_analyst;
-- GRANT USAGE ON SCHEMA summit.ai        TO ROLE summit_analyst;   -- not used in this class (no Cortex AI)
-- FINANCE is deliberately NOT granted (students request access in Hands-on #04)
GRANT SELECT ON ALL TABLES IN SCHEMA summit.sales     TO ROLE summit_analyst;
GRANT SELECT ON ALL VIEWS  IN SCHEMA summit.sales     TO ROLE summit_analyst;
GRANT SELECT ON ALL TABLES IN SCHEMA summit.marketing TO ROLE summit_analyst;
GRANT SELECT ON ALL TABLES IN SCHEMA summit.support   TO ROLE summit_analyst;
GRANT SELECT ON ALL VIEWS  IN SCHEMA summit.support   TO ROLE summit_analyst;
GRANT SELECT ON SEMANTIC VIEW summit.sales.sales_sv TO ROLE summit_analyst;
-- GRANT USAGE ON CORTEX SEARCH SERVICE summit.support.knowledge_search TO ROLE summit_analyst;   -- not used in this class (no Cortex AI)
-- GRANT USAGE ON AGENT summit.ai.summit_assistant TO ROLE summit_analyst;   -- not used in this class (no Cortex AI)

-- Sandbox: upload files, create tables and views, deploy Streamlit apps
GRANT CREATE TABLE, CREATE VIEW, CREATE STAGE, CREATE FILE FORMAT, CREATE STREAMLIT
    ON SCHEMA summit.sandbox TO ROLE summit_analyst;

-- Simulated share (read-only)
GRANT USAGE ON DATABASE weather_share TO ROLE summit_analyst;
GRANT USAGE ON SCHEMA weather_share.public TO ROLE summit_analyst;
GRANT SELECT ON ALL TABLES IN SCHEMA weather_share.public TO ROLE summit_analyst;

-- Optional (class accounts only): let students "Get" free Marketplace listings themselves
-- GRANT CREATE DATABASE ON ACCOUNT TO ROLE summit_analyst;
-- GRANT IMPORT SHARE ON ACCOUNT TO ROLE summit_analyst;

-- Optional: the Streamlit app in Hands-on #07 is an instructor demo. Streamlit apps in
-- Workspaces run on a compute pool, and the account needs a default compute pool
-- (SHOW COMPUTE POOLS;). Grant students USAGE only if they will build apps themselves:
-- GRANT USAGE ON COMPUTE POOL <default_compute_pool> TO ROLE summit_analyst;

-- Request Access in Workspaces (Hands-on #04). Approvers: ACCOUNTADMIN or SECURITYADMIN,
-- under Governance & security » Requests & Approvals. An approver grants access by
-- granting a ROLE, so create a narrow role for the finance table. Approve each student's
-- request by granting SUMMIT_FINANCE_READER (never ACCOUNTADMIN).
CREATE ROLE IF NOT EXISTS summit_finance_reader COMMENT = 'Read SUMMIT.FINANCE.PRODUCT_MARGINS (granted when approving Hands-on #04 requests)';
GRANT USAGE  ON DATABASE summit                          TO ROLE summit_finance_reader;
GRANT USAGE  ON SCHEMA   summit.finance                  TO ROLE summit_finance_reader;
GRANT SELECT ON TABLE    summit.finance.product_margins  TO ROLE summit_finance_reader;
GRANT ROLE summit_finance_reader TO ROLE sysadmin;
ALTER ACCOUNT SET FEATURE_ENABLE_REQUEST_ACCESS_FOR_WORKSPACES = 'ENABLED';

-- ──────────────────────────────────────────────────────────────────────────────
-- STEP 12 │ One user per student
-- ──────────────────────────────────────────────────────────────────────────────
-- Edit CLASS_SIZE and TEMP_PASSWORD below. Users must change the password and enroll in
-- MFA at first sign-in. Give each student their user name (STUDENT01, STUDENT02 ...).
-- Class users have no EMAIL. (CoWork automations would need one, but CoWork is not used
-- in this class.)
EXECUTE IMMEDIATE $$
DECLARE
  class_size    INTEGER DEFAULT 20;
  temp_password VARCHAR DEFAULT 'ChangeMe-Summit-2026!';
  u VARCHAR;
BEGIN
  FOR i IN 1 TO class_size DO
    u := 'STUDENT' || LPAD(i::VARCHAR, 2, '0');
    EXECUTE IMMEDIATE 'CREATE USER IF NOT EXISTS ' || u ||
      ' PASSWORD = ''' || temp_password || ''' MUST_CHANGE_PASSWORD = TRUE TYPE = PERSON' ||
      ' DEFAULT_ROLE = SUMMIT_ANALYST DEFAULT_WAREHOUSE = SUMMIT_WH' ||
      ' DEFAULT_NAMESPACE = SUMMIT.SALES COMMENT = ''Snowflake for Business Users class''';
    EXECUTE IMMEDIATE 'GRANT ROLE SUMMIT_ANALYST TO USER ' || u;
  END FOR;
  RETURN 'Created ' || class_size::VARCHAR || ' student users';
END;
$$;

-- Power BI (Hands-on #07) signs in with key-pair authentication, because Snowflake blocks
-- password-only sign-in. On your computer run Setup/make-student-keys.py with the same class
-- size, then run the generated 01-Student-Keys.sql here as ACCOUNTADMIN, and send each
-- student their own STUDENTnn_rsa_key.p8 file (step-by-step: Setup/Account-Checklist.md,
-- "Power BI keys").

-- Instructor: also grant yourself the class roles
SET me = CURRENT_USER();
GRANT ROLE summit_manager TO USER IDENTIFIER($me);

-- ──────────────────────────────────────────────────────────────────────────────
-- STEP 13 │ Checks
-- ──────────────────────────────────────────────────────────────────────────────
SELECT 'stores' AS t, COUNT(*) FROM summit.sales.stores UNION ALL
SELECT 'products', COUNT(*) FROM summit.sales.products UNION ALL
SELECT 'customers', COUNT(*) FROM summit.sales.customers UNION ALL
SELECT 'orders', COUNT(*) FROM summit.sales.orders UNION ALL
SELECT 'order_lines', COUNT(*) FROM summit.sales.order_lines UNION ALL
SELECT 'tickets', COUNT(*) FROM summit.support.tickets UNION ALL
SELECT 'weather days', COUNT(*) FROM weather_share.public.daily_weather;
-- SHOW CORTEX SEARCH SERVICES IN SCHEMA summit.support;   -- not used in this class (no Cortex AI)
-- SHOW AGENTS IN SCHEMA summit.ai;   -- not used in this class (no Cortex AI)
SHOW USERS LIKE 'STUDENT%';

/* CLEANUP after class:
   DROP DATABASE summit; DROP DATABASE weather_share;
   DROP WAREHOUSE summit_wh; DROP WAREHOUSE summit_small_wh; DROP RESOURCE MONITOR summit_class_monitor;
   -- drop STUDENTnn users, then: DROP ROLE summit_manager; DROP ROLE summit_analyst;
*/
