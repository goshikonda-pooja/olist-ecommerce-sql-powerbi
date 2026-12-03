CREATE OR REPLACE VIEW olist.vw_dashboard_items AS

WITH review_summary AS (
    SELECT
        order_id,
        ROUND(AVG(NULLIF(review_score, '')::NUMERIC), 2) AS review_score
    FROM olist.order_reviews
    GROUP BY order_id
)

SELECT
    oi.order_id,

    NULLIF(oi.order_item_id, '')::INTEGER AS order_item_id,

    o.customer_id,

    NULLIF(o.order_purchase_timestamp, '')::TIMESTAMP AS order_date,

    DATE_TRUNC(
        'month',
        NULLIF(o.order_purchase_timestamp, '')::TIMESTAMP
    )::DATE AS order_month,

    EXTRACT(
        YEAR FROM NULLIF(o.order_purchase_timestamp, '')::TIMESTAMP
    )::INTEGER AS order_year,

    TO_CHAR(
        NULLIF(o.order_purchase_timestamp, '')::TIMESTAMP,
        'Mon'
    ) AS month_name,

    o.order_status,

    c.customer_city,

    c.customer_state,

    oi.product_id,

    COALESCE(
        pct.product_category_name_english,
        p.product_category_name,
        'Unknown'
    ) AS product_category,

    oi.seller_id,

    s.seller_city,

    s.seller_state,

    NULLIF(oi.price, '')::NUMERIC AS price,

    NULLIF(oi.freight_value, '')::NUMERIC AS freight_value,

    NULLIF(
        o.order_delivered_customer_date, ''
    )::TIMESTAMP AS delivered_date,

    NULLIF(
        o.order_estimated_delivery_date, ''
    )::TIMESTAMP AS estimated_delivery_date,

    CASE
        WHEN NULLIF(o.order_delivered_customer_date, '') IS NOT NULL
        THEN 1
        ELSE 0
    END AS is_delivered,

    CASE
        WHEN
            NULLIF(o.order_delivered_customer_date, '') IS NOT NULL
            AND
            NULLIF(o.order_estimated_delivery_date, '') IS NOT NULL
            AND
            NULLIF(o.order_delivered_customer_date, '')::TIMESTAMP
            >
            NULLIF(o.order_estimated_delivery_date, '')::TIMESTAMP
        THEN 1
        ELSE 0
    END AS is_late,

    CASE
        WHEN
            NULLIF(o.order_delivered_customer_date, '') IS NOT NULL
        THEN
            ROUND(
                (
                    EXTRACT(
                        EPOCH FROM
                        (
                            NULLIF(o.order_delivered_customer_date, '')::TIMESTAMP
                            -
                            NULLIF(o.order_purchase_timestamp, '')::TIMESTAMP
                        )
                    ) / 86400
                )::NUMERIC,
                2
            )
        ELSE NULL
    END AS delivery_days,

    rs.review_score

FROM olist.order_items oi

LEFT JOIN olist.orders o
    ON oi.order_id = o.order_id

LEFT JOIN olist.customers c
    ON o.customer_id = c.customer_id

LEFT JOIN olist.products p
    ON oi.product_id = p.product_id

LEFT JOIN olist.product_category_name_translation pct
    ON p.product_category_name = pct.product_category_name

LEFT JOIN olist.sellers s
    ON oi.seller_id = s.seller_id

LEFT JOIN review_summary rs
    ON oi.order_id = rs.order_id;
	SELECT *
FROM olist.vw_dashboard_items
LIMIT 10;
	CREATE OR REPLACE VIEW olist.vw_payment_methods AS

SELECT
    payment_type,

    COUNT(*) AS payment_records,

    COUNT(DISTINCT order_id) AS total_orders,

    ROUND(
        SUM(NULLIF(payment_value, '')::NUMERIC),
        2
    ) AS total_payment_value

FROM olist.order_payments

GROUP BY payment_type;
	SELECT *
FROM olist.vw_payment_methods
ORDER BY total_payment_value DESC;
CREATE OR REPLACE VIEW olist.vw_order_status AS

SELECT
    order_status,

    COUNT(*) AS total_orders,

    ROUND(
        COUNT(*) * 100.0 /
        NULLIF((SELECT COUNT(*) FROM olist.orders), 0),
        2
    ) AS order_percentage

FROM olist.orders

GROUP BY order_status;
SELECT *
FROM olist.vw_order_status
ORDER BY total_orders DESC;
SELECT
    table_schema,
    table_name
FROM information_schema.views
WHERE table_schema = 'olist'
ORDER BY table_name;
SELECT COUNT(*) AS dashboard_rows
FROM olist.vw_dashboard_items;
SELECT
    COUNT(*) AS total_rows,

    COUNT(*) FILTER (
        WHERE order_id IS NULL
    ) AS missing_order_id,

    COUNT(*) FILTER (
        WHERE order_date IS NULL
    ) AS missing_order_date,

    COUNT(*) FILTER (
        WHERE price IS NULL
    ) AS missing_price,

    COUNT(*) FILTER (
        WHERE customer_state IS NULL
    ) AS missing_customer_state

FROM olist.vw_dashboard_items;
SELECT
    COUNT(DISTINCT order_id) AS total_orders,

    ROUND(SUM(price), 2) AS total_product_revenue,

    COUNT(*) AS total_items_sold,

    ROUND(AVG(price), 2) AS average_item_price,

    ROUND(AVG(delivery_days), 2) AS average_delivery_days,

    ROUND(AVG(review_score), 2) AS average_review_score

FROM olist.vw_dashboard_items;
SELECT
    order_month,

    COUNT(DISTINCT order_id) AS total_orders,

    ROUND(SUM(price), 2) AS monthly_revenue

FROM olist.vw_dashboard_items

GROUP BY order_month

ORDER BY order_month;
SELECT
    product_category,

    COUNT(DISTINCT order_id) AS total_orders,

    COUNT(*) AS total_items,

    ROUND(SUM(price), 2) AS total_revenue

FROM olist.vw_dashboard_items

GROUP BY product_category

ORDER BY total_revenue DESC

LIMIT 10;
SELECT
    customer_state,

    COUNT(DISTINCT order_id) AS total_orders,

    ROUND(SUM(price), 2) AS total_revenue

FROM olist.vw_dashboard_items

GROUP BY customer_state

ORDER BY total_revenue DESC;
SELECT
    payment_type,

    total_orders,

    total_payment_value

FROM olist.vw_payment_methods

ORDER BY total_payment_value DESC;
SELECT
    COUNT(DISTINCT order_id) AS total_orders,

    COUNT(DISTINCT order_id) FILTER (
        WHERE is_delivered = 1
    ) AS delivered_orders,

    COUNT(DISTINCT order_id) FILTER (
        WHERE is_late = 1
    ) AS late_orders,

    ROUND(
        COUNT(DISTINCT order_id) FILTER (
            WHERE is_late = 1
        ) * 100.0
        /
        NULLIF(
            COUNT(DISTINCT order_id) FILTER (
                WHERE is_delivered = 1
            ),
            0
        ),
        2
    ) AS late_delivery_percentage

FROM olist.vw_dashboard_items;
SELECT
    review_score,

    COUNT(DISTINCT order_id) AS total_orders

FROM olist.vw_dashboard_items

WHERE review_score IS NOT NULL

GROUP BY review_score

ORDER BY review_score;
SELECT
    order_status,

    total_orders,

    order_percentage

FROM olist.vw_order_status

ORDER BY total_orders DESC;