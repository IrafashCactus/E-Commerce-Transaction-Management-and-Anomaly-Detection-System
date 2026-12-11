-- Name: IRAFASHA Schadrack
-- Student ID: 20251SEN246
-- Group: B
-- Project: E-Commerce Transaction Management and Anomaly Detection System

SELECT
    action,
    COUNT(*) AS total_entries,
    MAX(action_ts) AS latest_activity
FROM audit_log
GROUP BY action
ORDER BY action;

SELECT
    audit_id,
    table_name,
    action,
    ref_id,
    user_id,
    details,
    action_ts
FROM audit_log
ORDER BY action_ts DESC;
