/*
SQL Assessment 02
Database Analysis, Advanced Querying and Window Functions
*/

SET search_path TO mkt_assessment;


-- E1.1: Identify Primary Keys of Each Table

SELECT
    t.table_name,
    COALESCE(kcu.column_name, 'No Primary Key')
        AS primary_key

FROM information_schema.tables t

LEFT JOIN information_schema.table_constraints tc
    ON t.table_name = tc.table_name
    AND t.table_schema = tc.table_schema
    AND tc.constraint_type = 'PRIMARY KEY'

LEFT JOIN information_schema.key_column_usage kcu
    ON tc.constraint_name = kcu.constraint_name
    AND tc.table_schema = kcu.table_schema
    AND tc.table_name = kcu.table_name

WHERE t.table_schema = 'mkt_assessment'
AND t.table_name IN (
    'campaigns',
    'customers',
    'ad_spend',
    'events',
    'orders'
)

ORDER BY t.table_name;


-- E1.2: Identify Foreign Key Relationships

SELECT
    tc.table_name,
    kcu.column_name,
    ccu.table_name AS referenced_table,
    ccu.column_name AS referenced_column

FROM information_schema.table_constraints tc

JOIN information_schema.key_column_usage kcu
    ON tc.constraint_name = kcu.constraint_name
    AND tc.table_schema = kcu.table_schema
    AND tc.table_name = kcu.table_name

JOIN information_schema.constraint_column_usage ccu
    ON tc.constraint_name = ccu.constraint_name
    AND tc.constraint_schema = ccu.constraint_schema

WHERE tc.constraint_type = 'FOREIGN KEY'
AND tc.table_schema = 'mkt_assessment'
AND tc.table_name IN (
    'campaigns', 'customers', 'ad_spend',
    'events', 'orders'
)

ORDER BY tc.table_name;

-- E1.2: Identify Foreign Key Relationships

SELECT
    tc.table_name,
    kcu.column_name,
    ccu.table_name AS referenced_table,
    ccu.column_name AS referenced_column

FROM information_schema.table_constraints tc

JOIN information_schema.key_column_usage kcu
    ON tc.constraint_name = kcu.constraint_name
    AND tc.table_schema = kcu.table_schema
    AND tc.table_name = kcu.table_name

JOIN information_schema.constraint_column_usage ccu
    ON tc.constraint_name = ccu.constraint_name
    AND tc.constraint_schema = ccu.constraint_schema

WHERE tc.constraint_type = 'FOREIGN KEY'
AND tc.table_schema = 'mkt_assessment'
AND tc.table_name IN (
    'campaigns', 'customers', 'ad_spend',
    'events', 'orders'
)

ORDER BY tc.table_name;


-- E1.3: Relationship Between Campaigns and Customers

SELECT
    cp.campaign_id,
    cp.campaign_name,
    COUNT(c.customer_id) AS total_customers

FROM campaigns cp

LEFT JOIN customers c
    ON cp.campaign_id = c.acquired_campaign_id

GROUP BY cp.campaign_id, cp.campaign_name

ORDER BY total_customers DESC;


-- E1.4: Relationship Between Customers and Orders

SELECT
    c.customer_id,
    c.customer_code,
    COUNT(DISTINCT o.order_id) AS total_orders

FROM customers c

LEFT JOIN orders o
    ON c.customer_id = o.customer_id

GROUP BY c.customer_id, c.customer_code

ORDER BY total_orders DESC;


-- E1.5: Relationship Between Customers and Events

SELECT
    c.customer_id,
    c.customer_code,
    COUNT(e.event_id) AS total_events

FROM customers c

LEFT JOIN events e
    ON c.customer_id = e.customer_id

GROUP BY c.customer_id, c.customer_code

ORDER BY total_events DESC;


-- E1.6: Identify the Grain of Each Table

SELECT
    'campaigns' AS table_name,
    COUNT(*) AS total_rows,
    COUNT(DISTINCT campaign_id) AS unique_keys,
    'One row per campaign' AS grain
FROM campaigns

UNION ALL

SELECT
    'customers',
    COUNT(*),
    COUNT(DISTINCT customer_id),
    'One row per customer'
FROM customers

UNION ALL

SELECT
    'ad_spend',
    COUNT(*),
    COUNT(DISTINCT (campaign_id, spend_date)),
    'One row per campaign per date'
FROM ad_spend

UNION ALL

SELECT
    'events',
    COUNT(*),
    COUNT(DISTINCT event_id),
    'One row per event'
FROM events

UNION ALL

SELECT
    'orders',
    COUNT(*),
    COUNT(DISTINCT order_id),
    'One row per raw order record'
FROM orders;

-- E1.7: Entity Relationship Diagram (ERD)

-- The Entity Relationship Diagram representing
-- all five tables is attached separately as
-- Abhishek_Joshi_ERD.png.

SELECT *
FROM (
    VALUES
    ('campaigns', 'customers', 'One-to-Many'),
    ('campaigns', 'ad_spend', 'One-to-Many'),
    ('customers', 'events', 'One-to-Many'),
    ('customers', 'orders', 'One-to-Many (Logical)')
) AS relationships(
    parent_table,
    child_table,
    relationship_type
);


-- E1.8: Identify One-to-Many Relationships

SELECT
    'Campaigns to Customers' AS relationship,
    COUNT(*) AS parents_with_multiple_records
FROM (
    SELECT acquired_campaign_id
    FROM customers
    WHERE acquired_campaign_id IS NOT NULL
    GROUP BY acquired_campaign_id
    HAVING COUNT(*) > 1
) a

UNION ALL

SELECT
    'Campaigns to Ad Spend',
    COUNT(*)
FROM (
    SELECT campaign_id
    FROM ad_spend
    WHERE campaign_id IS NOT NULL
    GROUP BY campaign_id
    HAVING COUNT(*) > 1
) b

UNION ALL

SELECT
    'Customers to Events',
    COUNT(*)
FROM (
    SELECT customer_id
    FROM events
    WHERE customer_id IS NOT NULL
    GROUP BY customer_id
    HAVING COUNT(*) > 1
) c

UNION ALL

SELECT
    'Customers to Orders',
    COUNT(*)
FROM (
    SELECT customer_id
    FROM clean_orders
    GROUP BY customer_id
    HAVING COUNT(*) > 1
) d;


-- E1.9: Many-to-Many Relationship Example

WITH customer_campaigns AS (
    SELECT *
    FROM (
        VALUES
        (1, 101),
        (1, 102),
        (2, 101),
        (2, 103),
        (3, 102)
    ) AS sample_data(customer_id, campaign_id)
)

SELECT
    customer_id,
    campaign_id,

    COUNT(*) OVER (
        PARTITION BY customer_id
    ) AS campaigns_per_customer,

    COUNT(*) OVER (
        PARTITION BY campaign_id
    ) AS customers_per_campaign

FROM customer_campaigns

ORDER BY customer_id;


-- E2.1: Identify Column Data Types

