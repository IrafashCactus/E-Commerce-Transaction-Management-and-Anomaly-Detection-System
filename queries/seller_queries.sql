-- Name: IRAFASHA Schadrack
-- Student ID: 20251SEN246
-- Group: B
-- Project: E-Commerce Transaction Management and Anomaly Detection System

WITH seller_results AS (
    SELECT
        oi.seller_id,
        oi.order_id,
        MAX(
            CASE
                WHEN o.delivered_carrier_date > oi.shipping_limit_date
                THEN 1
                ELSE 0
            END
        ) AS is_late
    FROM order_items oi
    JOIN orders o ON o.order_id = oi.order_id
    WHERE oi.shipping_limit_date IS NOT NULL
      AND o.delivered_carrier_date IS NOT NULL
      AND o.order_status NOT IN ('canceled', 'unavailable')
    GROUP BY oi.seller_id, oi.order_id
)
SELECT
    seller_id,
    COUNT(*) AS eligible_orders,
    SUM(is_late) AS late_orders,
    ROUND(100 * SUM(is_late) / COUNT(*), 2) AS late_rate
FROM seller_results
GROUP BY seller_id
ORDER BY late_rate DESC, seller_id;
