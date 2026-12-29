
SET search_path TO mkt_assessment;

-- SECTION A: DATA PROFILING AND DATA QUALITY

-- A1: Row Count, Distinct Order IDs and Table Grain

SELECT 'campaigns' AS table_name,
       COUNT(*) AS total_rows,
       NULL::BIGINT AS distinct_order_ids
FROM campaigns

UNION ALL

SELECT 'customers', COUNT(*), NULL::BIGINT
FROM customers

UNION ALL

SELECT 'ad_spend', COUNT(*), NULL::BIGINT
FROM ad_spend

UNION ALL

SELECT 'events', COUNT(*), NULL::BIGINT
FROM events

UNION ALL

SELECT 'orders', COUNT(*), COUNT(DISTINCT order_id)
FROM orders;


-- A2: Identify Duplicate Order IDs

SELECT order_id,
       COUNT(*) AS number_of_copies
FROM orders
GROUP BY order_id
HAVING COUNT(*) > 1
ORDER BY order_id;


-- A3: Count Missing Revenue and Missing City

SELECT
    (SELECT COUNT(*)
     FROM orders
     WHERE net_revenue_inr IS NULL)
     AS missing_revenue,

    (SELECT COUNT(*)
     FROM customers
     WHERE city IS NULL OR TRIM(city) = '')
     AS missing_city;
    
    
-- A4: Identify Orders with Non-Existing Customers

SELECT
    o.order_id,
    o.customer_id
FROM orders o
LEFT JOIN customers c
    ON o.customer_id = c.customer_id
WHERE c.customer_id IS NULL
ORDER BY o.order_id;


-- A5: Compare Distinct Values Before and After Standardisation

SELECT
    COUNT(DISTINCT order_status) AS raw_status_count,

    COUNT(DISTINCT INITCAP(TRIM(order_status)))
        AS cleaned_status_count,

    COUNT(DISTINCT product_category) AS raw_category_count,

    COUNT(DISTINCT INITCAP(TRIM(product_category)))
        AS cleaned_category_count

FROM orders;


-- A6: Count Orders Placed Before Customer Signup

SELECT
    COUNT(*) AS orders_before_signup
FROM orders o
INNER JOIN customers c
    ON o.customer_id = c.customer_id
WHERE o.order_date < c.signup_date;


-- SECTION B: DATA CLEANING AND RECONCILIATION

-- B1: Create Clean Orders View

CREATE OR REPLACE VIEW clean_orders AS

WITH ranked_orders AS (
    SELECT *,
           ROW_NUMBER() OVER (
               PARTITION BY order_id
               ORDER BY order_date, customer_id
           ) AS rn
    FROM orders
)

SELECT
    o.order_id,
    o.customer_id,
    o.order_date,

    -- Standardise product category
    INITCAP(TRIM(o.product_category)) AS product_category,

    o.quantity,
    o.unit_price_inr,
    o.discount_pct,

    -- Recalculate missing revenue
    COALESCE(
        o.net_revenue_inr,
        ROUND(
            o.quantity * o.unit_price_inr *
            (1 - o.discount_pct / 100.0), 2
        )
    ) AS net_revenue_inr,

    -- Standardise order status
    INITCAP(TRIM(o.order_status)) AS order_status

FROM ranked_orders o

-- Remove orders with invalid customers
INNER JOIN customers c
    ON o.customer_id = c.customer_id

-- Remove duplicates and pre-signup orders
WHERE o.rn = 1
AND o.order_date >= c.signup_date;

-- B1: Clean Orders Summary

SELECT
    COUNT(*) AS total_clean_orders,

    ROUND(SUM(net_revenue_inr), 2)
        AS total_net_revenue,

    ROUND(SUM(
        CASE
            WHEN order_status = 'Delivered'
            THEN net_revenue_inr
            ELSE 0
        END
    ), 2) AS delivered_revenue

FROM clean_orders;


-- B2: Reconcile Raw Orders to Clean Orders

WITH ranked_orders AS (
    SELECT *,
           ROW_NUMBER() OVER (
               PARTITION BY order_id
               ORDER BY order_date, customer_id
           ) AS rn
    FROM orders
),