SELECT
    table_name,
    column_name,
    data_type,
    character_maximum_length,
    numeric_precision,
    numeric_scale,
    is_nullable

FROM information_schema.columns

WHERE table_schema = 'mkt_assessment'
AND table_name IN (
    'campaigns',
    'customers',
    'ad_spend',
    'events',
    'orders'
)

ORDER BY table_name, ordinal_position;

-- E2.2: Analyse Customer ID Data Type

SELECT
    PG_TYPEOF(customer_id) AS data_type,
    COUNT(*) AS total_customers,
    COUNT(DISTINCT customer_id) AS unique_customers,
    MIN(customer_id) AS minimum_id,
    MAX(customer_id) AS maximum_id

FROM customers

GROUP BY PG_TYPEOF(customer_id);


SELECT
    CAST(0.1 AS NUMERIC)
    + CAST(0.2 AS NUMERIC)
    AS numeric_result,

    CAST(0.1 AS DOUBLE PRECISION)
    + CAST(0.2 AS DOUBLE PRECISION)
    AS float_result,

    (0.1::NUMERIC + 0.2::NUMERIC = 0.3::NUMERIC)
    AS numeric_accuracy,

    (0.1::FLOAT8 + 0.2::FLOAT8 = 0.3::FLOAT8)
    AS float_accuracy;

    
    -- E2.4: Recommended NOT NULL Constraints

SELECT
    table_name,
    column_name,
    is_nullable AS current_nullable_status,

    CASE
        WHEN table_name = 'campaigns'
        AND column_name IN (
            'campaign_id', 'campaign_name',
            'channel', 'start_date', 'budget_inr'
        ) THEN 'NOT NULL'

        WHEN table_name = 'customers'
        AND column_name IN (
            'customer_id', 'customer_code',
            'signup_date', 'acquired_campaign_id'
        ) THEN 'NOT NULL'

        WHEN table_name = 'ad_spend'
        THEN 'NOT NULL'

        WHEN table_name = 'events'
        THEN 'NOT NULL'

        WHEN table_name = 'orders'
        THEN 'NOT NULL'

        ELSE 'Optional'
    END AS recommended_constraint

FROM information_schema.columns

WHERE table_schema = 'mkt_assessment'
AND table_name IN (
    'campaigns', 'customers', 'ad_spend',
    'events', 'orders'
)

ORDER BY table_name, ordinal_position;

-- E2.5: Check Duplicate Order IDs

SELECT
    COUNT(*) AS total_orders,

    COUNT(DISTINCT order_id) AS unique_orders,

    COUNT(order_id) - COUNT(DISTINCT order_id)
        AS duplicate_rows,

    COUNT(*) - COUNT(order_id)
        AS missing_order_ids

FROM orders;

-- E2.6: Demonstrate Primary Key and Foreign Key


CREATE TEMP TABLE demo_customers (
    customer_id INT PRIMARY KEY,
    customer_name VARCHAR(50)
);


CREATE TEMP TABLE demo_orders (
    order_id INT,
    customer_id INT,
    revenue NUMERIC(12,2)
);

ALTER TABLE demo_orders
ADD CONSTRAINT pk_demo_orders
PRIMARY KEY (order_id);


ALTER TABLE demo_orders
ADD CONSTRAINT fk_demo_customer
FOREIGN KEY (customer_id)
REFERENCES demo_customers(customer_id);


INSERT INTO demo_customers
VALUES
(1, 'Amit'),
(2, 'Rahul');


INSERT INTO demo_orders
VALUES
(101, 1, 1500.00),
(102, 2, 2500.00);

SELECT * FROM demo_orders;

-- E2.7: Explain Database Constraints

SELECT *
FROM (
    VALUES
    (
        'PRIMARY KEY',
        'Uniquely identifies each record and prevents NULL values'
    ),
    (
        'FOREIGN KEY',
        'Maintains referential integrity between related tables'
    ),
    (
        'UNIQUE',
        'Prevents duplicate non-null values in a column'
    ),
    (
        'NOT NULL',
        'Prevents missing values in a column'
    )
) AS constraint_details(
    constraint_type,
    description
);


-- E3.1: Retrieve Customers Using IN

SELECT
    customer_id,
    customer_code,
    city,
    age

FROM customers

WHERE city IN (
    'Bengaluru',
    'Chennai',
    'Hyderabad'
)

ORDER BY city, customer_id;

-- E3.2: Retrieve Orders Using BETWEEN

SELECT *
FROM orders

WHERE order_date BETWEEN
    '2025-08-01' AND '2025-09-30'

ORDER BY order_date, order_id;

-- E3.3: Retrieve Customers Using LIKE

SELECT
    customer_id,
    customer_code,
    city

FROM customers

WHERE customer_code LIKE 'CUST00%'

ORDER BY customer_code;

-- E3.4: Filter Campaigns by Budget and Channel

SELECT
    campaign_id,
    campaign_name,
    channel,
    budget_inr

FROM campaigns

WHERE budget_inr > 500000

AND channel IN (
    'Google Ads',
    'Meta Ads'
)

ORDER BY budget_inr DESC; 

-- E3.5: Delivered Orders Above INR 2000

SELECT
    order_id,
    customer_id,
    order_date,
    product_category,
    net_revenue_inr,
    order_status

FROM clean_orders

WHERE order_status = 'Delivered'
AND net_revenue_inr > 2000

ORDER BY net_revenue_inr DESC;

-- E3.6: Top Five Highest Value Delivered Orders

SELECT
    order_id,
    customer_id,
    product_category,
    net_revenue_inr

FROM clean_orders

WHERE order_status = 'Delivered'

ORDER BY net_revenue_inr DESC NULLS LAST,
         order_id

LIMIT 5;

-- E3.7: Identify Distinct Product Categories

SELECT DISTINCT
    product_category

FROM clean_orders

ORDER BY product_category;

-- E3.8: Identify Missing Cities and Invalid Ages

SELECT
    customer_id,
    customer_code,
    city,
    age

FROM customers

WHERE city IS NULL
OR TRIM(city) = ''
OR age NOT BETWEEN 18 AND 100

ORDER BY customer_id;


-- E4.1: Category-wise Orders and Revenue

SELECT
    product_category,

    COUNT(*) AS total_orders,

    COUNT(*) FILTER (
        WHERE order_status = 'Delivered'
    ) AS delivered_orders,

    ROUND(
        SUM(
            CASE
                WHEN order_status = 'Delivered'
                THEN net_revenue_inr
                ELSE 0
            END
        ), 2
    ) AS total_revenue

FROM clean_orders

GROUP BY product_category

ORDER BY total_revenue DESC;

-- E4.2: Categories with More Than 100 Delivered Orders

SELECT
    product_category,
    COUNT(*) AS delivered_orders

FROM clean_orders

WHERE order_status = 'Delivered'

GROUP BY product_category

HAVING COUNT(*) > 100

ORDER BY delivered_orders DESC;


-- E4.3: Channels with Advertising Spend Above INR 500000

