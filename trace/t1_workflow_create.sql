-- Name: IRAFASHA Schadrack
-- Student ID: 20251SEN246
-- Group: B
-- Project: E-Commerce Transaction Management and Anomaly Detection System

WHENEVER SQLERROR EXIT SQL.SQLCODE
SET SERVEROUTPUT ON;

DECLARE
    v_order_id VARCHAR2(32);
BEGIN
    SELECT o.order_id
    INTO v_order_id
    FROM orders o
    WHERE NOT EXISTS (
        SELECT 1
        FROM workflow_cases wc
        WHERE wc.source_order_id = o.order_id
    )
    FETCH FIRST 1 ROW ONLY;

    pkg_clock.set_fake_date(NEXT_DAY(TRUNC(SYSDATE), 'SATURDAY'));

    DBMS_SESSION.SESSION_TRACE_ENABLE(
        waits => TRUE,
        binds => TRUE,
        plan_stat => 'ALL_EXECUTIONS'
    );

    workflow_pkg.start_case(
        'user_clerk',
        v_order_id,
        'TKPROF T1: CLERK creates a workflow case'
    );

    COMMIT;
    DBMS_SESSION.SESSION_TRACE_DISABLE;

    DBMS_OUTPUT.PUT_LINE('T1 workflow creation trace completed.');
EXCEPTION
    WHEN OTHERS THEN
        DBMS_SESSION.SESSION_TRACE_DISABLE;
        pkg_clock.reset_fake_date;
        RAISE;
END;
/

BEGIN
    pkg_clock.reset_fake_date;
END;
/
