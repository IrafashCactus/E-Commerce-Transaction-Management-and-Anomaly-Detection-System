-- Name: IRAFASHA Schadrack
-- Student ID: 20251SEN246
-- Group: B
-- Project: E-Commerce Transaction Management and Anomaly Detection System

CREATE OR REPLACE FUNCTION upcoming_month_holidays
RETURN SYS_REFCURSOR IS
    v_cursor SYS_REFCURSOR;
    v_first_day DATE;
    v_last_day DATE;
BEGIN
    -- ADD_MONTHS handles December-to-January rollover. LAST_DAY handles
    -- 28/29/30/31-day month ends.
    v_first_day := TRUNC(ADD_MONTHS(pkg_clock.today, 1), 'MM');
    v_last_day := LAST_DAY(ADD_MONTHS(pkg_clock.today, 1));

    OPEN v_cursor FOR
        SELECT holiday_date, holiday_name, recurring_yearly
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