SELECT
    cp.channel,
    ROUND(SUM(a.spend_inr), 2) AS total_spend

FROM ad_spend a

INNER JOIN campaigns cp
    ON a.campaign_id = cp.campaign_id

GROUP BY cp.channel

HAVING SUM(a.spend_inr) > 500000

ORDER BY total_spend DESC;


-- E4.4: City-wise Average Order Value

SELECT
    c.city,

    ROUND(
        AVG(o.net_revenue_inr), 2
    ) AS average_order_value

FROM clean_orders o

INNER JOIN customers c
    ON o.customer_id = c.customer_id

WHERE o.order_status = 'Delivered'
AND c.city IS NOT NULL
AND TRIM(c.city) <> ''

GROUP BY c.city

HAVING AVG(o.net_revenue_inr) > 1000

ORDER BY average_order_value DESC;


-- E4.5: Difference Between WHERE and HAVING

SELECT
    customer_id,
    COUNT(*) AS total_orders

FROM clean_orders

WHERE order_status = 'Delivered'

GROUP BY customer_id

HAVING COUNT(*) >= 2

ORDER BY total_orders DESC;



-- E5.1: Logical Query Execution Order

SELECT
    product_category,
    SUM(net_revenue_inr) AS total_revenue

FROM clean_orders

WHERE order_status = 'Delivered'

GROUP BY product_category

HAVING COUNT(*) > 100

ORDER BY total_revenue DESC;


-- E5.2: Using Column Alias with a Subquery

SELECT
    order_id,
    revenue

FROM (
    SELECT
        order_id,
        net_revenue_inr AS revenue

    FROM clean_orders

    WHERE order_status = 'Delivered'
) AS order_summary

WHERE revenue > 2000

ORDER BY revenue DESC;


-- E5.3: Filter Aggregated Revenue Using HAVING

SELECT
    customer_id,

    ROUND(
        SUM(net_revenue_inr), 2
    ) AS total_revenue

FROM clean_orders

WHERE order_status = 'Delivered'

GROUP BY customer_id

HAVING SUM(net_revenue_inr) > 10000

ORDER BY total_revenue DESC;


-- E5.4: Difference Between DISTINCT and GROUP BY

-- DISTINCT

SELECT DISTINCT
    product_category

FROM clean_orders

ORDER BY product_category;

-- GROUP BY

SELECT
    product_category,
    COUNT(*) AS total_orders

FROM clean_orders

GROUP BY product_category

ORDER BY product_category;


-- F | Advanced querying and SQL functions

-- F1.1 | Above-average age
SELECT customer_id, customer_code, age
FROM mkt_assessment.customers
WHERE age > (SELECT AVG(age) FROM mkt_assessment.customers)
ORDER BY age DESC, customer_id;

-- F1.2 | Delivered orders above the overall Delivered average
SELECT order_id, customer_id, net_revenue_inr
FROM mkt_assessment.clean_orders
WHERE order_status = 'Delivered'
  AND net_revenue_inr > (
      SELECT AVG(net_revenue_inr) FROM mkt_assessment.clean_orders
      WHERE order_status = 'Delivered'
  )
ORDER BY net_revenue_inr DESC, order_id;

-- F1.3 | Compare campaign totals, including zero-spend campaigns
WITH totals AS (
    SELECT p.campaign_id, p.campaign_name, COALESCE(SUM(a.spend_inr),0) AS spend
    FROM mkt_assessment.campaigns p
    LEFT JOIN mkt_assessment.ad_spend a USING (campaign_id)
    GROUP BY p.campaign_id, p.campaign_name
)
SELECT * FROM totals
WHERE spend > (SELECT AVG(spend) FROM totals)
ORDER BY spend DESC;

-- F1.4 | Customers who never received a Delivered order
SELECT c.customer_id, c.customer_code
FROM mkt_assessment.customers c
WHERE NOT EXISTS (
    SELECT 1 FROM mkt_assessment.clean_orders o
    WHERE o.customer_id = c.customer_id AND o.order_status = 'Delivered'
)
ORDER BY c.customer_id;

-- F1.5 | Above-average category revenue
WITH categories AS (
    SELECT product_category, SUM(net_revenue_inr) AS revenue
    FROM mkt_assessment.clean_orders
    WHERE order_status = 'Delivered'
    GROUP BY product_category
)
SELECT * FROM categories
WHERE revenue > (SELECT AVG(revenue) FROM categories)
ORDER BY revenue DESC;

-- F2.1 | Compare customer totals with the mean for their city.

WITH totals AS (
    SELECT c.customer_id, TRIM(c.city) AS city, COALESCE(SUM(o.net_revenue_inr),0) AS revenue
    FROM mkt_assessment.customers c
    LEFT JOIN mkt_assessment.clean_orders o
      ON o.customer_id = c.customer_id AND o.order_status = 'Delivered'
    WHERE NULLIF(TRIM(c.city),'') IS NOT NULL
    GROUP BY c.customer_id, TRIM(c.city)
), cities AS MATERIALIZED (
    SELECT city, AVG(revenue) AS city_avg FROM totals GROUP BY city
)
SELECT t.* FROM totals t
WHERE t.revenue > (SELECT a.city_avg FROM cities a WHERE a.city = t.city)
ORDER BY city, revenue DESC;

-- F2.2 | At least one Delivered order above the customer's own average
WITH delivered AS (
    SELECT customer_id, net_revenue_inr FROM mkt_assessment.clean_orders
    WHERE order_status = 'Delivered'
)
SELECT DISTINCT d.customer_id
FROM delivered d
WHERE d.net_revenue_inr > (
    SELECT AVG(x.net_revenue_inr) FROM delivered x WHERE x.customer_id = d.customer_id
)
ORDER BY d.customer_id;

-- F2.3 | Highest Delivered order for each buyer, retaining ties
WITH delivered AS (
    SELECT customer_id, order_id, net_revenue_inr FROM mkt_assessment.clean_orders
    WHERE order_status = 'Delivered'
)
SELECT d.* FROM delivered d
WHERE d.net_revenue_inr = (
    SELECT MAX(x.net_revenue_inr) FROM delivered x WHERE x.customer_id = d.customer_id
)
ORDER BY customer_id, order_id;


-- F3.1 | Delivered revenue per customer, including nonbuyers
WITH customer_revenue AS (
    SELECT c.customer_id, COALESCE(SUM(o.net_revenue_inr),0) AS revenue
    FROM mkt_assessment.customers c
    LEFT JOIN mkt_assessment.clean_orders o
      ON o.customer_id = c.customer_id AND o.order_status = 'Delivered'
    GROUP BY c.customer_id
)
SELECT * FROM customer_revenue ORDER BY revenue DESC, customer_id;

