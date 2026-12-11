-- Name: IRAFASHA Schadrack
-- Student ID: 20251SEN246
-- Group: B
-- Project: E-Commerce Transaction Management and Anomaly Detection System

WHENEVER SQLERROR EXIT SQL.SQLCODE

DECLARE
    v_type_count NUMBER;
BEGIN
    SELECT COUNT(*) INTO v_type_count
    FROM all_types
    WHERE owner = SYS_CONTEXT('USERENV', 'CURRENT_SCHEMA')
      AND type_name = 'PHASE6_ATTEMPT';

    IF v_type_count = 0 THEN
        EXECUTE IMMEDIATE
            'CREATE TYPE phase6_attempt AS OBJECT (' ||
            'username VARCHAR2(80), ' ||
            'table_name VARCHAR2(128), ' ||
            'operation VARCHAR2(30), ' ||
            'result VARCHAR2(10), ' ||
            'holiday_name VARCHAR2(100), ' ||
            'details VARCHAR2(500))';
    END IF;

    SELECT COUNT(*) INTO v_type_count
    FROM all_types
    WHERE owner = SYS_CONTEXT('USERENV', 'CURRENT_SCHEMA')
      AND type_name = 'PHASE6_ATTEMPTS';

    IF v_type_count = 0 THEN
        EXECUTE IMMEDIATE
            'CREATE TYPE phase6_attempts AS TABLE OF phase6_attempt';
    END IF;
END;
/

CREATE OR REPLACE PACKAGE pkg_audit AS
    PROCEDURE log_attempt(
        p_username VARCHAR2,
        p_table_name VARCHAR2,
        p_operation VARCHAR2,
        p_result VARCHAR2,
        p_details VARCHAR2
    );

    PROCEDURE log_batch(
        p_attempts phase6_attempts
    );

    FUNCTION holiday_name_for_date(
        p_date DATE
    ) RETURN VARCHAR2;
END pkg_audit;
/

CREATE OR REPLACE PACKAGE BODY pkg_audit AS
    FUNCTION holiday_name_for_date(
        p_date DATE
    ) RETURN VARCHAR2 IS
        v_name VARCHAR2(100);
    BEGIN
        SELECT MAX(holiday_name)
        INTO v_name
        FROM holidays
        WHERE (
            recurring_yearly = 'N'
            AND holiday_date = TRUNC(p_date)
        )
           OR (
            recurring_yearly = 'Y'
            AND TO_CHAR(holiday_date, 'MMDD') =
                TO_CHAR(TRUNC(p_date), 'MMDD')
        );
        RETURN v_name;
    END holiday_name_for_date;

    PROCEDURE log_attempt(
        p_username VARCHAR2,
        p_table_name VARCHAR2,
        p_operation VARCHAR2,
        p_result VARCHAR2,
        p_details VARCHAR2
    ) IS
        PRAGMA AUTONOMOUS_TRANSACTION;
    BEGIN
        INSERT INTO audit_log (
            actor_username,
            username,
            action_ts,
            table_name,
            operation,
            result,
            holiday_name,
            session_user,
            machine,
            details,
            session_id
        ) VALUES (
            p_username,
            p_username,
            SYSTIMESTAMP,
            p_table_name,
            p_operation,
            p_result,
            holiday_name_for_date(pkg_clock.today),
            SYS_CONTEXT('USERENV', 'SESSION_USER'),
            SYS_CONTEXT('USERENV', 'HOST'),
            p_details,
            SYS_CONTEXT('USERENV', 'SID')
        );
        COMMIT;
    END log_attempt;

    PROCEDURE log_batch(
        p_attempts phase6_attempts
    ) IS
        PRAGMA AUTONOMOUS_TRANSACTION;
    BEGIN
        IF p_attempts IS NULL OR p_attempts.COUNT = 0 THEN
            RETURN;
        END IF;

        FORALL i IN 1 .. p_attempts.COUNT
            INSERT INTO audit_log (
                actor_username,
                username,
                action_ts,
                table_name,
                operation,
                result,
                holiday_name,
                session_user,
                machine,
                details,
                session_id
            ) VALUES (
                p_attempts(i).username,
                p_attempts(i).username,
                SYSTIMESTAMP,
                p_attempts(i).table_name,
                p_attempts(i).operation,
                p_attempts(i).result,
                p_attempts(i).holiday_name,
                SYS_CONTEXT('USERENV', 'SESSION_USER'),
                SYS_CONTEXT('USERENV', 'HOST'),
                p_attempts(i).details,
                SYS_CONTEXT('USERENV', 'SID')
            );

        COMMIT;
    END log_batch;
END pkg_audit;
/
