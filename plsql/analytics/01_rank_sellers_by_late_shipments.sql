-- Name: IRAFASHA Schadrack
-- Student ID: 20251SEN246
-- Group: B
-- Project: E-Commerce Transaction Management and Anomaly Detection System
-- Business question: Which sellers have the highest late-shipment rate?

WITH order_shipping AS (
    SELECT oi.seller_id,
           oi.order_id,
           MAX(
               CASE
                   WHEN o.delivered_carrier_date > oi.shipping_limit_date
                   THEN 1 ELSE 0
               END
           ) AS late_flag
    FROM order_items oi
    JOIN orders o ON o.order_id = oi.order_id
    WHERE oi.shipping_limit_date IS NOT NULL
      AND o.delivered_carrier_date IS NOT NULL
      AND o.order_status NOT IN ('canceled', 'unavailable')
    GROUP BY oi.seller_id, oi.order_id
), seller_rates AS (
    SELECT seller_id,
           COUNT(*) AS eligible_orders,
           SUM(late_flag) AS late_orders,
           ROUND(100 * SUM(late_flag) / COUNT(*), 2) AS late_rate_pct
    FROM order_shipping
    GROUP BY seller_id
)
SELECT seller_id,
       eligible_orders,
       late_orders,
       late_rate_pct,
       RANK() OVER (
           ORDER BY late_rate_pct DESC, late_orders DESC
       ) AS seller_rank
FROM seller_rates
ORDER BY seller_rank, seller_id
FETCH FIRST 25 ROWS ONLY;