-- F3.2 | Illustrative value bands. High >= 5000, Medium >= 2000, Low < 2000.
WITH totals AS (
    SELECT c.customer_id, COALESCE(SUM(o.net_revenue_inr),0) AS revenue
    FROM mkt_assessment.customers c
    LEFT JOIN mkt_assessment.clean_orders o
      ON o.customer_id = c.customer_id AND o.order_status = 'Delivered'
    GROUP BY c.customer_id
), segments AS (
    SELECT *, CASE WHEN revenue >= 5000 THEN 'High Value'
                   WHEN revenue >= 2000 THEN 'Medium Value'
                   ELSE 'Low Value' END AS segment
    FROM totals
)
SELECT * FROM segments ORDER BY revenue DESC, customer_id;

-- F3.3 | Customer counts, revenue and percentage contribution
WITH totals AS (
    SELECT c.customer_id, COALESCE(SUM(o.net_revenue_inr),0) AS revenue
    FROM mkt_assessment.customers c
    LEFT JOIN mkt_assessment.clean_orders o
      ON o.customer_id = c.customer_id AND o.order_status = 'Delivered'
    GROUP BY c.customer_id
), segments AS (
    SELECT *, CASE WHEN revenue >= 5000 THEN 'High Value'
                   WHEN revenue >= 2000 THEN 'Medium Value'
                   ELSE 'Low Value' END AS segment
    FROM totals
)
SELECT segment, COUNT(*) AS customers, SUM(revenue) AS revenue_inr,
       ROUND(100.0 * SUM(revenue) / NULLIF(SUM(SUM(revenue)) OVER (),0),2) AS share_pct
FROM segments GROUP BY segment ORDER BY revenue_inr DESC;


-- F3.4 | Aggregate spend and revenue separately to avoid multiplication
WITH acquisition AS (
    SELECT p.channel, COUNT(c.customer_id) AS acquired
    FROM mkt_assessment.campaigns p
    LEFT JOIN mkt_assessment.customers c ON c.acquired_campaign_id = p.campaign_id
    GROUP BY p.channel
), spend AS (
    SELECT p.channel, SUM(a.spend_inr) AS spend_inr
    FROM mkt_assessment.campaigns p JOIN mkt_assessment.ad_spend a USING (campaign_id)
    GROUP BY p.channel
), sales AS (
    SELECT p.channel, SUM(o.net_revenue_inr) AS revenue
    FROM mkt_assessment.clean_orders o
    JOIN mkt_assessment.customers c USING (customer_id)
    JOIN mkt_assessment.campaigns p ON p.campaign_id = c.acquired_campaign_id
    WHERE o.order_status = 'Delivered' GROUP BY p.channel
)
SELECT a.*, COALESCE(s.spend_inr,0) AS spend_inr, COALESCE(r.revenue,0) AS delivered_inr
FROM acquisition a LEFT JOIN spend s USING (channel) LEFT JOIN sales r USING (channel)
ORDER BY delivered_inr DESC;


-- F4.1 | UNION removes duplicate IDs across and within the two inputs.
SELECT customer_id FROM mkt_assessment.orders
UNION
SELECT customer_id FROM mkt_assessment.events
ORDER BY customer_id;

-- F4.2 | UNION ALL preserves every occurrence, including repeats.
SELECT customer_id FROM mkt_assessment.orders
UNION ALL
SELECT customer_id FROM mkt_assessment.events;

-- F4.3 | IDs in both sources
SELECT customer_id FROM mkt_assessment.orders
INTERSECT
SELECT customer_id FROM mkt_assessment.events
ORDER BY customer_id;

-- F4.4 | Registered customers absent from raw orders
SELECT customer_id FROM mkt_assessment.customers
EXCEPT
SELECT customer_id FROM mkt_assessment.orders
ORDER BY customer_id;

-- F5.1 | Compare purchasers with raw order holders. Deduplicate both lists first.
WITH buyers AS (
    SELECT DISTINCT customer_id FROM mkt_assessment.orders WHERE customer_id IS NOT NULL
), purchasers AS (
    SELECT DISTINCT customer_id FROM mkt_assessment.events
    WHERE event_type = 'purchase' AND customer_id IS NOT NULL
)
SELECT COALESCE(b.customer_id,p.customer_id) AS customer_id,
       CASE WHEN b.customer_id IS NULL THEN 'Purchase event only'
            WHEN p.customer_id IS NULL THEN 'Raw order only' ELSE 'Both' END AS source
FROM buyers b FULL OUTER JOIN purchasers p USING (customer_id)
ORDER BY source, customer_id;

-- F5.2 | Customers without raw orders
SELECT c.customer_id, c.customer_code
FROM mkt_assessment.customers c
LEFT JOIN mkt_assessment.orders o ON o.customer_id = c.customer_id
WHERE o.customer_id IS NULL ORDER BY c.customer_id;

-- F5.3 | Anti-join against campaigns recording positive spend.
-- Distinguish absent spend records from records with zero spend.
SELECT p.campaign_id, p.campaign_name,
       CASE WHEN EXISTS (SELECT 1 FROM mkt_assessment.ad_spend s
                         WHERE s.campaign_id = p.campaign_id)
            THEN 'No positive spend' ELSE 'No records' END AS reason
FROM mkt_assessment.campaigns p
WHERE NOT EXISTS (SELECT 1 FROM mkt_assessment.ad_spend a
                  WHERE a.campaign_id = p.campaign_id AND a.spend_inr > 0);

-- F5.4 | Joining each order to every event of its customer repeats its revenue.

WITH sales AS (
    SELECT customer_id, net_revenue_inr FROM mkt_assessment.clean_orders
    WHERE order_status = 'Delivered'
)
SELECT (SELECT SUM(net_revenue_inr) FROM sales) AS correct_revenue,
       SUM(s.net_revenue_inr) AS inflated_revenue
FROM sales s JOIN mkt_assessment.events e USING (customer_id);



-- F5.5 | INNER retains matches. LEFT also keeps unmatched left rows.

WITH a(id) AS (VALUES (1),(2)), b(id) AS (VALUES (2),(3))
SELECT 'INNER' AS join_type, a.id AS left_id, b.id AS right_id FROM a INNER JOIN b USING (id)
UNION ALL
SELECT 'LEFT', a.id, b.id FROM a LEFT JOIN b USING (id)
UNION ALL
SELECT 'FULL', a.id, b.id FROM a FULL OUTER JOIN b USING (id);

-- F6.1 | Illustrative age bands
SELECT customer_id, age,
       CASE WHEN age IS NULL THEN 'Unknown' WHEN age < 18 THEN 'Under 18'
            WHEN age < 25 THEN '18-24' WHEN age < 35 THEN '25-34'
            WHEN age < 45 THEN '35-44' ELSE '45+' END AS age_band
FROM mkt_assessment.customers ORDER BY customer_id;

-- F6.2 | Illustrative spending bands in INR
SELECT p.campaign_name, COALESCE(SUM(a.spend_inr),0) AS spend,
       CASE WHEN SUM(a.spend_inr) >= 1000000 THEN 'High'
            WHEN SUM(a.spend_inr) >= 500000 THEN 'Medium'
            WHEN SUM(a.spend_inr) > 0 THEN 'Low' ELSE 'No spend' END AS spend_band
