-- Name: IRAFASHA Schadrack
-- Student ID: 20251SEN246
-- Group: B
-- Project: E-Commerce Transaction Management and Anomaly Detection System

SELECT
    flag_id,
    order_id,
    seller_id,
    rule_code,
    severity,
    status,
    detected_at,
    details
FROM anomaly_flags
ORDER BY detected_at DESC, flag_id DESC;

SELECT rule_code, severity, status, COUNT(*) AS total_flags
FROM anomaly_flags
GROUP BY rule_code, severity, status
ORDER BY rule_code, severity, status;
