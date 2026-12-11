-- Name: IRAFASHA Schadrack
-- Student ID: 20251SEN246
-- Group: B
-- Project: E-Commerce Transaction Management and Anomaly Detection System

WHENEVER SQLERROR EXIT SQL.SQLCODE

CREATE OR REPLACE SYNONYM orders FOR irafasha.orders;
CREATE OR REPLACE SYNONYM order_items FOR irafasha.order_items;
CREATE OR REPLACE SYNONYM payments FOR irafasha.payments;
CREATE OR REPLACE SYNONYM reviews FOR irafasha.reviews;
CREATE OR REPLACE SYNONYM products FOR irafasha.products;
CREATE OR REPLACE SYNONYM product_categories
    FOR irafasha.product_categories;
CREATE OR REPLACE SYNONYM sellers FOR irafasha.sellers;
CREATE OR REPLACE SYNONYM customers FOR irafasha.customers;

CREATE OR REPLACE VIEW vw_workflow_current_state AS
SELECT
    c.case_id,
    c.case_reference,
    c.source_order_id,
    c.created_by,
    c.created_at,
    s.to_state AS current_state,
    s.action_code AS latest_action,
    s.actor_username AS latest_actor,
    s.event_ts AS state_changed_at
FROM workflow_cases c
JOIN workflow_state s
    ON s.state_id = (
        SELECT MAX(s2.state_id)
        FROM workflow_state s2
        WHERE s2.case_id = c.case_id
    );

CREATE OR REPLACE VIEW vw_workflow_case_summary AS
SELECT
    c.case_id,
    c.case_reference,
    c.source_order_id,
    c.created_by,
    c.created_at,
    s.to_state AS current_state,
    s.event_ts AS state_changed_at,
    (SELECT COUNT(*)
     FROM anomaly_flags af
     WHERE af.case_id = c.case_id) AS anomaly_count,
    (SELECT COUNT(*)
     FROM anomaly_resolutions ar
     JOIN anomaly_flags af ON af.anomaly_id = ar.anomaly_id
     WHERE af.case_id = c.case_id) AS resolution_count
FROM workflow_cases c
JOIN workflow_state s
    ON s.state_id = (
        SELECT MAX(s2.state_id)
        FROM workflow_state s2
        WHERE s2.case_id = c.case_id
    );

CREATE OR REPLACE VIEW vw_workflow_history AS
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
FROM workflow_state;

CREATE OR REPLACE VIEW vw_workflow_anomalies AS
WITH latest_resolutions AS (
    SELECT
        anomaly_id,
        resolution,
        resolution_note,
        reviewer_username,
        resolved_at,
        ROW_NUMBER() OVER (
            PARTITION BY anomaly_id
            ORDER BY resolution_id DESC
        ) AS resolution_rank
    FROM anomaly_resolutions
)
SELECT
    af.anomaly_id,
    af.case_id,
    af.rule_code,
    af.severity,
    af.category,
    af.details,
    af.detected_by,
    af.detected_at,
    ar.resolution,
    ar.resolution_note,
    ar.reviewer_username,
    ar.resolved_at
FROM anomaly_flags af
LEFT JOIN latest_resolutions ar
    ON ar.anomaly_id = af.anomaly_id
   AND ar.resolution_rank = 1;

CREATE OR REPLACE VIEW vw_workflow_delivery AS
SELECT
    delivery_event_id,
    case_id,
    event_type,
    event_note,
    performed_by,
    event_ts
FROM delivery_events;

CREATE OR REPLACE VIEW vw_workflow_closeout AS
SELECT
    closeout_event_id,
    case_id,
    decision,
    comments,
    manager_username,
    event_ts
FROM closeout_events;

CREATE OR REPLACE VIEW vw_workflow_audit AS
SELECT
    audit_id,
    actor_username,
    actor_role,
    action_ts,
    table_name,
    operation,
    result,
    details,
    session_id
FROM audit_log;

CREATE OR REPLACE VIEW vw_workflow_users AS
SELECT
    username,
    role_code,
    active_flag,
    created_at
FROM users;

CREATE OR REPLACE VIEW vw_workflow_source_orders AS
SELECT
    o.order_id,
    o.order_status,
    o.purchase_ts,
    o.approved_at,
    o.delivered_carrier_date,
    o.delivered_customer_date,
    o.estimated_delivery_date
FROM orders o;
