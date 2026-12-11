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
        AND TO_CHAR(holiday_date, 'MMDD') =
            TO_CHAR(v_date, 'MMDD')
    );

    RETURN v_holiday_count > 0;
END f_is_holiday_or_weekend;
/

CREATE OR REPLACE FUNCTION upcoming_month_holidays
RETURN SYS_REFCURSOR IS
    v_cursor SYS_REFCURSOR;
    v_first_day DATE;
    v_last_day DATE;
BEGIN
    -- ADD_MONTHS handles December-to-January rollover. LAST_DAY handles
    -- 28/29/30/31-day month ends.
    v_first_day := TRUNC(
        ADD_MONTHS(pkg_clock.today, 1),
        'MM'
    );
    v_last_day := LAST_DAY(
        ADD_MONTHS(pkg_clock.today, 1)
    );

    OPEN v_cursor FOR
        SELECT
            holiday_date,
            holiday_name,
            recurring_yearly
        FROM holidays
        WHERE (
            recurring_yearly = 'N'
            AND holiday_date BETWEEN v_first_day AND v_last_day
        )
           OR (
            recurring_yearly = 'Y'
             AND EXTRACT(MONTH FROM holiday_date) =
                 EXTRACT(MONTH FROM v_first_day)
             AND EXTRACT(DAY FROM holiday_date) BETWEEN
                 EXTRACT(DAY FROM v_first_day)
                 AND EXTRACT(DAY FROM v_last_day)
        )
        ORDER BY holiday_date;

    RETURN v_cursor;
END upcoming_month_holidays;
/
