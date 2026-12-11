-- Name: IRAFASHA Schadrack
-- Student ID: 20251SEN246
-- Group: B
-- Project: E-Commerce Transaction Management and Anomaly Detection System

WHENEVER SQLERROR EXIT SQL.SQLCODE
SET SERVEROUTPUT ON

DECLARE
    v_run_id VARCHAR2(80) :=
        'BATCH_TEST_' || TO_CHAR(SYSTIMESTAMP, 'YYYYMMDDHH24MISSFF3');
    v_attempts phase6_attempts;
    v_count NUMBER;
BEGIN
    v_attempts := phase6_attempts(
        phase6_attempt(
            USER,
            'PKG_AUDIT_BATCH_TEST',
            'INSERT',
            'ALLOWED',
            NULL,
            'RUN_ID=' || v_run_id || '; first batch row'
        ),
        phase6_attempt(
            USER,
            'PKG_AUDIT_BATCH_TEST',
            'UPDATE',
            'DENIED',
            NULL,
            'RUN_ID=' || v_run_id || '; second batch row'
        )
    );

    pkg_audit.log_batch(v_attempts);

    SELECT COUNT(*)
    INTO v_count
    FROM audit_log
    WHERE table_name = 'PKG_AUDIT_BATCH_TEST'
      AND details LIKE 'RUN_ID=' || v_run_id || ';%';

    IF v_count != 2 THEN
        RAISE_APPLICATION_ERROR(
            -20120,
            'Bulk audit insert expected 2 rows, found ' || v_count
        );
    END IF;

    DBMS_OUTPUT.PUT_LINE('PKG_AUDIT.log_batch FORALL: PASS (2 rows)');
END;
/
