-- Name: IRAFASHA Schadrack
-- Student ID: 20251SEN246
-- Group: B
-- Project: E-Commerce Transaction Management and Anomaly Detection System

WHENEVER SQLERROR EXIT SQL.SQLCODE

CREATE SEQUENCE seq_roles START WITH 1 NOCACHE;
CREATE SEQUENCE seq_users START WITH 1 NOCACHE;
CREATE SEQUENCE seq_workflow_cases START WITH 1 NOCACHE;
CREATE SEQUENCE seq_workflow_state START WITH 1 NOCACHE;
CREATE SEQUENCE seq_anomaly_flags START WITH 1 NOCACHE;
CREATE SEQUENCE seq_anomaly_resolutions START WITH 1 NOCACHE;
CREATE SEQUENCE seq_delivery_events START WITH 1 NOCACHE;
CREATE SEQUENCE seq_closeout_events START WITH 1 NOCACHE;
CREATE SEQUENCE seq_audit_log START WITH 1 NOCACHE;
CREATE SEQUENCE seq_holidays START WITH 1 NOCACHE;
CREATE SEQUENCE seq_workflow_snapshots START WITH 1 NOCACHE;

CREATE TABLE roles (
    role_id NUMBER DEFAULT seq_roles.NEXTVAL PRIMARY KEY,
    role_code VARCHAR2(20) UNIQUE NOT NULL,
    role_name VARCHAR2(100) NOT NULL,
    role_description VARCHAR2(500) NOT NULL,
    created_at TIMESTAMP DEFAULT SYSTIMESTAMP NOT NULL
);

CREATE TABLE users (
    user_id NUMBER DEFAULT seq_users.NEXTVAL PRIMARY KEY,
    username VARCHAR2(80) UNIQUE NOT NULL,
    role_code VARCHAR2(20) NOT NULL,
    active_flag CHAR(1) DEFAULT 'Y' NOT NULL,
    created_at TIMESTAMP DEFAULT SYSTIMESTAMP NOT NULL,
    CONSTRAINT fk_users_role FOREIGN KEY (role_code)
        REFERENCES roles(role_code),
    CONSTRAINT ck_users_active CHECK (active_flag IN ('Y', 'N'))
);

CREATE TABLE workflow_cases (
    case_id NUMBER DEFAULT seq_workflow_cases.NEXTVAL PRIMARY KEY,
    case_reference VARCHAR2(40) UNIQUE NOT NULL,
    source_order_id VARCHAR2(32) NOT NULL,
    created_by VARCHAR2(80) NOT NULL,
    created_at TIMESTAMP DEFAULT SYSTIMESTAMP NOT NULL,
    source_details VARCHAR2(500),
    CONSTRAINT fk_workflow_case_user FOREIGN KEY (created_by)
        REFERENCES users(username)
);

CREATE TABLE workflow_order_snapshots (
    snapshot_id NUMBER DEFAULT seq_workflow_snapshots.NEXTVAL PRIMARY KEY,
    case_id NUMBER NOT NULL,
    source_order_id VARCHAR2(32) NOT NULL,
    order_status VARCHAR2(20) NOT NULL,
    purchase_ts TIMESTAMP NOT NULL,
    approved_at TIMESTAMP,
    delivered_carrier_date TIMESTAMP,
    delivered_customer_date TIMESTAMP,
    estimated_delivery_date TIMESTAMP,
    captured_at TIMESTAMP DEFAULT SYSTIMESTAMP NOT NULL,
    CONSTRAINT fk_snapshot_case FOREIGN KEY (case_id)
        REFERENCES workflow_cases(case_id)
);

CREATE TABLE workflow_state (
    state_id NUMBER DEFAULT seq_workflow_state.NEXTVAL PRIMARY KEY,
    case_id NUMBER NOT NULL,
    from_state VARCHAR2(30),
    to_state VARCHAR2(30) NOT NULL,
    action_code VARCHAR2(40) NOT NULL,
    actor_username VARCHAR2(80) NOT NULL,
    actor_role VARCHAR2(20) NOT NULL,
    event_ts TIMESTAMP DEFAULT SYSTIMESTAMP NOT NULL,
    details VARCHAR2(500),
    CONSTRAINT fk_workflow_state_case FOREIGN KEY (case_id)
        REFERENCES workflow_cases(case_id)
);

CREATE TABLE workflow_transition_rules (
    from_state VARCHAR2(30) NOT NULL,
    action_code VARCHAR2(40) NOT NULL,
    to_state VARCHAR2(30) NOT NULL,
    required_role VARCHAR2(20) NOT NULL,
    CONSTRAINT pk_workflow_transition PRIMARY KEY (
        from_state,
        action_code
    ),
    CONSTRAINT fk_transition_role FOREIGN KEY (required_role)
        REFERENCES roles(role_code)
);

