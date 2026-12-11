-- Name: IRAFASHA Schadrack
-- Student ID: 20251SEN246
-- Group: B
-- Project: E-Commerce Transaction Management and Anomaly Detection System

CREATE OR REPLACE FUNCTION f_is_holiday_or_weekend(
    p_date DATE DEFAULT NULL
) RETURN BOOLEAN IS
    v_date DATE;
    v_day_name VARCHAR2(3);
    v_holiday_count NUMBER;
BEGIN
    v_date := TRUNC(NVL(p_date, pkg_clock.today));
    v_day_name := TO_CHAR(
        v_date,
        'DY',
        'NLS_DATE_LANGUAGE=ENGLISH'
    );

    IF v_day_name IN ('SAT', 'SUN') THEN
        RETURN TRUE;
    END IF;

    SELECT COUNT(*)
    INTO v_holiday_count
    FROM holidays
    WHERE (
        recurring_yearly = 'N'
        AND holiday_date = v_date
    )
       OR (
        recurring_yearly = 'Y'
        AND TO_CHAR(holiday_date, 'MMDD') = TO_CHAR(v_date, 'MMDD')
    );

    RETURN v_holiday_count > 0;
END f_is_holiday_or_weekend;
/
