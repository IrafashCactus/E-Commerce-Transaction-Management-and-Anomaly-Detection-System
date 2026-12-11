-- Name: IRAFASHA Schadrack
-- Student ID: 20251SEN246
-- Group: B
-- Project: E-Commerce Transaction Management and Anomaly Detection System

CREATE OR REPLACE PACKAGE phase6_test_pkg AS
    PROCEDURE set_test_context(
        p_test_date DATE,
        p_run_id VARCHAR2
    );

    PROCEDURE reset_test_context;
END phase6_test_pkg;
/

CREATE OR REPLACE PACKAGE BODY phase6_test_pkg AS
    PROCEDURE set_test_context(
        p_test_date DATE,
        p_run_id VARCHAR2
    ) IS
    BEGIN
        DBMS_SESSION.SET_CONTEXT(
            'PHASE6_TEST_CTX',
            'TEST_DATE',
            TO_CHAR(p_test_date, 'YYYYMMDD')
        );
        DBMS_SESSION.SET_CONTEXT(
            'PHASE6_TEST_CTX',
            'RUN_ID',
            SUBSTR(p_run_id, 1, 80)
        );
    END set_test_context;

    PROCEDURE reset_test_context IS
    BEGIN
        DBMS_SESSION.CLEAR_CONTEXT('PHASE6_TEST_CTX');
    END reset_test_context;
END phase6_test_pkg;
/

BEGIN
    BEGIN
        EXECUTE IMMEDIATE
            'CREATE CONTEXT phase6_test_ctx USING phase6_test_pkg';
    EXCEPTION
        WHEN OTHERS THEN
            IF SQLCODE != -955 THEN
                RAISE;
            END IF;
    END;
END;
/
