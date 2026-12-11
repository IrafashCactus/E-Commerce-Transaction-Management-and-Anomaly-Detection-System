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
    v_anomaly_id NUMBER;
    v_count NUMBER;
    v_denied BOOLEAN;

    PROCEDURE assert_denied(
        p_label VARCHAR2,
        p_denied BOOLEAN
    ) IS
    BEGIN
        pkg_clock.set_fake_date(
            NEXT_DAY(TRUNC(SYSDATE), 'SATURDAY')
        );

        IF NOT p_denied THEN
            RAISE_APPLICATION_ERROR(
                -20091,
                p_label || ' was not denied'
            );
        END IF;
        DBMS_OUTPUT.PUT_LINE(p_label || ': DENIED');
    END;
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

    v_denied := FALSE;
    BEGIN
        workflow_pkg.start_case(
            'user_reviewer',
            v_order_id,
            'Wrong-role test'
        );
    EXCEPTION
        WHEN OTHERS THEN
            IF SQLCODE = -20082 THEN
                v_denied := TRUE;
            ELSE
                RAISE;
            END IF;
    END;
    assert_denied('CLERK-only case creation', v_denied);

    workflow_pkg.start_case(
        'user_clerk',
        v_order_id,
        'Phase VII workflow test'
    );

    SELECT case_id
    INTO v_case_id
    FROM workflow_cases
    WHERE source_order_id = v_order_id
      AND created_by = 'user_clerk'
    ORDER BY case_id DESC
    FETCH FIRST 1 ROW ONLY;

    v_state := workflow_pkg.fn_current_state(v_case_id);
    IF v_state != 'VALIDATION' THEN
        RAISE_APPLICATION_ERROR(
            -20092,
            'Expected VALIDATION, found ' || v_state
        );
    END IF;

    v_denied := FALSE;
    BEGIN
        workflow_pkg.run_validation('user_clerk', v_case_id);
    EXCEPTION
        WHEN OTHERS THEN
            IF SQLCODE = -20082 THEN
                v_denied := TRUE;
            ELSE
                RAISE;
            END IF;
    END;
    assert_denied('SYSTEM-only validation', v_denied);

    workflow_pkg.run_validation('SYSTEM', v_case_id);

    v_state := workflow_pkg.fn_current_state(v_case_id);

    IF v_state = 'ANOMALY_REVIEW' THEN
        FOR anomaly IN (
            SELECT anomaly_id
            FROM anomaly_flags af
            WHERE af.case_id = v_case_id
              AND NOT EXISTS (
                  SELECT 1
                  FROM anomaly_resolutions ar
                  WHERE ar.anomaly_id = af.anomaly_id
              )
        ) LOOP
            workflow_pkg.resolve_anomaly(
                'user_reviewer',
                anomaly.anomaly_id,
                'RESOLVED',
                'Test resolution'
            );
        END LOOP;
        v_state := workflow_pkg.fn_current_state(v_case_id);
    END IF;

    IF v_state != 'DECISION' THEN
        RAISE_APPLICATION_ERROR(
            -20093,
            'Expected DECISION, found ' || v_state
        );
    END IF;

    v_denied := FALSE;
    BEGIN
        workflow_pkg.review_decision(
            'user_delivery',
            v_case_id,
            'APPROVE'
        );
    EXCEPTION
        WHEN OTHERS THEN
            IF SQLCODE = -20082 THEN
                v_denied := TRUE;
            ELSE
                RAISE;
            END IF;
    END;
    assert_denied('REVIEWER-only decision', v_denied);

    workflow_pkg.review_decision(
        'user_reviewer',
        v_case_id,
        'APPROVE'
    );

    v_denied := FALSE;
    BEGIN
        workflow_pkg.delivery_execute(
            'user_manager',
            v_case_id,
            'Wrong-role delivery'
        );
    EXCEPTION
        WHEN OTHERS THEN
            IF SQLCODE = -20082 THEN
                v_denied := TRUE;
            ELSE
                RAISE;
            END IF;
    END;
    assert_denied('DELIVERY-only execution', v_denied);

    workflow_pkg.delivery_execute(
        'user_delivery',
        v_case_id,
        'Test delivery confirmed'
    );

    v_denied := FALSE;
    BEGIN
        workflow_pkg.manager_closeout(
            'user_reviewer',
            v_case_id,
            'APPROVED',
            'Wrong-role closeout'
        );
    EXCEPTION
        WHEN OTHERS THEN
            IF SQLCODE = -20082 THEN
                v_denied := TRUE;
            ELSE
                RAISE;
            END IF;
    END;
    assert_denied('MANAGER-only closeout', v_denied);

    workflow_pkg.manager_closeout(
        'user_manager',
        v_case_id,
        'APPROVED',
        'Test manager closeout'
    );

    v_state := workflow_pkg.fn_current_state(v_case_id);
    IF v_state != 'CLOSED' THEN
        RAISE_APPLICATION_ERROR(
            -20094,
            'Expected CLOSED, found ' || v_state
        );
    END IF;

    v_denied := FALSE;
    BEGIN
        UPDATE workflow_state
        SET details = 'Attempted mutation'
        WHERE case_id = v_case_id;
    EXCEPTION
        WHEN OTHERS THEN
            IF SQLCODE = -20074 THEN
                v_denied := TRUE;
            ELSE
                RAISE;
            END IF;
    END;
    assert_denied('Append-only state history', v_denied);

    SELECT COUNT(*)
    INTO v_count
    FROM workflow_state
    WHERE case_id = v_case_id;

    IF v_count < 6 THEN
        RAISE_APPLICATION_ERROR(
            -20095,
            'Expected complete workflow history'
        );
    END IF;

    DBMS_OUTPUT.PUT_LINE(
        'Workflow test passed for case ' || v_case_id
    );
    pkg_clock.reset_fake_date;
EXCEPTION
    WHEN OTHERS THEN
        pkg_clock.reset_fake_date;
        RAISE;
END;
/