FROM mkt_assessment.campaigns p LEFT JOIN mkt_assessment.ad_spend a USING (campaign_id)
GROUP BY p.campaign_id, p.campaign_name ORDER BY spend DESC;

-- F6.3 | Treat blank cities as missing
SELECT customer_id, COALESCE(NULLIF(TRIM(city),''),'Unknown') AS city_display
FROM mkt_assessment.customers ORDER BY customer_id;

-- F6.4 | Zero clicks produce a NULL cost per click
SELECT campaign_id, ROUND(SUM(spend_inr)/NULLIF(SUM(clicks),0),2) AS cpc
FROM mkt_assessment.ad_spend GROUP BY campaign_id ORDER BY campaign_id;

-- F6.5 | Show text before and after standardisation
SELECT DISTINCT product_category AS original, INITCAP(TRIM(product_category)) AS standardised
FROM mkt_assessment.orders ORDER BY original;

-- F6.6 | Combine customer details
SELECT CONCAT(customer_code,' | ',COALESCE(NULLIF(TRIM(city),''),'Unknown')) AS details
FROM mkt_assessment.customers ORDER BY customer_id;

-- F6.7 | Preserve the digits after the CUST prefix, including leading zeros
SELECT customer_code, SUBSTRING(customer_code FROM 5) AS code_suffix
FROM mkt_assessment.customers ORDER BY customer_id;

-- F6.8 | Cast the gross amount to a fixed two-place decimal
SELECT order_id, CAST(quantity * unit_price_inr AS DECIMAL(14,2)) AS gross_inr
FROM mkt_assessment.clean_orders ORDER BY order_id;

-- F6.9 | Monthly pivot for the nine observed months
WITH sales AS (
    SELECT product_category, TO_CHAR(order_date,'YYYY-MM') AS ym, net_revenue_inr AS amount
    FROM mkt_assessment.clean_orders WHERE order_status = 'Delivered'
)
SELECT product_category,
       SUM(CASE WHEN ym = '2025-07' THEN amount ELSE 0 END) AS "2025-07",
       SUM(CASE WHEN ym = '2025-08' THEN amount ELSE 0 END) AS "2025-08",
       SUM(CASE WHEN ym = '2025-09' THEN amount ELSE 0 END) AS "2025-09",
       SUM(CASE WHEN ym = '2025-10' THEN amount ELSE 0 END) AS "2025-10",
       SUM(CASE WHEN ym = '2025-11' THEN amount ELSE 0 END) AS "2025-11",
       SUM(CASE WHEN ym = '2025-12' THEN amount ELSE 0 END) AS "2025-12",
       SUM(CASE WHEN ym = '2026-01' THEN amount ELSE 0 END) AS "2026-01",
       SUM(CASE WHEN ym = '2026-02' THEN amount ELSE 0 END) AS "2026-02",
       SUM(CASE WHEN ym = '2026-03' THEN amount ELSE 0 END) AS "2026-03",
       SUM(amount) AS total_inr
FROM sales GROUP BY product_category ORDER BY product_category;



-- G | Advanced window functions and business analysis

-- G1.1 | Rank all campaigns by Delivered revenue

WITH totals AS (
    SELECT p.campaign_id, p.campaign_name, COALESCE(SUM(o.net_revenue_inr),0) AS revenue
    FROM mkt_assessment.campaigns p
    LEFT JOIN mkt_assessment.customers c ON c.acquired_campaign_id = p.campaign_id
    LEFT JOIN mkt_assessment.clean_orders o
      ON o.customer_id = c.customer_id AND o.order_status = 'Delivered'
    GROUP BY p.campaign_id, p.campaign_name
)
SELECT *, RANK() OVER (ORDER BY revenue DESC) AS revenue_rank
FROM totals ORDER BY revenue_rank, campaign_id;

-- G1.2 | Spending ranks without gaps

WITH totals AS (
    SELECT p.campaign_id, p.campaign_name, COALESCE(SUM(a.spend_inr),0) AS spend
    FROM mkt_assessment.campaigns p LEFT JOIN mkt_assessment.ad_spend a USING (campaign_id)
    GROUP BY p.campaign_id, p.campaign_name
)
SELECT *, DENSE_RANK() OVER (ORDER BY spend DESC) AS spend_rank
FROM totals ORDER BY spend_rank, campaign_id;

-- G1.3 | Customer positions within each acquisition channel

WITH totals AS (
    SELECT p.channel, c.customer_id, COALESCE(SUM(o.net_revenue_inr),0) AS revenue
    FROM mkt_assessment.customers c
    JOIN mkt_assessment.campaigns p ON p.campaign_id = c.acquired_campaign_id
    LEFT JOIN mkt_assessment.clean_orders o
      ON o.customer_id = c.customer_id AND o.order_status = 'Delivered'
    GROUP BY p.channel, c.customer_id
)
SELECT *, ROW_NUMBER() OVER (PARTITION BY channel ORDER BY revenue DESC, customer_id) AS position_no
FROM totals ORDER BY channel, position_no;

-- G1.4 | The first two scores tie. ROW_NUMBER gives 1,2,3, RANK gives

WITH scores(id, amount) AS (VALUES (1,900),(2,900),(3,700))
SELECT id, amount, ROW_NUMBER() OVER (ORDER BY amount DESC, id) AS row_no,
       RANK() OVER (ORDER BY amount DESC) AS rank_no,
       DENSE_RANK() OVER (ORDER BY amount DESC) AS dense_rank_no
FROM scores ORDER BY row_no;

-- G1.5 | Exactly three buyers per channel if available. Lower ID wins a tie.

WITH totals AS (
    SELECT p.channel, c.customer_id, SUM(o.net_revenue_inr) AS revenue
    FROM mkt_assessment.clean_orders o JOIN mkt_assessment.customers c USING (customer_id)
    JOIN mkt_assessment.campaigns p ON p.campaign_id = c.acquired_campaign_id
    WHERE o.order_status = 'Delivered' GROUP BY p.channel, c.customer_id
), ranked AS (
    SELECT *, ROW_NUMBER() OVER (PARTITION BY channel ORDER BY revenue DESC, customer_id) AS rn
    FROM totals
)
SELECT * FROM ranked WHERE rn <= 3 ORDER BY channel, rn;

-- G2.1 | Monthly amount and percentage changes. All observed months are consecutive.

WITH monthly AS (
    SELECT DATE_TRUNC('month',order_date)::date AS month_start, SUM(net_revenue_inr) AS revenue
    FROM mkt_assessment.clean_orders WHERE order_status = 'Delivered' GROUP BY 1
), previous AS (
    SELECT *, LAG(revenue) OVER (ORDER BY month_start) AS prior FROM monthly
)
SELECT *, revenue - prior AS change_inr,
       ROUND(100.0 * (revenue - prior)/NULLIF(prior,0),1) AS change_pct
FROM previous ORDER BY month_start;

-- G2.2 | LEAD returns NULL for the final month

