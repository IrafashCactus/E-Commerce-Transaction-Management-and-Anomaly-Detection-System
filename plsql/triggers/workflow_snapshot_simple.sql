-- Name: IRAFASHA Schadrack
-- Student ID: 20251SEN246
-- Group: B
-- Project: E-Commerce Transaction Management and Anomaly Detection System

CREATE OR REPLACE TRIGGER trg_workflow_snapshot_weekday_guard
BEFORE INSERT OR UPDATE OR DELETE ON workflow_order_snapshots
FOR EACH ROW
DECLARE
    v_operation VARCHAR2(30);
BEGIN
    IF INSERTING THEN
        v_operation := 'INSERT';
    ELSIF UPDATING THEN
        v_operation := 'UPDATE';
    ELSE
        v_operation := 'DELETE';
    END IF;

    IF NOT f_can_modify THEN
        pkg_audit.log_attempt(
            USER,
            'WORKFLOW_ORDER_SNAPSHOTS',
            v_operation,
            'DENIED',
            'Operation denied on a weekend or public holiday.'
        );
        RAISE_APPLICATION_ERROR(
            -20001,
            'Operation not allowed on a weekend or public holiday. Attempt logged.'
        );
    END IF;

    pkg_audit.log_attempt(
        USER,
        'WORKFLOW_ORDER_SNAPSHOTS',
        v_operation,
        'ALLOWED',
        'Operation allowed by the weekday/holiday rule.'
    );
END;
/
