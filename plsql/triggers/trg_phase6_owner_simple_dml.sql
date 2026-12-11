-- Name: IRAFASHA Schadrack
-- Student ID: 20251SEN246
-- Group: B
-- Project: E-Commerce Transaction Management and Anomaly Detection System

CREATE OR REPLACE TRIGGER trg_phase6_owner_simple_dml
BEFORE INSERT OR UPDATE OR DELETE ON phase6_secondary_records
FOR EACH ROW
DECLARE
    v_operation VARCHAR2(10);
BEGIN
    IF INSERTING THEN
        v_operation := 'INSERT';
    ELSIF UPDATING THEN
        v_operation := 'UPDATE';
    ELSE
        v_operation := 'DELETE';
    END IF;

    phase6_owner_security_pkg.enforce_action(
        'PHASE6_SECONDARY_RECORDS',
        v_operation
    );
END;
/
