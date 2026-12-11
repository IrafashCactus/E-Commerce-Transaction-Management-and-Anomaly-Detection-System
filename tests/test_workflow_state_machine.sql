-- Name: IRAFASHA Schadrack
-- Student ID: 20251SEN246
-- Group: B
-- Project: E-Commerce Transaction Management and Anomaly Detection System

WHENEVER SQLERROR EXIT SQL.SQLCODE
SET SERVEROUTPUT ON;

DECLARE
    v_order_id orders.order_id%TYPE;
    v_case_id workflow_cases.case_id%TYPE;
    v_state workflow_state.to_state%TYPE;
    v_anomaly_id NUMBER;
    v_count NUMBER;
    v_denied BOOLEAN;
    v_details VARCHAR2(500);
    v_orders_cursor SYS_REFCURSOR;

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
    IF workflow_pkg.fn_user_role('user_clerk') != 'CLERK' THEN
        RAISE_APPLICATION_ERROR(-20098, 'User-role lookup failed');
    END IF;

    v_details := '  Customer reported' || CHR(10) || 'late delivery.  ';
    workflow_pkg.normalize_case_details(v_details);
    IF v_details != 'Customer reported late delivery.' THEN
        RAISE_APPLICATION_ERROR(
            -20096,
            'Case-detail normalization returned: ' || v_details
        );
    END IF;
    DBMS_OUTPUT.PUT_LINE('IN OUT case-detail normalization: PASS');

    workflow_pkg.get_source_orders('user_clerk', v_orders_cursor);
    IF NOT v_orders_cursor%ISOPEN THEN
        RAISE_APPLICATION_ERROR(-20097, 'Source-order OUT cursor was not opened');
    END IF;
    CLOSE v_orders_cursor;
    DBMS_OUTPUT.PUT_LINE('OUT source-order cursor: PASS');

    SELECT o.order_id
    INTO v_order_id
    FROM orders o
    WHERE NOT EXISTS (
        SELECT 1
        FROM workflow_cases wc
        WHERE wc.source_order_id = o.order_id
    )
    FETCH FIRST 1 ROW ONLY;

    IF workflow_pkg.fn_order_exists(v_order_id) != 1 THEN
        RAISE_APPLICATION_ERROR(-20099, 'Order-existence lookup failed');
    END IF;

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

    workflow_pkg.perform_action(
        'user_delivery',
        v_case_id,
        'DELIVERY_EXECUTE',
        NULL,
        NULL,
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
    ROLLBACK;
    pkg_clock.reset_fake_date;
EXCEPTION
    WHEN OTHERS THEN
        ROLLBACK;
        pkg_clock.reset_fake_date;
        RAISE;
END;
/
