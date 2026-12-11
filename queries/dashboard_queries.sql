-- Name: IRAFASHA Schadrack
-- Student ID: 20251SEN246
-- Group: B
-- Project: E-Commerce Transaction Management and Anomaly Detection System

SELECT
    COUNT(*) AS total_flags,
    COUNT(DISTINCT order_id) AS affected_orders,
    COUNT(DISTINCT seller_id) AS affected_sellers
FROM anomaly_flags;

SELECT rule_code, severity, COUNT(*) AS total_flags
FROM anomaly_flags
GROUP BY rule_code, severity
ORDER BY rule_code;

SELECT severity, COUNT(*) AS total_flags
FROM anomaly_flags
GROUP BY severity
ORDER BY CASE severity
    WHEN 'CRITICAL' THEN 1
    WHEN 'HIGH' THEN 2
    WHEN 'MEDIUM' THEN 3
    ELSE 4
END;
