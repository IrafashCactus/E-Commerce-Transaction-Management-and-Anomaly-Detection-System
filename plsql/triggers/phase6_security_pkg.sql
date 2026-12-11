-- Name: IRAFASHA Schadrack
-- Student ID: 20251SEN246
-- Group: B
-- Project: E-Commerce Transaction Management and Anomaly Detection System

CREATE OR REPLACE PACKAGE phase6_security_pkg AS
    FUNCTION fn_is_restricted(
        p_test_date DATE DEFAULT NULL
    ) RETURN NUMBER;

    FUNCTION fn_order_exists(
        p_order_id VARCHAR2
    ) RETURN NUMBER;

    PROCEDURE log_attempt(
        p_table_name VARCHAR2,
        p_operation VARCHAR2,
        p_result VARCHAR2,
        p_details VARCHAR2
    );

    PROCEDURE enforce_action(
        p_table_name VARCHAR2,
        p_operation VARCHAR2
    );
END phase6_security_pkg;
/

CREATE OR REPLACE PACKAGE BODY phase6_security_pkg AS
    FUNCTION fn_is_restricted(
        p_test_date DATE DEFAULT NULL
    ) RETURN NUMBER IS
        v_date DATE;
        v_context_date VARCHAR2(8);
        v_next_month_start DATE;
        v_next_month_end DATE;
        v_holiday_count NUMBER;
        v_day_name VARCHAR2(3);
    BEGIN
        v_context_date := SYS_CONTEXT('PHASE6_TEST_CTX', 'TEST_DATE');

        IF p_test_date IS NOT NULL THEN
            v_date := TRUNC(p_test_date);
        ELSIF v_context_date IS NOT NULL THEN
            v_date := TO_DATE(v_context_date, 'YYYYMMDD');
        ELSE
            v_date := TRUNC(SYSDATE);
        END IF;

        v_day_name := TO_CHAR(
            v_date,
            'DY',
            'NLS_DATE_LANGUAGE=ENGLISH'
        );

        IF v_day_name IN ('MON', 'TUE', 'WED', 'THU', 'FRI') THEN
            RETURN 1;
        END IF;

        v_next_month_start := ADD_MONTHS(TRUNC(SYSDATE, 'MM'), 1);
        v_next_month_end := LAST_DAY(v_next_month_start);

        SELECT COUNT(*)
        INTO v_holiday_count
        FROM phase6_holidays
        WHERE holiday_date = v_date
          AND v_date BETWEEN v_next_month_start AND v_next_month_end;

        RETURN CASE WHEN v_holiday_count > 0 THEN 1 ELSE 0 END;
    END fn_is_restricted;

    FUNCTION fn_order_exists(
        p_order_id VARCHAR2
    ) RETURN NUMBER IS
        v_count NUMBER;
    BEGIN
        SELECT COUNT(*)
        INTO v_count
        FROM orders
        WHERE order_id = p_order_id;

        RETURN CASE WHEN v_count > 0 THEN 1 ELSE 0 END;
    END fn_order_exists;

    PROCEDURE log_attempt(
        p_table_name VARCHAR2,
        p_operation VARCHAR2,
        p_result VARCHAR2,
        p_details VARCHAR2
    ) IS
        PRAGMA AUTONOMOUS_TRANSACTION;
        v_run_id VARCHAR2(80);
    BEGIN
        v_run_id := SYS_CONTEXT('PHASE6_TEST_CTX', 'RUN_ID');

        INSERT INTO phase6_audit_log (
            user_name,
            table_name,
            operation,
            result,
            details,
            session_id
        ) VALUES (
            USER,
            p_table_name,
            p_operation,
            p_result,
            CASE
                WHEN v_run_id IS NOT NULL
                THEN 'RUN_ID=' || v_run_id || '; ' || p_details
                ELSE p_details
            END,
            SYS_CONTEXT('USERENV', 'SID')
        );

        COMMIT;
    END log_attempt;

    PROCEDURE enforce_action(
        p_table_name VARCHAR2,
        p_operation VARCHAR2
    ) IS
        v_restricted NUMBER;
        v_reason VARCHAR2(200);
    BEGIN
        v_restricted := fn_is_restricted();

        IF v_restricted = 1 THEN
            v_reason :=
                'Operation denied: employees cannot perform DML on weekdays '
                || 'or on a public holiday in the upcoming month.';

            log_attempt(
                p_table_name,
                p_operation,
                'DENIED',
                v_reason
            );

            RAISE_APPLICATION_ERROR(-20060, v_reason);
        END IF;

        log_attempt(
            p_table_name,
            p_operation,
            'ALLOWED',
            'Operation allowed because the effective date is a weekend '
            || 'and is not a configured upcoming-month holiday.'
        );
    END enforce_action;
END phase6_security_pkg;
/

GRANT EXECUTE ON phase6_security_pkg TO phase6_employee_role;
GRANT EXECUTE ON phase6_test_pkg TO phase6_employee_role;
