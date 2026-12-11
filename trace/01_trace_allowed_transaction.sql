-- Name: IRAFASHA Schadrack
-- Student ID: 20251SEN246
-- Group: B
-- Project: E-Commerce Transaction Management and Anomaly Detection System

WHENEVER SQLERROR EXIT SQL.SQLCODE
SET SERVEROUTPUT ON
SET ECHO OFF
SET FEEDBACK OFF
SET HEADING OFF
SET VERIFY OFF

VARIABLE trace_file VARCHAR2(4000)

DECLARE
    v_weekend DATE;
    v_run_id VARCHAR2(80);
    v_trace_file VARCHAR2(4000);
BEGIN
    v_weekend := NEXT_DAY(TRUNC(SYSDATE), 'SATURDAY');
    v_run_id := 'TRACE_ALLOWED_' ||
        TO_CHAR(SYSTIMESTAMP, 'YYYYMMDDHH24MISSFF3');

    phase6_test_pkg.set_test_context(v_weekend, v_run_id);

    DBMS_SESSION.SESSION_TRACE_ENABLE(
        waits => TRUE,
        binds => TRUE,
        plan_stat => 'ALL_EXECUTIONS'
    );

    INSERT INTO phase6_protected_records (record_value)
    SELECT 'TRACE ALLOWED ' || LPAD(level, 4, '0')
    FROM dual
    CONNECT BY level <= 1000;

    COMMIT;

    DBMS_SESSION.SESSION_TRACE_DISABLE;

    SELECT p.tracefile
    INTO v_trace_file
    FROM v$session s
    JOIN v$process p ON p.addr = s.paddr
    WHERE s.sid = SYS_CONTEXT('USERENV', 'SID');

    :trace_file := v_trace_file;

    DBMS_OUTPUT.PUT_LINE('Allowed trace transaction completed.');
END;
/

BEGIN
    phase6_test_pkg.set_test_context(
        NEXT_DAY(TRUNC(SYSDATE), 'SATURDAY'),
        'TRACE_ALLOWED_CLEANUP'
    );
    DELETE FROM phase6_protected_records
    WHERE record_value LIKE 'TRACE ALLOWED %';
    COMMIT;
    phase6_test_pkg.reset_test_context;
END;
/

SPOOL trace/allowed_trace_name.txt
PRINT trace_file
SPOOL OFF

BEGIN
    phase6_test_pkg.reset_test_context;
END;
/
