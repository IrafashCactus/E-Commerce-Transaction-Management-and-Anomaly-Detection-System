-- Name: IRAFASHA Schadrack
-- Student ID: 20251SEN246
-- Group: B
-- Project: E-Commerce Transaction Management and Anomaly Detection System

WHENEVER SQLERROR EXIT SQL.SQLCODE
SET SERVEROUTPUT ON;

DECLARE
    v_run_id VARCHAR2(80);
    v_weekday DATE;
    v_weekend DATE;
    v_holiday DATE;
    v_month_start DATE;
    v_primary_id NUMBER;
    v_secondary_id NUMBER;
    v_denied BOOLEAN;
    v_allowed_count NUMBER;
    v_denied_count NUMBER;
    v_total_count NUMBER;
    v_injection_result NUMBER;

    PROCEDURE assert_denied(
        p_label VARCHAR2,
        p_action IN OUT NOCOPY BOOLEAN
    ) IS
    BEGIN
        IF NOT p_action THEN
            RAISE_APPLICATION_ERROR(
                -20061,
                p_label || ' was not denied'
            );
        END IF;
        DBMS_OUTPUT.PUT_LINE(p_label || ': DENIED');
    END;
BEGIN
    v_run_id := 'P6_' ||
        TO_CHAR(SYSTIMESTAMP, 'YYYYMMDDHH24MISSFF3');
    v_weekday := NEXT_DAY(TRUNC(SYSDATE), 'MONDAY');
    v_weekend := NEXT_DAY(TRUNC(SYSDATE), 'SATURDAY');
    v_month_start := ADD_MONTHS(TRUNC(SYSDATE, 'MM'), 1);
    v_holiday := NEXT_DAY(v_month_start - 1, 'MONDAY');

    MERGE INTO phase6_holidays target
    USING (
        SELECT v_holiday AS holiday_date,
               'Phase VI test holiday' AS holiday_name
        FROM dual
    ) source
    ON (target.holiday_date = source.holiday_date)
    WHEN NOT MATCHED THEN
        INSERT (holiday_date, holiday_name)
        VALUES (source.holiday_date, source.holiday_name);

    phase6_test_pkg.set_test_context(v_weekend, v_run_id);

    INSERT INTO phase6_protected_records (record_value)
    VALUES ('WEEKEND PRIMARY')
    RETURNING record_id INTO v_primary_id;
    DBMS_OUTPUT.PUT_LINE('Weekend compound-trigger INSERT: ALLOWED');

    INSERT INTO phase6_secondary_records (record_value)
    VALUES ('WEEKEND SECONDARY')
    RETURNING record_id INTO v_secondary_id;
    DBMS_OUTPUT.PUT_LINE('Weekend simple-trigger INSERT: ALLOWED');

    UPDATE phase6_protected_records
    SET record_value = 'WEEKEND PRIMARY UPDATED'
    WHERE record_id = v_primary_id;
    DBMS_OUTPUT.PUT_LINE('Weekend compound-trigger UPDATE: ALLOWED');

    phase6_test_pkg.set_test_context(v_weekday, v_run_id);

    v_denied := FALSE;
    BEGIN
        INSERT INTO phase6_protected_records (record_value)
        VALUES ('WEEKDAY PRIMARY');
    EXCEPTION
        WHEN OTHERS THEN
            IF SQLCODE = -20060 THEN
                v_denied := TRUE;
            ELSE
                RAISE;
            END IF;
    END;
    assert_denied('Weekday compound-trigger INSERT', v_denied);

    v_denied := FALSE;
    BEGIN
        UPDATE phase6_protected_records
        SET record_value = 'WEEKDAY UPDATE'
        WHERE record_id = v_primary_id;
    EXCEPTION
        WHEN OTHERS THEN
            IF SQLCODE = -20060 THEN
                v_denied := TRUE;
            ELSE
                RAISE;
            END IF;
    END;
    assert_denied('Weekday compound-trigger UPDATE', v_denied);

    v_denied := FALSE;
    BEGIN
        DELETE FROM phase6_protected_records
        WHERE record_id = v_primary_id;
    EXCEPTION
        WHEN OTHERS THEN
            IF SQLCODE = -20060 THEN
                v_denied := TRUE;
            ELSE
                RAISE;
            END IF;
    END;
    assert_denied('Weekday compound-trigger DELETE', v_denied);

    v_denied := FALSE;
    BEGIN
        INSERT INTO phase6_secondary_records (record_value)
        VALUES ('WEEKDAY SECONDARY');
    EXCEPTION
        WHEN OTHERS THEN
            IF SQLCODE = -20060 THEN
                v_denied := TRUE;
            ELSE
                RAISE;
            END IF;
    END;
    assert_denied('Weekday simple-trigger INSERT', v_denied);

    phase6_test_pkg.set_test_context(v_holiday, v_run_id);

    v_denied := FALSE;
    BEGIN
        INSERT INTO phase6_protected_records (record_value)
        VALUES ('HOLIDAY PRIMARY');
    EXCEPTION
        WHEN OTHERS THEN
            IF SQLCODE = -20060 THEN
                v_denied := TRUE;
            ELSE
                RAISE;
            END IF;
    END;
    assert_denied('Upcoming-month holiday INSERT', v_denied);

    phase6_test_pkg.set_test_context(v_weekend, v_run_id);

    DELETE FROM phase6_protected_records
    WHERE record_id = v_primary_id;
    DBMS_OUTPUT.PUT_LINE('Weekend compound-trigger DELETE: ALLOWED');

    DELETE FROM phase6_secondary_records
    WHERE record_id = v_secondary_id;
    DBMS_OUTPUT.PUT_LINE('Weekend simple-trigger DELETE: ALLOWED');

    SELECT COUNT(*)
    INTO v_allowed_count
    FROM phase6_audit_log
    WHERE details LIKE 'RUN_ID=' || v_run_id || ';%'
      AND result = 'ALLOWED';

    SELECT COUNT(*)
    INTO v_denied_count
    FROM phase6_audit_log
    WHERE details LIKE 'RUN_ID=' || v_run_id || ';%'
      AND result = 'DENIED';

    v_total_count := v_allowed_count + v_denied_count;

    IF v_allowed_count != 5 OR v_denied_count != 5 THEN
        RAISE_APPLICATION_ERROR(
            -20062,
            'Audit mismatch: allowed=' || v_allowed_count ||
            ', denied=' || v_denied_count
        );
    END IF;

    v_injection_result := phase6_security_pkg.fn_order_exists(
        ''' OR 1=1--'
    );

    IF v_injection_result != 0 THEN
        RAISE_APPLICATION_ERROR(
            -20063,
            'SQL injection input matched an order'
        );
    END IF;

    DBMS_OUTPUT.PUT_LINE(
        'Audit entries: ' || v_total_count ||
        ' (ALLOWED=' || v_allowed_count ||
        ', DENIED=' || v_denied_count || ')'
    );
    DBMS_OUTPUT.PUT_LINE(
        'SQL injection attempt: FAILED safely'
    );

    COMMIT;
    phase6_test_pkg.reset_test_context;
EXCEPTION
    WHEN OTHERS THEN
        phase6_test_pkg.reset_test_context;
        RAISE;
END;
/