CREATE TABLE anomaly_flags (
    anomaly_id NUMBER DEFAULT seq_anomaly_flags.NEXTVAL PRIMARY KEY,
    case_id NUMBER NOT NULL,
    rule_code VARCHAR2(40) NOT NULL,
    severity VARCHAR2(10) NOT NULL,
    category VARCHAR2(30) NOT NULL,
    details VARCHAR2(500) NOT NULL,
    detected_by VARCHAR2(80) NOT NULL,
    detected_at TIMESTAMP DEFAULT SYSTIMESTAMP NOT NULL,
    CONSTRAINT fk_anomaly_case FOREIGN KEY (case_id)
        REFERENCES workflow_cases(case_id),
    CONSTRAINT uq_anomaly_case_rule UNIQUE (case_id, rule_code),
    CONSTRAINT ck_anomaly_severity CHECK (
        severity IN ('CRITICAL', 'HIGH', 'MEDIUM', 'LOW')
    )
);

CREATE TABLE anomaly_resolutions (
    resolution_id NUMBER DEFAULT seq_anomaly_resolutions.NEXTVAL PRIMARY KEY,
    anomaly_id NUMBER NOT NULL,
    resolution VARCHAR2(20) NOT NULL,
    resolution_note VARCHAR2(500) NOT NULL,
    reviewer_username VARCHAR2(80) NOT NULL,
    resolved_at TIMESTAMP DEFAULT SYSTIMESTAMP NOT NULL,
    CONSTRAINT fk_resolution_anomaly FOREIGN KEY (anomaly_id)
        REFERENCES anomaly_flags(anomaly_id),
    CONSTRAINT ck_resolution_result CHECK (
        resolution IN ('RESOLVED', 'ESCALATED', 'REJECTED')
    )
);

CREATE TABLE delivery_events (
    delivery_event_id NUMBER DEFAULT seq_delivery_events.NEXTVAL PRIMARY KEY,
    case_id NUMBER NOT NULL,
    event_type VARCHAR2(40) NOT NULL,
    event_note VARCHAR2(500),
    performed_by VARCHAR2(80) NOT NULL,
    event_ts TIMESTAMP DEFAULT SYSTIMESTAMP NOT NULL,
    CONSTRAINT fk_delivery_case FOREIGN KEY (case_id)
        REFERENCES workflow_cases(case_id)
);

CREATE TABLE closeout_events (
    closeout_event_id NUMBER DEFAULT seq_closeout_events.NEXTVAL PRIMARY KEY,
    case_id NUMBER NOT NULL,
    decision VARCHAR2(20) NOT NULL,
    comments VARCHAR2(500),
    manager_username VARCHAR2(80) NOT NULL,
    event_ts TIMESTAMP DEFAULT SYSTIMESTAMP NOT NULL,
    CONSTRAINT fk_closeout_case FOREIGN KEY (case_id)
        REFERENCES workflow_cases(case_id),
    CONSTRAINT ck_closeout_decision CHECK (
        decision IN ('APPROVED', 'REJECTED')
    )
);

CREATE TABLE audit_log (
    audit_id NUMBER DEFAULT seq_audit_log.NEXTVAL PRIMARY KEY,
    actor_username VARCHAR2(80),
    actor_role VARCHAR2(20),
    action_ts TIMESTAMP DEFAULT SYSTIMESTAMP NOT NULL,
    table_name VARCHAR2(128) NOT NULL,
    operation VARCHAR2(30) NOT NULL,
    result VARCHAR2(10) NOT NULL,
    details VARCHAR2(500),
    session_id NUMBER
);

CREATE TABLE holidays (
    holiday_id NUMBER DEFAULT seq_holidays.NEXTVAL PRIMARY KEY,
    holiday_date DATE UNIQUE NOT NULL,
    holiday_name VARCHAR2(100) NOT NULL,
    created_at TIMESTAMP DEFAULT SYSTIMESTAMP NOT NULL
);

CREATE TABLE phase6_protected_records (
    record_id NUMBER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    record_value VARCHAR2(100) NOT NULL,
    created_by VARCHAR2(80) DEFAULT USER NOT NULL,
    created_at TIMESTAMP DEFAULT SYSTIMESTAMP NOT NULL
);

CREATE TABLE phase6_secondary_records (
    record_id NUMBER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    record_value VARCHAR2(100) NOT NULL,
    created_by VARCHAR2(80) DEFAULT USER NOT NULL,
    created_at TIMESTAMP DEFAULT SYSTIMESTAMP NOT NULL
);

CREATE INDEX idx_workflow_state_case
    ON workflow_state (case_id, state_id);
CREATE INDEX idx_anomaly_case
    ON anomaly_flags (case_id, detected_at);
CREATE INDEX idx_audit_log_time
    ON audit_log (action_ts, result);
CREATE INDEX idx_snapshot_case
    ON workflow_order_snapshots (case_id);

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
