-- Name: IRAFASHA Schadrack
-- Student ID: 20251SEN246
-- Group: B
-- Project: E-Commerce Transaction Management and Anomaly Detection System

CREATE OR REPLACE FUNCTION f_can_modify
RETURN BOOLEAN IS
    v_day_name VARCHAR2(3);
BEGIN
    v_day_name := TO_CHAR(
        pkg_clock.today,
        'DY',
        'NLS_DATE_LANGUAGE=ENGLISH'
    );

    IF v_day_name IN ('SAT', 'SUN') THEN
        RETURN TRUE;
    END IF;

    RETURN NOT f_is_holiday_or_weekend(pkg_clock.today);
END f_can_modify;
/
