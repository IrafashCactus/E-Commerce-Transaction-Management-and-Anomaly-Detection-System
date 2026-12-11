-- Name: IRAFASHA Schadrack
-- Student ID: 20251SEN246
-- Group: B
-- Project: E-Commerce Transaction Management and Anomaly Detection System

-- Production uses SYSDATE. The override is test-only and is reset after tests.
CREATE OR REPLACE PACKAGE pkg_clock AS
    FUNCTION today RETURN DATE;

    PROCEDURE set_fake_date(
        p_date DATE
    );

    PROCEDURE reset_fake_date;
END pkg_clock;
/

CREATE OR REPLACE PACKAGE BODY pkg_clock AS
    FUNCTION today RETURN DATE IS
        v_context_date VARCHAR2(8);
    BEGIN
        v_context_date := SYS_CONTEXT('PHASE6_OWNER_CTX', 'TEST_DATE');

        IF v_context_date IS NULL THEN
            RETURN SYSDATE;
        END IF;

        RETURN TO_DATE(v_context_date, 'YYYYMMDD');
    END today;

    PROCEDURE set_fake_date(
        p_date DATE
    ) IS
    BEGIN
        phase6_owner_test_context_pkg.set_test_context(
            p_date,
            NVL(
                SYS_CONTEXT('PHASE6_OWNER_CTX', 'RUN_ID'),
                'PKG_CLOCK_TEST'
            )
        );
    END set_fake_date;

    PROCEDURE reset_fake_date IS
    BEGIN
        phase6_owner_test_context_pkg.reset_test_context;
    END reset_fake_date;
END pkg_clock;
/