classified_orders AS (
    SELECT
        o.order_id,
        o.net_revenue_inr,

        -- Assign one disposition to each raw row
        -- Priority: Duplicate, Orphan, Before Signup,
        -- Revenue Rebuilt, Kept As Is

        CASE
            WHEN o.rn > 1
                THEN 'Removed as Duplicate'

            WHEN c.customer_id IS NULL
                THEN 'Removed as Orphan'

            WHEN o.order_date < c.signup_date
                THEN 'Removed as Before Signup'

            WHEN o.net_revenue_inr IS NULL
                THEN 'Kept with Revenue Rebuilt'

            ELSE 'Kept As Is'
        END AS disposition,

        -- Rebuild revenue only for retained valid orders
        CASE
            WHEN o.rn = 1
                 AND c.customer_id IS NOT NULL
                 AND o.order_date >= c.signup_date
                 AND o.net_revenue_inr IS NULL
            THEN ROUND(
                o.quantity * o.unit_price_inr *
                (1 - o.discount_pct / 100.0), 2
            )
            ELSE o.net_revenue_inr
        END AS reconciled_revenue

    FROM ranked_orders o

    LEFT JOIN customers c
        ON o.customer_id = c.customer_id
)

SELECT
    disposition,
    COUNT(*) AS row_count,

    ROUND(
        COALESCE(SUM(net_revenue_inr), 0), 2
    ) AS raw_revenue,

    ROUND(
        COALESCE(SUM(reconciled_revenue), 0), 2
    ) AS total_revenue

FROM classified_orders
GROUP BY disposition
ORDER BY row_count DESC;


-- SECTION C: MARKETING KPIs

-- C1: Channel-wise Delivered Orders, Revenue and AOV

SELECT
    cp.channel,
    COUNT(o.order_id) AS delivered_orders,
    ROUND(SUM(o.net_revenue_inr), 2) AS total_revenue,
    ROUND(AVG(o.net_revenue_inr), 2) AS average_order_value

FROM clean_orders o

INNER JOIN customers c
    ON o.customer_id = c.customer_id

INNER JOIN campaigns cp
    ON c.acquired_campaign_id = cp.campaign_id

WHERE o.order_status = 'Delivered'

GROUP BY cp.channel

ORDER BY total_revenue DESC;


-- C2: Channel-wise Advertising Performance

SELECT
    cp.channel,

    SUM(a.impressions) AS total_impressions,

    SUM(a.clicks) AS total_clicks,

    ROUND(SUM(a.spend_inr), 2) AS total_spend,

    ROUND(
        SUM(a.clicks) * 100.0 /
        NULLIF(SUM(a.impressions), 0), 2
    ) AS ctr_percentage,

    ROUND(
        SUM(a.spend_inr) /
        NULLIF(SUM(a.clicks), 0), 2
    ) AS cpc

FROM ad_spend a

INNER JOIN campaigns cp
    ON a.campaign_id = cp.campaign_id

GROUP BY cp.channel

ORDER BY total_spend DESC;


-- C3: Channel-wise Customer Acquisition, ROAS and CAC

WITH customer_summary AS (
    SELECT
        cp.channel,
        COUNT(c.customer_id) AS new_customers

    FROM campaigns cp

    LEFT JOIN customers c
        ON cp.campaign_id = c.acquired_campaign_id

    GROUP BY cp.channel
),

spend_summary AS (
    SELECT
        cp.channel,
        SUM(a.spend_inr) AS total_spend

    FROM campaigns cp

    LEFT JOIN ad_spend a
        ON cp.campaign_id = a.campaign_id

    GROUP BY cp.channel
),

revenue_summary AS (
    SELECT
        cp.channel,
        SUM(o.net_revenue_inr) AS total_revenue

    FROM campaigns cp

    INNER JOIN customers c
        ON cp.campaign_id = c.acquired_campaign_id

    INNER JOIN clean_orders o
        ON c.customer_id = o.customer_id

    WHERE o.order_status = 'Delivered'

    GROUP BY cp.channel
)

