-- Name: IRAFASHA Schadrack
-- Student ID: 20251SEN246
-- Group: B
-- Project: E-Commerce Transaction Management and Anomaly Detection System

SELECT
    af.flag_id,
    af.order_id,
    af.seller_id,
    af.rule_code,
    af.severity,
    af.status,
    af.detected_at,
    af.resolved_at,
    af.details,
    o.order_status,
    o.purchase_ts
FROM anomaly_flags af
LEFT JOIN orders o ON o.order_id = af.order_id
ORDER BY af.detected_at DESC, af.flag_id DESC;
