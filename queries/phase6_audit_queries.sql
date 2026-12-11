-- Name: IRAFASHA Schadrack
-- Student ID: 20251SEN246
-- Group: B
-- Project: E-Commerce Transaction Management and Anomaly Detection System

SELECT
    result,
    operation,
    COUNT(*) AS attempt_count,
    MAX(action_ts) AS latest_attempt
FROM phase6_audit_log
GROUP BY result, operation
ORDER BY result, operation;

SELECT
    audit_id,
    user_name,
    action_ts,
    table_name,
    operation,
    result,
    details,
    session_id
FROM phase6_audit_log
ORDER BY action_ts DESC, audit_id DESC;

SELECT
    holiday_date,
    holiday_name
FROM phase6_holidays
ORDER BY holiday_date;
