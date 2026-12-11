-- Name: IRAFASHA Schadrack
-- Student ID: 20251SEN246
-- Group: B
-- Project: E-Commerce Transaction Management and Anomaly Detection System
-- Business question: How does each customer's cumulative paid spend grow?

WITH order_payments AS (
    SELECT o.customer_id,
           o.order_id,
           o.purchase_ts,
           SUM(p.payment_value) AS order_payment_total
    FROM orders o
    JOIN payments p ON p.order_id = o.order_id
    GROUP BY o.customer_id, o.order_id, o.purchase_ts
)
SELECT customer_id,
       order_id,
       purchase_ts,
       order_payment_total,
       SUM(order_payment_total) OVER (
           PARTITION BY customer_id
           ORDER BY purchase_ts, order_id
           ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
       ) AS running_paid_total
FROM order_payments
ORDER BY customer_id, purchase_ts, order_id
FETCH FIRST 25 ROWS ONLY;
