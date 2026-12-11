-- Name: IRAFASHA Schadrack
-- Student ID: 20251SEN246
-- Group: B
-- Project: E-Commerce Transaction Management and Anomaly Detection System

CREATE OR REPLACE TRIGGER trg_roles_append_only
BEFORE UPDATE OR DELETE ON roles
FOR EACH ROW
BEGIN
    RAISE_APPLICATION_ERROR(
        -20071,
        'Roles are append-only; updates and deletes are prohibited.'
    );
END;
/

CREATE OR REPLACE TRIGGER trg_users_append_only
BEFORE UPDATE OR DELETE ON users
FOR EACH ROW
BEGIN
    RAISE_APPLICATION_ERROR(
        -20072,
        'Users are append-only; updates and deletes are prohibited.'
    );
END;
/

CREATE OR REPLACE TRIGGER trg_cases_append_only
BEFORE UPDATE OR DELETE ON workflow_cases
FOR EACH ROW
BEGIN
    RAISE_APPLICATION_ERROR(
        -20073,
        'Workflow cases are append-only; updates and deletes are prohibited.'
    );
END;
/

CREATE OR REPLACE TRIGGER trg_state_append_only
BEFORE UPDATE OR DELETE ON workflow_state
FOR EACH ROW
BEGIN
    RAISE_APPLICATION_ERROR(
        -20074,
        'Workflow state history is append-only.'
    );
END;
/

CREATE OR REPLACE TRIGGER trg_anomaly_append_only
BEFORE UPDATE OR DELETE ON anomaly_flags
FOR EACH ROW
BEGIN
    RAISE_APPLICATION_ERROR(
        -20075,
        'Anomaly flags are append-only; resolution uses a separate append-only table.'
    );
END;
/

CREATE OR REPLACE TRIGGER trg_resolution_append_only
BEFORE UPDATE OR DELETE ON anomaly_resolutions
FOR EACH ROW
BEGIN
    RAISE_APPLICATION_ERROR(
        -20076,
        'Anomaly resolutions are append-only.'
    );
END;
/

CREATE OR REPLACE TRIGGER trg_delivery_append_only
BEFORE UPDATE OR DELETE ON delivery_events
FOR EACH ROW
BEGIN
    RAISE_APPLICATION_ERROR(
        -20077,
        'Delivery events are append-only.'
    );
END;
/

CREATE OR REPLACE TRIGGER trg_closeout_append_only
BEFORE UPDATE OR DELETE ON closeout_events
FOR EACH ROW
BEGIN
    RAISE_APPLICATION_ERROR(
        -20078,
        'Close-out events are append-only.'
    );
END;
/

CREATE OR REPLACE TRIGGER trg_audit_append_only
BEFORE UPDATE OR DELETE ON audit_log
FOR EACH ROW
BEGIN
    RAISE_APPLICATION_ERROR(
        -20079,
        'Audit records are append-only.'
    );
END;
/

CREATE OR REPLACE TRIGGER trg_holidays_append_only
BEFORE UPDATE OR DELETE ON holidays
FOR EACH ROW
BEGIN
    RAISE_APPLICATION_ERROR(
        -20080,
        'Holiday records are append-only.'
    );
END;
/

CREATE OR REPLACE TRIGGER trg_snapshot_append_only
BEFORE UPDATE OR DELETE ON workflow_order_snapshots
FOR EACH ROW
BEGIN
    RAISE_APPLICATION_ERROR(
        -20081,
        'Workflow order snapshots are append-only.'
    );
END;
/