WITH monthly AS (
    SELECT DATE_TRUNC('month',order_date)::date AS month_start, SUM(net_revenue_inr) AS revenue
    FROM mkt_assessment.clean_orders WHERE order_status = 'Delivered' GROUP BY 1
)
SELECT *, LEAD(revenue) OVER (ORDER BY month_start) AS next_month_revenue
FROM monthly ORDER BY month_start;

-- G2.3 | Buyers with an increase over the preceding Delivered order

WITH history AS (
    SELECT customer_id, order_id, order_date, net_revenue_inr,
           LAG(net_revenue_inr) OVER (PARTITION BY customer_id ORDER BY order_date, order_id) AS prior
    FROM mkt_assessment.clean_orders WHERE order_status = 'Delivered'
)
SELECT *, net_revenue_inr - prior AS increase_inr
FROM history WHERE net_revenue_inr > prior ORDER BY customer_id, order_date, order_id;

-- G2.4 | Gaps between all valid orders, including later returns and cancellations

SELECT customer_id, order_id, order_date,
       order_date - LAG(order_date) OVER (
           PARTITION BY customer_id ORDER BY order_date, order_id
       ) AS days_since_previous
FROM mkt_assessment.clean_orders ORDER BY customer_id, order_date, order_id;


-- G3.1 | Unbounded preceding through current row accumulates all months so far.

WITH monthly AS (
    SELECT DATE_TRUNC('month',order_date)::date AS month_start, SUM(net_revenue_inr) AS revenue
    FROM mkt_assessment.clean_orders WHERE order_status = 'Delivered' GROUP BY 1
)
SELECT *, SUM(revenue) OVER (ORDER BY month_start ROWS BETWEEN UNBOUNDED PRECEDING
                           AND CURRENT ROW) AS running_revenue
FROM monthly ORDER BY month_start;

-- G3.2 | Sum daily spend first so each channel has one row per date.

WITH daily AS (
    SELECT p.channel, a.spend_date, SUM(a.spend_inr) AS spend
    FROM mkt_assessment.ad_spend a JOIN mkt_assessment.campaigns p USING (campaign_id)
    GROUP BY p.channel, a.spend_date
)
SELECT *, SUM(spend) OVER (PARTITION BY channel ORDER BY spend_date
                           ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW) AS running_spend
FROM daily ORDER BY channel, spend_date;

-- G3.3 | Two preceding monthly rows plus this month. The first two averages
-- use the available one or two months. No calendar month is missing here.

WITH monthly AS (
    SELECT DATE_TRUNC('month',order_date)::date AS month_start, SUM(net_revenue_inr) AS revenue
    FROM mkt_assessment.clean_orders WHERE order_status = 'Delivered' GROUP BY 1
)
SELECT *, ROUND(AVG(revenue) OVER (ORDER BY month_start
                 ROWS BETWEEN 2 PRECEDING AND CURRENT ROW),2) AS moving_avg_3m
FROM monthly ORDER BY month_start;

-- G3.4 | Cumulative share from the largest category downwards

WITH categories AS (
    SELECT product_category, SUM(net_revenue_inr) AS revenue
    FROM mkt_assessment.clean_orders WHERE order_status = 'Delivered' GROUP BY product_category
), shares AS (
    SELECT *, SUM(revenue) OVER (ORDER BY revenue DESC, product_category
              ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW) AS cumulative_inr,
              SUM(revenue) OVER () AS total FROM categories
)
SELECT *, ROUND(100.0 * cumulative_inr / NULLIF(total,0),2) AS cumulative_pct
FROM shares ORDER BY revenue DESC, product_category;

-- G3.5 | GROUP BY reduces rows to a summary per group. A window keeps the
-- rows it receives. In G3.1 the grouping produces nine months and the window
-- keeps all nine, adding a cumulative value to each one.

-- G4.1 | Latest event. LEFT JOIN retains customers with no recorded event.

WITH ranked AS (
    SELECT e.*, ROW_NUMBER() OVER (PARTITION BY customer_id ORDER BY event_ts DESC NULLS LAST,
                                   event_id DESC) AS rn FROM mkt_assessment.events e
)
SELECT c.customer_id, r.event_id, r.event_type, r.event_ts
FROM mkt_assessment.customers c LEFT JOIN ranked r ON r.customer_id = c.customer_id AND r.rn = 1
ORDER BY c.customer_id;

-- G4.2 | First event

WITH ranked AS (
    SELECT e.*, ROW_NUMBER() OVER (PARTITION BY customer_id ORDER BY event_ts, event_id) AS rn
    FROM mkt_assessment.events e
)
SELECT c.customer_id, r.event_id, r.event_type, r.event_ts
FROM mkt_assessment.customers c LEFT JOIN ranked r ON r.customer_id = c.customer_id AND r.rn = 1
ORDER BY c.customer_id;

-- G4.3 | Latest Delivered order. Nonbuyers have NULL order details.

WITH ranked AS (
    SELECT o.*, ROW_NUMBER() OVER (PARTITION BY customer_id ORDER BY order_date DESC,
                                   order_id DESC) AS rn
    FROM mkt_assessment.clean_orders o WHERE order_status = 'Delivered'
)
SELECT c.customer_id, r.order_id, r.order_date, r.net_revenue_inr
FROM mkt_assessment.customers c LEFT JOIN ranked r ON r.customer_id = c.customer_id AND r.rn = 1
ORDER BY c.customer_id;

-- G4.4 | Filter eligible rows before ranking. Descending order puts the newest
-- record first. Selecting rn = 1 returns one complete row per customer even
-- if two timestamps match, using the higher ID to resolve a tie.


-- G5.1 | Sum Delivered revenue at campaign level

WITH totals AS (
    SELECT p.campaign_id, p.campaign_name, COALESCE(SUM(o.net_revenue_inr),0) AS revenue
    FROM mkt_assessment.campaigns p
    LEFT JOIN mkt_assessment.customers c ON c.acquired_campaign_id = p.campaign_id
    LEFT JOIN mkt_assessment.clean_orders o
      ON o.customer_id = c.customer_id AND o.order_status = 'Delivered'
    GROUP BY p.campaign_id, p.campaign_name
), ranked AS (
    SELECT *,
           -- G5.2 | Revenue rank
           RANK() OVER (ORDER BY revenue DESC) AS revenue_rank,
           -- G5.3 | Cumulative revenue and grand total
           SUM(revenue) OVER (ORDER BY revenue DESC, campaign_id
                ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW) AS running_inr,
           SUM(revenue) OVER () AS total FROM totals
)
SELECT campaign_id, campaign_name, revenue, revenue_rank, running_inr,
       
       ROUND(100.0 * running_inr / NULLIF(total,0),2) AS cumulative_pct,

       (running_inr - revenue < 0.8 * total) AS first_80_pct
FROM ranked ORDER BY revenue DESC, campaign_id;

-- G5.6 | The first 10 campaigns contribute 79.67%. Adding campaign 6 reaches
-- 85.47%. Review these 11 campaigns first. Check profitability and spend
-- efficiency before increasing budgets because revenue alone does not measure profit.

