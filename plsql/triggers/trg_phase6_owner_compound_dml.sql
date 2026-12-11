-- Name: IRAFASHA Schadrack
-- Student ID: 20251SEN246
-- Group: B
-- Project: E-Commerce Transaction Management and Anomaly Detection System

-- The compound trigger is needed for statement-level enforcement, one
-- audit decision per batch, and to avoid mutating-table problems that
-- simple row triggers can cause when they query the same protected table.
CREATE OR REPLACE TRIGGER trg_phase6_owner_compound_dml
FOR INSERT OR UPDATE OR DELETE ON phase6_protected_records
COMPOUND TRIGGER
    BEFORE STATEMENT IS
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
            'PHASE6_PROTECTED_RECORDS',
            v_operation
        );
    END BEFORE STATEMENT;
END trg_phase6_owner_compound_dml;
/
