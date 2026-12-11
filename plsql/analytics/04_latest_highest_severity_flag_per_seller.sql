-- Name: IRAFASHA Schadrack
-- Student ID: 20251SEN246
-- Group: B
-- Project: E-Commerce Transaction Management and Anomaly Detection System
-- Business question: What is each seller's latest highest-severity finding?

WITH ranked_flags AS (
    SELECT flag_id,
           seller_id,
           order_id,
           rule_code,
           severity,
           status,
           detected_at,
           ROW_NUMBER() OVER (
               PARTITION BY seller_id
               ORDER BY CASE severity
                   WHEN 'CRITICAL' THEN 1
                   WHEN 'HIGH' THEN 2
                   WHEN 'MEDIUM' THEN 3
                   ELSE 4
               END,
               detected_at DESC,
               flag_id DESC
           ) AS seller_flag_number
    FROM anomaly_flags
    WHERE seller_id IS NOT NULL
)
SELECT flag_id,
       seller_id,
       order_id,
       rule_code,
       severity,
       status,
       detected_at
FROM ranked_flags
WHERE seller_flag_number = 1
ORDER BY CASE severity
    WHEN 'CRITICAL' THEN 1
    WHEN 'HIGH' THEN 2
    WHEN 'MEDIUM' THEN 3
    ELSE 4
END, seller_id
FETCH FIRST 25 ROWS ONLY;
