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
    v_weekday DATE;
    v_run_id VARCHAR2(80);
    v_trace_file VARCHAR2(4000);
    v_denied BOOLEAN := FALSE;
BEGIN
    v_weekday := NEXT_DAY(TRUNC(SYSDATE), 'MONDAY');
    v_run_id := 'TRACE_DENIED_' ||
        TO_CHAR(SYSTIMESTAMP, 'YYYYMMDDHH24MISSFF3');

    phase6_test_pkg.set_test_context(v_weekday, v_run_id);

    DBMS_SESSION.SESSION_TRACE_ENABLE(
        waits => TRUE,
        binds => TRUE,
        plan_stat => 'ALL_EXECUTIONS'
    );

    BEGIN
        INSERT INTO phase6_protected_records (record_value)
        SELECT 'TRACE DENIED ' || LPAD(level, 4, '0')
        FROM dual
        CONNECT BY level <= 1000;
    EXCEPTION
        WHEN OTHERS THEN
            IF SQLCODE = -20060 THEN
                v_denied := TRUE;
            ELSE
                RAISE;
            END IF;
    END;

    COMMIT;

    DBMS_SESSION.SESSION_TRACE_DISABLE;

    SELECT p.tracefile
    INTO v_trace_file
    FROM v$session s
    JOIN v$process p ON p.addr = s.paddr
    WHERE s.sid = SYS_CONTEXT('USERENV', 'SID');

    :trace_file := v_trace_file;

    IF NOT v_denied THEN
        RAISE_APPLICATION_ERROR(
            -20065,
            'The denied trace transaction was unexpectedly allowed'
        );
    END IF;

    DBMS_OUTPUT.PUT_LINE('Denied trace transaction completed.');
END;
/

SPOOL trace/denied_trace_name.txt
PRINT trace_file
SPOOL OFF

BEGIN
    phase6_test_pkg.reset_test_context;
END;
/