-- G6.1 | Compare category revenue within each month

SELECT DATE_TRUNC('month',order_date)::date AS month_start, product_category,
       SUM(net_revenue_inr) AS revenue
FROM mkt_assessment.clean_orders WHERE order_status = 'Delivered'
GROUP BY 1,2 ORDER BY month_start, revenue DESC;

-- G6.2 | Percentage contribution of each acquisition channel

SELECT p.channel, SUM(o.net_revenue_inr) AS revenue,
       ROUND(100.0 * SUM(o.net_revenue_inr)/NULLIF(SUM(SUM(o.net_revenue_inr)) OVER (),0),2) AS share_pct
FROM mkt_assessment.clean_orders o JOIN mkt_assessment.customers c USING (customer_id)
JOIN mkt_assessment.campaigns p ON p.campaign_id = c.acquired_campaign_id
WHERE o.order_status = 'Delivered' GROUP BY p.channel ORDER BY revenue DESC;

-- G6.3 | Unusually high frequency = more than two population standard deviations

WITH counts AS (
    SELECT p.channel, c.customer_id, COUNT(o.order_id) AS orders_placed
    FROM mkt_assessment.customers c
    JOIN mkt_assessment.campaigns p ON p.campaign_id = c.acquired_campaign_id
    LEFT JOIN mkt_assessment.clean_orders o ON o.customer_id = c.customer_id
    GROUP BY p.channel, c.customer_id
), benchmarks AS (
    SELECT *, AVG(orders_placed) OVER (PARTITION BY channel) AS mean_orders,
           STDDEV_POP(orders_placed) OVER (PARTITION BY channel) AS sd FROM counts
)
SELECT channel, customer_id, orders_placed, ROUND(mean_orders,2) AS channel_avg,
       ROUND(mean_orders + 2*sd,2) AS threshold
FROM benchmarks WHERE orders_placed > mean_orders + 2*sd
ORDER BY channel, orders_placed DESC, customer_id;

-- G6.4 | Screen CPC above 125% of the click-weighted channel CPC.

WITH costs AS (
    SELECT p.channel, p.campaign_name, p.campaign_id, SUM(a.spend_inr) AS spend, SUM(a.clicks) AS clicks
    FROM mkt_assessment.campaigns p JOIN mkt_assessment.ad_spend a USING (campaign_id)
    GROUP BY p.channel, p.campaign_name, p.campaign_id
), rates AS (
    SELECT *, spend/NULLIF(clicks,0) AS cpc,
           SUM(spend) OVER (PARTITION BY channel) /
           NULLIF(SUM(clicks) OVER (PARTITION BY channel),0) AS channel_cpc FROM costs
)
SELECT channel, campaign_name, ROUND(cpc,2) AS cpc, ROUND(channel_cpc,2) AS channel_cpc,
       cpc > 1.25*channel_cpc AS high_cpc
FROM rates ORDER BY high_cpc DESC NULLS LAST, channel, campaign_name;


-- G6.5 | High spend and low revenue use the portfolio mean for each measure.
WITH costs AS (
    SELECT campaign_id, SUM(spend_inr) AS spend FROM mkt_assessment.ad_spend GROUP BY campaign_id
), sales AS (
    SELECT c.acquired_campaign_id AS campaign_id, SUM(o.net_revenue_inr) AS revenue
    FROM mkt_assessment.clean_orders o JOIN mkt_assessment.customers c USING (customer_id)
    WHERE o.order_status = 'Delivered' GROUP BY c.acquired_campaign_id
), totals AS (
    SELECT p.campaign_name, COALESCE(a.spend,0) AS spend, COALESCE(s.revenue,0) AS revenue
    FROM mkt_assessment.campaigns p LEFT JOIN costs a USING (campaign_id)
    LEFT JOIN sales s USING (campaign_id)
)
SELECT *, (spend > AVG(spend) OVER () AND revenue < AVG(revenue) OVER ()) AS high_spend_low_revenue
FROM totals ORDER BY high_spend_low_revenue DESC, spend DESC;



-- H | Validation, debugging and performance

-- H1.1 | Expected duplicate order IDs: 0

SELECT COUNT(*) AS duplicate_id_groups FROM (
    SELECT order_id FROM mkt_assessment.clean_orders GROUP BY order_id HAVING COUNT(*) > 1
) d;

-- H1.2 | Missing customer IDs: 0

SELECT COUNT(*) AS null_customer_ids FROM mkt_assessment.clean_orders WHERE customer_id IS NULL;

-- H1.3 | Negative amounts: 0 rows

SELECT order_id, net_revenue_inr FROM mkt_assessment.clean_orders WHERE net_revenue_inr < 0;

-- H1.4 | Negative quantities: 0 rows

SELECT order_id, quantity FROM mkt_assessment.clean_orders WHERE quantity < 0;

-- H1.5 | Missing Delivered amounts: 0 rows

SELECT order_id FROM mkt_assessment.clean_orders
WHERE order_status = 'Delivered' AND net_revenue_inr IS NULL;

-- H1.6 | Unmatched customers: 0 rows

SELECT o.order_id, o.customer_id FROM mkt_assessment.clean_orders o
WHERE NOT EXISTS (SELECT 1 FROM mkt_assessment.customers c WHERE c.customer_id = o.customer_id);

-- H1.7 | Reconcile all clean amounts and Delivered revenue separately.

WITH per_customer AS (
    SELECT customer_id, SUM(net_revenue_inr) AS all_amounts,
           SUM(net_revenue_inr) FILTER (WHERE order_status = 'Delivered') AS delivered
    FROM mkt_assessment.clean_orders GROUP BY customer_id
), direct AS (
    SELECT SUM(net_revenue_inr) AS all_amounts,
           SUM(net_revenue_inr) FILTER (WHERE order_status = 'Delivered') AS delivered
    FROM mkt_assessment.clean_orders
)
SELECT d.all_amounts AS direct_all, t.by_customer_all, d.all_amounts-t.by_customer_all AS gap_all,
       d.delivered AS direct_delivered, t.by_customer_delivered,
       d.delivered-t.by_customer_delivered AS gap_delivered
FROM direct d CROSS JOIN (
    SELECT SUM(all_amounts) AS by_customer_all, SUM(delivered) AS by_customer_delivered
    FROM per_customer
) t;


-- H1.8 | Compare attributed revenue with an independent unjoined total.

WITH channels AS (
    SELECT p.channel, SUM(o.net_revenue_inr) AS revenue
    FROM mkt_assessment.clean_orders o JOIN mkt_assessment.customers c USING (customer_id)
    JOIN mkt_assessment.campaigns p ON p.campaign_id = c.acquired_campaign_id
    WHERE o.order_status = 'Delivered' GROUP BY p.channel
), overall AS (
    SELECT SUM(net_revenue_inr) AS revenue FROM mkt_assessment.clean_orders
    WHERE order_status = 'Delivered'
)
SELECT a.revenue AS overall_inr, b.channel_total, a.revenue - b.channel_total AS gap_inr
FROM overall a CROSS JOIN (SELECT SUM(revenue) AS channel_total FROM channels) b;
-- Both totals: 10,488,503.10. Difference: 0.00.

