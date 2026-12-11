-- Name: IRAFASHA Schadrack
-- Student ID: 20251SEN246
-- Group: B
-- Project: E-Commerce Transaction Management and Anomaly Detection System
-- Business question: How long does each customer wait between purchases?

SELECT customer_id,
       order_id,
       purchase_ts,
       LAG(purchase_ts) OVER (
           PARTITION BY customer_id
           ORDER BY purchase_ts, order_id
       ) AS previous_purchase_ts,
       purchase_ts - LAG(purchase_ts) OVER (
           PARTITION BY customer_id
           ORDER BY purchase_ts, order_id
       ) AS time_since_previous_purchase
FROM orders
ORDER BY customer_id, purchase_ts, order_id
FETCH FIRST 25 ROWS ONLY;