SELECT
    cs.channel,
    cs.new_customers,

    ROUND(COALESCE(ss.total_spend, 0), 2)
        AS total_spend,

    ROUND(COALESCE(rs.total_revenue, 0), 2)
        AS total_revenue,

    ROUND(
        COALESCE(rs.total_revenue, 0) /
        NULLIF(ss.total_spend, 0), 2
    ) AS roas,

    ROUND(
        COALESCE(ss.total_spend, 0) /
        NULLIF(cs.new_customers, 0), 2
    ) AS cac

FROM customer_summary cs

LEFT JOIN spend_summary ss
    ON cs.channel = ss.channel

LEFT JOIN revenue_summary rs
    ON cs.channel = rs.channel

ORDER BY roas DESC NULLS LAST;



-- C4: Highest Revenue Generating Campaign by Channel

WITH campaign_revenue AS (
    SELECT
        cp.channel,
        cp.campaign_id,
        cp.campaign_name,

        ROUND(SUM(o.net_revenue_inr), 2)
            AS total_revenue

    FROM clean_orders o

    INNER JOIN customers c
        ON o.customer_id = c.customer_id

    INNER JOIN campaigns cp
        ON c.acquired_campaign_id = cp.campaign_id

    WHERE o.order_status = 'Delivered'

    GROUP BY
        cp.channel,
        cp.campaign_id,
        cp.campaign_name
),

ranked_campaigns AS (
    SELECT
        channel,
        campaign_name,
        total_revenue,

        ROW_NUMBER() OVER (
            PARTITION BY channel
            ORDER BY total_revenue DESC, campaign_id
        ) AS campaign_rank

    FROM campaign_revenue
)

SELECT
    channel,
    campaign_name,
    total_revenue

FROM ranked_campaigns

WHERE campaign_rank = 1

ORDER BY total_revenue DESC;


-- C5: Monthly Revenue and Month-over-Month Growth

WITH monthly_revenue AS (
    SELECT
        DATE_TRUNC('month', order_date)::DATE
            AS revenue_month,

        SUM(net_revenue_inr) AS total_revenue

    FROM clean_orders

    WHERE order_status = 'Delivered'

    GROUP BY DATE_TRUNC('month', order_date)::DATE
),

revenue_comparison AS (
    SELECT
        revenue_month,
        total_revenue,

        LAG(total_revenue) OVER (
            ORDER BY revenue_month
        ) AS previous_month_revenue

    FROM monthly_revenue
)

SELECT
    TO_CHAR(revenue_month, 'Mon YYYY')
        AS month_year,

    ROUND(total_revenue, 2)
        AS monthly_revenue,

    ROUND(
        (total_revenue - previous_month_revenue)
        * 100.0 /
        NULLIF(previous_month_revenue, 0), 1
    ) AS mom_growth_percentage

FROM revenue_comparison

ORDER BY revenue_month;



-- SECTION D: FUNNEL AND COHORT ANALYSIS

-- D1: Customer-Level Funnel Analysis by Channel

WITH funnel_data AS (
    SELECT
        cp.channel,

        COUNT(DISTINCT CASE
            WHEN e.event_type = 'visit'
            THEN e.customer_id
        END) AS visitors,

        COUNT(DISTINCT CASE
            WHEN e.event_type = 'add_to_cart'
            THEN e.customer_id
        END) AS carts,

        COUNT(DISTINCT CASE
            WHEN e.event_type = 'checkout'
            THEN e.customer_id
        END) AS checkouts,

        COUNT(DISTINCT CASE
            WHEN e.event_type = 'purchase'
            THEN e.customer_id
        END) AS purchasers

    FROM events e

    INNER JOIN customers c
        ON e.customer_id = c.customer_id

    INNER JOIN campaigns cp
        ON c.acquired_campaign_id = cp.campaign_id

    GROUP BY cp.channel
)

