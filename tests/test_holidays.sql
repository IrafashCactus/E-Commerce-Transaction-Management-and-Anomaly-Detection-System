-- Name: IRAFASHA Schadrack
-- Student ID: 20251SEN246
-- Group: B
-- Project: E-Commerce Transaction Management and Anomaly Detection System

WHENEVER SQLERROR EXIT SQL.SQLCODE
SET SERVEROUTPUT ON;

DECLARE
    v_case_id NUMBER;
    v_snapshot_id NUMBER;
    v_before_audit NUMBER;
    v_after_audit NUMBER;
    v_cursor SYS_REFCURSOR;
    v_holiday_date DATE;
    v_holiday_name VARCHAR2(100);
    v_recurring CHAR(1);
    v_denied BOOLEAN;
    v_modification_allowed BOOLEAN;

    PROCEDURE assert_denied(
        p_label VARCHAR2,
        p_denied BOOLEAN
    ) IS
    BEGIN
        IF NOT p_denied THEN
            RAISE_APPLICATION_ERROR(
                -20110,
                p_label || ' was not denied'
            );
        END IF;
        DBMS_OUTPUT.PUT_LINE(p_label || ': DENIED');
    END;
BEGIN
    SELECT case_id
    INTO v_case_id
    FROM workflow_cases
    FETCH FIRST 1 ROW ONLY;

    SELECT snapshot_id
    INTO v_snapshot_id
    FROM workflow_order_snapshots
    WHERE case_id = v_case_id
    FETCH FIRST 1 ROW ONLY;

    IF NOT f_is_holiday_or_weekend(DATE '2027-01-01') THEN
        RAISE_APPLICATION_ERROR(
            -20111,
            'Recurring New Year holiday was not detected'
        );
    END IF;

    IF NOT f_is_holiday_or_weekend(DATE '2027-01-02') THEN
        RAISE_APPLICATION_ERROR(
            -20112,
            'Saturday was not detected'
        );
    END IF;

    IF f_is_holiday_or_weekend(DATE '2027-01-25') THEN
        RAISE_APPLICATION_ERROR(
            -20113,
            'Normal Monday was incorrectly denied'
        );
    END IF;

    pkg_clock.set_fake_date(DATE '2027-01-25');
    v_modification_allowed := f_can_modify;
    IF v_modification_allowed THEN
        RAISE_APPLICATION_ERROR(-20117, 'Weekday modification was allowed');
    END IF;
    pkg_clock.set_fake_date(DATE '2027-01-02');
    v_modification_allowed := f_can_modify;
    IF NOT v_modification_allowed THEN
        RAISE_APPLICATION_ERROR(-20118, 'Weekend modification was denied');
    END IF;
    pkg_clock.set_fake_date(DATE '2027-01-01');
    v_modification_allowed := f_can_modify;
    IF v_modification_allowed THEN
        RAISE_APPLICATION_ERROR(-20119, 'Holiday modification was allowed');
    END IF;
    DBMS_OUTPUT.PUT_LINE('Modification function boundaries: PASS');

    pkg_clock.set_fake_date(DATE '2026-12-31');
    v_cursor := upcoming_month_holidays;
    FETCH v_cursor INTO
        v_holiday_date,
        v_holiday_name,
        v_recurring;

    IF v_cursor%NOTFOUND THEN
        RAISE_APPLICATION_ERROR(
            -20114,
            'Upcoming-month holiday cursor returned no rows'
        );
    END IF;
    CLOSE v_cursor;

    SELECT COUNT(*)
    INTO v_before_audit
    FROM audit_log;

    pkg_clock.set_fake_date(DATE '2027-01-04');

    v_denied := FALSE;
    BEGIN
        INSERT INTO workflow_order_snapshots (
            case_id,
            source_order_id,
            order_status,
            purchase_ts,
            approved_at,
            delivered_carrier_date,
            delivered_customer_date,
            estimated_delivery_date
        )
        SELECT
            case_id,
            source_order_id,
            order_status,
            purchase_ts,
            approved_at,
            delivered_carrier_date,
            delivered_customer_date,
            estimated_delivery_date
        FROM workflow_order_snapshots
        WHERE snapshot_id = v_snapshot_id;
    EXCEPTION
        WHEN OTHERS THEN
            IF SQLCODE = -20001 THEN
                v_denied := TRUE;
            ELSE
                RAISE;
            END IF;
    END;
    assert_denied('Weekday snapshot INSERT', v_denied);

    v_denied := FALSE;
    BEGIN
        UPDATE workflow_order_snapshots
        SET order_status = 'TEST_WEEKDAY_UPDATE'
        WHERE snapshot_id = v_snapshot_id;
    EXCEPTION
        WHEN OTHERS THEN
            IF SQLCODE = -20001 THEN
                v_denied := TRUE;
            ELSE
                RAISE;
            END IF;
    END;
    assert_denied('Weekday snapshot UPDATE', v_denied);

    v_denied := FALSE;
    BEGIN
        DELETE FROM workflow_order_snapshots
        WHERE snapshot_id = v_snapshot_id;
    EXCEPTION
        WHEN OTHERS THEN
            IF SQLCODE = -20001 THEN
                v_denied := TRUE;
            ELSE
                RAISE;
            END IF;
    END;
    assert_denied('Weekday snapshot DELETE', v_denied);

    pkg_clock.set_fake_date(DATE '2027-01-02');

    INSERT INTO workflow_order_snapshots (
        case_id,
        source_order_id,
        order_status,
        purchase_ts,
        approved_at,
        delivered_carrier_date,
        delivered_customer_date,
        estimated_delivery_date
    )
    SELECT
        case_id,
        source_order_id,
        order_status,
        purchase_ts,
        approved_at,
        delivered_carrier_date,
        delivered_customer_date,
        estimated_delivery_date
    FROM workflow_order_snapshots
    WHERE snapshot_id = v_snapshot_id;
    DBMS_OUTPUT.PUT_LINE('Weekend snapshot INSERT: ALLOWED');

    pkg_clock.set_fake_date(DATE '2027-01-01');

    v_denied := FALSE;
    BEGIN
        INSERT INTO workflow_order_snapshots (
            case_id,
            source_order_id,
            order_status,
            purchase_ts,
            approved_at,
            delivered_carrier_date,
            delivered_customer_date,
            estimated_delivery_date
        )
        SELECT
            case_id,
            source_order_id,
            order_status,
            purchase_ts,
            approved_at,
            delivered_carrier_date,
            delivered_customer_date,
            estimated_delivery_date
        FROM workflow_order_snapshots
        WHERE snapshot_id = v_snapshot_id;
    EXCEPTION
        WHEN OTHERS THEN
            IF SQLCODE = -20001 THEN
                v_denied := TRUE;
            ELSE
                RAISE;
            END IF;
    END;
    assert_denied('Holiday snapshot INSERT', v_denied);

    pkg_clock.set_fake_date(DATE '2027-01-02');

    BEGIN
        INSERT INTO workflow_state (
            case_id,
            from_state,
            to_state,
            action_code,
            actor_username,
            actor_role,
            details
        ) VALUES (
            v_case_id,
            'TEST',
            'TEST',
            'COMPOUND_TEST',
            'SYSTEM',
            'SYSTEM',
            'Compound trigger test'
        );
        RAISE_APPLICATION_ERROR(
            -20115,
            'Compound test insert was unexpectedly committed'
        );
    EXCEPTION
        WHEN OTHERS THEN
            IF SQLCODE != -20115 THEN
                RAISE;
            END IF;
    END;

    SELECT COUNT(*)
    INTO v_after_audit
    FROM audit_log;

    IF v_after_audit <= v_before_audit THEN
        RAISE_APPLICATION_ERROR(
            -20116,
            'No audit rows were written'
        );
    END IF;

    DBMS_OUTPUT.PUT_LINE(
        'Audit rows added: ' ||
        (v_after_audit - v_before_audit)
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