-- H2.1 | SUM cannot be evaluated in WHERE because groups do not yet exist.
-- Filter individual Delivered rows first, then use HAVING for group totals.
SELECT product_category, SUM(net_revenue_inr) AS revenue
FROM mkt_assessment.clean_orders
WHERE order_status = 'Delivered'
GROUP BY product_category HAVING SUM(net_revenue_inr) > 10000;

-- H2.2 | city = NULL evaluates to unknown. IS NULL tests missing values.

SELECT * FROM mkt_assessment.customers WHERE NULLIF(TRIM(city),'') IS NULL;

-- H2.3 | Integer division truncates the fraction before multiplication.

SELECT ROUND(100.0*SUM(clicks)/NULLIF(SUM(impressions),0),2) AS ctr_pct
FROM mkt_assessment.ad_spend;

-- H2.4 | PARTITION BY alone repeats each customer's total on every row.

SELECT customer_id, order_date, order_id, net_revenue_inr,
       SUM(net_revenue_inr) OVER (PARTITION BY customer_id ORDER BY order_date, order_id
           ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW) AS running_revenue
FROM mkt_assessment.clean_orders
WHERE order_status = 'Delivered' ORDER BY customer_id, order_date, order_id;

-- H3 | Execute in order on one connection. These are read-only SELECT plans.

-- H3.1 | EXPLAIN estimates the plan without executing the SELECT.

EXPLAIN
SELECT c.customer_code, o.order_id, o.net_revenue_inr
FROM mkt_assessment.customers c JOIN mkt_assessment.clean_orders o USING (customer_id)
WHERE c.customer_id = 32 AND o.order_status = 'Delivered';

-- H3.2 | EXPLAIN ANALYZE executes the same query and records actual rows.

EXPLAIN (ANALYZE, BUFFERS)
SELECT c.customer_code, o.order_id, o.net_revenue_inr
FROM mkt_assessment.customers c JOIN mkt_assessment.clean_orders o USING (customer_id)
WHERE c.customer_id = 32 AND o.order_status = 'Delivered';

-- H3.3 | Read the plan from the leaves up. The view ranks raw orders,
-- filters duplicates, checks customers and signup dates, and applies status
-- and customer filters. The final join provides the customer code.

-- H3.4 | A sequential scan reads each row. An index scan uses indexed values
-- to locate matching rows. A broad query may still favour a sequential scan.

-- H3.5: Create Temporary Test Table

CREATE TEMP TABLE h3_index_test AS
SELECT *
FROM mkt_assessment.clean_orders;

ANALYZE h3_index_test;

EXPLAIN ANALYZE
SELECT
    c.customer_code,
    o.order_id,
    o.net_revenue_inr
FROM mkt_assessment.customers c
JOIN h3_index_test o
    ON c.customer_id = o.customer_id
WHERE c.customer_id = 32
AND o.order_status = 'Delivered';

CREATE INDEX idx_h3_customer
ON h3_index_test(customer_id);

-- H3.6: Execution Plan After Index

EXPLAIN ANALYZE
SELECT
    c.customer_code,
    o.order_id,
    o.net_revenue_inr
FROM mkt_assessment.customers c
JOIN h3_index_test o
    ON c.customer_id = o.customer_id
WHERE c.customer_id = 32
AND o.order_status = 'Delivered';

-- H3.7 | Each extra index consumes space and increases write and maintenance
-- costs. Index selective filters and join keys after measuring real workloads.

-- H4 | Validation exercises. Original AI drafts are comments to avoid running
-- incorrect logic during submission. The expected values below are worked
-- examples. Recalculate them independently and compare with your own run.

-- H4.A | F3.1, customer revenue. Original AI draft
-- SELECT customer_id, SUM(net_revenue_inr) AS revenue
-- FROM mkt_assessment.clean_orders WHERE customer_id IN (9,31,32)
-- GROUP BY customer_id;
-- Review: no event join or window is needed. The draft includes returns
-- and cancellations and omits customers with no qualifying order.
-- Corrected sample: join from customers and restrict status in the ON clause.
-- Customer 9: 1497 + 999 = 2496.00
-- Customer 31: exclude returned 1698.30, retain 2598.00
-- Customer 32: exclude cancelled 1234.05, add 349 + 672.30 + 1438.20 = 2459.50
WITH expected(customer_id, expected_inr) AS (
    VALUES (9,2496.00),(31,2598.00),(32,2459.50)
), actual AS (
    SELECT c.customer_id, COALESCE(SUM(o.net_revenue_inr),0) AS actual_inr
    FROM mkt_assessment.customers c
    LEFT JOIN mkt_assessment.clean_orders o
      ON o.customer_id = c.customer_id AND o.order_status = 'Delivered'
    WHERE c.customer_id IN (9,31,32) GROUP BY c.customer_id
)
SELECT e.*, a.actual_inr, CASE WHEN e.expected_inr = a.actual_inr THEN 'PASS' ELSE 'FAIL' END AS result
FROM expected e LEFT JOIN actual a USING (customer_id) ORDER BY e.customer_id;

-- H4.B | G2.3, order increases. Original AI draft
-- SELECT customer_id, order_id, net_revenue_inr,
--        LAG(net_revenue_inr) OVER (ORDER BY order_date) AS prior
-- FROM mkt_assessment.clean_orders WHERE customer_id IN (9,26,32);
-- Review: no joins are needed. The draft mixes customers, includes cancelled
-- orders and leaves same-day ties unresolved. Filter before computing LAG,
-- partition by customer, then sort by date and ID. Keep all comparisons for
-- validation, including the decrease. G2.3 retains only the increases.
-- Order 3: 999 - 1497 = -498.00. Order 6: 3507.30 - 747 = 2760.30.
-- Order 11: 672.30 - 349 = 323.30. Order 12: 1438.20 - 672.30 = 765.90.
WITH expected(customer_id, order_id, expected_change) AS (
    VALUES (9,3,-498.00),(26,6,2760.30),(32,11,323.30),(32,12,765.90)
), history AS (
    SELECT customer_id, order_id, net_revenue_inr,
           LAG(net_revenue_inr) OVER (PARTITION BY customer_id ORDER BY order_date, order_id) AS prior
    FROM mkt_assessment.clean_orders
    WHERE order_status = 'Delivered' AND customer_id IN (9,26,32)
)
SELECT e.*, h.net_revenue_inr - h.prior AS actual_change,
       h.net_revenue_inr > h.prior AS increased,
       CASE WHEN e.expected_change = h.net_revenue_inr - h.prior THEN 'PASS' ELSE 'FAIL' END AS result
FROM expected e LEFT JOIN history h USING (customer_id, order_id) ORDER BY e.order_id;

-- H4 test results: F3.1 passed 3 of 3. G2.3 passed 4 of 4.