SELECT
    channel,
    visitors,
    carts,
    checkouts,
    purchasers,

    ROUND(
        carts * 100.0 / NULLIF(visitors, 0), 1
    ) AS visit_to_cart_pct,

    ROUND(
        checkouts * 100.0 / NULLIF(carts, 0), 1
    ) AS cart_to_checkout_pct,

    ROUND(
        purchasers * 100.0 / NULLIF(checkouts, 0), 1
    ) AS checkout_to_purchase_pct,

    ROUND(
        purchasers * 100.0 / NULLIF(visitors, 0), 1
    ) AS visit_to_purchase_pct

FROM funnel_data

ORDER BY visit_to_purchase_pct DESC;



-- D2: Funnel Data Validation

WITH customer_events AS (
    SELECT
        customer_id,

        MAX(CASE
            WHEN event_type = 'purchase'
            THEN 1 ELSE 0
        END) AS has_purchase,

        MAX(CASE
            WHEN event_type = 'checkout'
            THEN 1 ELSE 0
        END) AS has_checkout

    FROM events

    GROUP BY customer_id
)

SELECT
    COUNT(*) FILTER (
        WHERE ce.has_purchase = 1
        AND ce.has_checkout = 0
    ) AS purchase_without_checkout,

    COUNT(*) FILTER (
        WHERE ce.has_purchase = 1

        AND NOT EXISTS (
            SELECT 1
            FROM orders o
            WHERE o.customer_id = ce.customer_id
        )
    ) AS purchase_without_raw_order

FROM customer_events ce;



-- D3: Monthly Cohort Retention Analysis

WITH delivered_orders AS (
    SELECT DISTINCT
        customer_id,

        DATE_TRUNC('month', order_date)::DATE
            AS order_month

    FROM clean_orders

    WHERE order_status = 'Delivered'
),

customer_cohorts AS (
    SELECT
        customer_id,
        MIN(order_month) AS cohort_month

    FROM delivered_orders

    GROUP BY customer_id
),

cohort_activity AS (
    SELECT
        c.customer_id,
        c.cohort_month,
        d.order_month,

        (
            EXTRACT(YEAR FROM d.order_month)
            - EXTRACT(YEAR FROM c.cohort_month)
        ) * 12
        +
        (
            EXTRACT(MONTH FROM d.order_month)
            - EXTRACT(MONTH FROM c.cohort_month)
        ) AS month_number

    FROM customer_cohorts c

    INNER JOIN delivered_orders d
        ON c.customer_id = d.customer_id
),

data_limit AS (
    SELECT MAX(order_month) AS last_month
    FROM delivered_orders
)

SELECT
    TO_CHAR(ca.cohort_month, 'Mon YYYY')
        AS cohort_month,

    COUNT(DISTINCT ca.customer_id)
        AS cohort_size,

    CASE
        WHEN ca.cohort_month + INTERVAL '1 month'
             <= dl.last_month
        THEN ROUND(
            COUNT(DISTINCT CASE
                WHEN ca.month_number = 1
                THEN ca.customer_id
            END) * 100.0 /
            COUNT(DISTINCT ca.customer_id), 1
        )
    END AS month_1_retention_pct,

    CASE
        WHEN ca.cohort_month + INTERVAL '2 months'
             <= dl.last_month
        THEN ROUND(
            COUNT(DISTINCT CASE
                WHEN ca.month_number = 2
                THEN ca.customer_id
            END) * 100.0 /
            COUNT(DISTINCT ca.customer_id), 1
        )
    END AS month_2_retention_pct,

    CASE
        WHEN ca.cohort_month + INTERVAL '3 months'
             <= dl.last_month
        THEN ROUND(
            COUNT(DISTINCT CASE
                WHEN ca.month_number = 3
                THEN ca.customer_id
            END) * 100.0 /
            COUNT(DISTINCT ca.customer_id), 1
        )
    END AS month_3_retention_pct

FROM cohort_activity ca

CROSS JOIN data_limit dl

GROUP BY
    ca.cohort_month,
    dl.last_month

ORDER BY ca.cohort_month;



SELECT
    COUNT(*) AS total_orders,
    COUNT(DISTINCT order_id) AS unique_orders,
    COUNT(*) FILTER (
        WHERE net_revenue_inr IS NULL
    ) AS missing_revenue,
    ROUND(SUM(net_revenue_inr), 2) AS total_revenue
FROM clean_orders;