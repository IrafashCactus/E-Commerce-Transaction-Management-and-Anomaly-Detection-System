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
    v_denied BOOLEAN;
    v_allowed_count NUMBER;
    v_denied_count NUMBER;

    PROCEDURE assert_denied(
        p_label VARCHAR2,
        p_denied BOOLEAN
    ) IS
    BEGIN
        IF NOT p_denied THEN
            RAISE_APPLICATION_ERROR(
                -20100,
                p_label || ' was not denied'
            );
        END IF;
        DBMS_OUTPUT.PUT_LINE(p_label || ': DENIED');
    END;
BEGIN
    v_run_id := 'OWNER_P6_' ||
        TO_CHAR(SYSTIMESTAMP, 'YYYYMMDDHH24MISSFF3');
    v_weekday := NEXT_DAY(TRUNC(SYSDATE), 'MONDAY');
    v_weekend := NEXT_DAY(TRUNC(SYSDATE), 'SATURDAY');
    v_holiday := NEXT_DAY(
        ADD_MONTHS(TRUNC(SYSDATE, 'MM'), 1) - 1,
        'MONDAY'
    );

    MERGE INTO holidays target
    USING (
        SELECT v_holiday AS holiday_date,
               'Owner-schema test holiday' AS holiday_name
        FROM dual
    ) source
    ON (target.holiday_date = source.holiday_date)
    WHEN NOT MATCHED THEN
        INSERT (holiday_date, holiday_name)
        VALUES (source.holiday_date, source.holiday_name);

    phase6_owner_test_context_pkg.set_test_context(
        v_weekend,
        v_run_id
    );

    INSERT INTO phase6_protected_records (record_value)
    VALUES ('OWNER WEEKEND');

    UPDATE phase6_protected_records
    SET record_value = 'OWNER WEEKEND UPDATED'
    WHERE record_value = 'OWNER WEEKEND';

    DELETE FROM phase6_protected_records
    WHERE record_value = 'OWNER WEEKEND UPDATED';

    phase6_owner_test_context_pkg.set_test_context(
        v_weekday,
        v_run_id
    );

    v_denied := FALSE;
    BEGIN
        INSERT INTO phase6_protected_records (record_value)
        VALUES ('OWNER WEEKDAY');
    EXCEPTION
        WHEN OTHERS THEN
            IF SQLCODE = -20060 THEN
                v_denied := TRUE;
            ELSE
                RAISE;
            END IF;
    END;
    assert_denied('Owner-schema weekday INSERT', v_denied);

    phase6_owner_test_context_pkg.set_test_context(
        v_holiday,
        v_run_id
    );

    v_denied := FALSE;
    BEGIN
        INSERT INTO phase6_secondary_records (record_value)
        VALUES ('OWNER HOLIDAY');
    EXCEPTION
        WHEN OTHERS THEN
            IF SQLCODE = -20060 THEN
                v_denied := TRUE;
            ELSE
                RAISE;
            END IF;
    END;
    assert_denied('Owner-schema holiday INSERT', v_denied);

    SELECT COUNT(*)
    INTO v_allowed_count
    FROM audit_log
    WHERE details LIKE 'RUN_ID=' || v_run_id || ';%'
      AND result = 'ALLOWED';

    SELECT COUNT(*)
    INTO v_denied_count
    FROM audit_log
    WHERE details LIKE 'RUN_ID=' || v_run_id || ';%'
      AND result = 'DENIED';

    IF v_allowed_count != 3 OR v_denied_count != 2 THEN
        RAISE_APPLICATION_ERROR(
            -20101,
            'Owner-schema audit mismatch: allowed=' ||
            v_allowed_count || ', denied=' || v_denied_count
        );
    END IF;

    DBMS_OUTPUT.PUT_LINE(
        'Owner-schema Phase VI tests passed.'
    );

    ROLLBACK;
    phase6_owner_test_context_pkg.reset_test_context;
EXCEPTION
    WHEN OTHERS THEN
        ROLLBACK;
        phase6_owner_test_context_pkg.reset_test_context;
        RAISE;
END;
/
