-- Name: IRAFASHA Schadrack
-- Student ID: 20251SEN246
-- Group: B
-- Project: E-Commerce Transaction Management and Anomaly Detection System

WHENEVER SQLERROR EXIT SQL.SQLCODE
SET SERVEROUTPUT ON;

DECLARE
    v_order_id VARCHAR2(32);
    v_case_id NUMBER;
    v_state VARCHAR2(30);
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

    workflow_pkg.start_case(
        'user_clerk',
        v_order_id,
        'TKPROF T2 setup: create case'
    );

    SELECT case_id
    INTO v_case_id
    FROM workflow_cases
    WHERE source_order_id = v_order_id
      AND created_by = 'user_clerk'
    ORDER BY case_id DESC
    FETCH FIRST 1 ROW ONLY;

    workflow_pkg.run_validation('SYSTEM', v_case_id);
    v_state := workflow_pkg.fn_current_state(v_case_id);

    IF v_state = 'ANOMALY_REVIEW' THEN
        FOR anomaly IN (
            SELECT anomaly_id
            FROM anomaly_flags
            WHERE case_id = v_case_id
              AND NOT EXISTS (
                  SELECT 1
                  FROM anomaly_resolutions
                  WHERE anomaly_id = anomaly_flags.anomaly_id
              )
        ) LOOP
            workflow_pkg.resolve_anomaly(
                'user_reviewer',
                anomaly.anomaly_id,
                'RESOLVED',
                'TKPROF T2 setup: resolved'
            );
        END LOOP;
    END IF;

    COMMIT;

    DBMS_SESSION.SESSION_TRACE_ENABLE(
        waits => TRUE,
        binds => TRUE,
        plan_stat => 'ALL_EXECUTIONS'
    );

    workflow_pkg.review_decision(
        'user_reviewer',
        v_case_id,
        'APPROVE'
    );

    COMMIT;
    DBMS_SESSION.SESSION_TRACE_DISABLE;

    DBMS_OUTPUT.PUT_LINE('T2 reviewer approval trace completed.');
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
