-- Name: IRAFASHA Schadrack
-- Student ID: 20251SEN246
-- Group: B
-- Project: E-Commerce Transaction Management and Anomaly Detection System

SELECT
    case_id,
    case_reference,
    source_order_id,
    current_state,
    anomaly_count,
    resolution_count,
    state_changed_at
FROM vw_workflow_case_summary
ORDER BY case_id DESC;

SELECT
    state_id,
    case_id,
    from_state,
    to_state,
    action_code,
    actor_username,
    actor_role,
    event_ts,
    details
FROM vw_workflow_history
ORDER BY case_id, state_id;

SELECT
    anomaly_id,
    case_id,
    rule_code,
    severity,
    category,
    details,
    detected_by,
    detected_at,
    resolution,
    resolution_note,
    reviewer_username,
    resolved_at
FROM vw_workflow_anomalies
ORDER BY case_id, anomaly_id;

SELECT
    actor_username,
    actor_role,
    action_ts,
    table_name,
    operation,
    result,
    details,
    session_id
FROM vw_workflow_audit
ORDER BY action_ts DESC, audit_id DESC;
