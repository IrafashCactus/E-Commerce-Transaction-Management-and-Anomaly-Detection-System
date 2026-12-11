-- Name: IRAFASHA Schadrack
-- Student ID: 20251SEN246
-- Group: B
-- Project: E-Commerce Transaction Management and Anomaly Detection System

CREATE OR REPLACE FUNCTION f_can_modify
RETURN BOOLEAN IS
    v_date DATE := TRUNC(pkg_clock.today);
    v_day_name VARCHAR2(3);
    v_next_month_start DATE;
    v_next_month_end DATE;
    v_holiday_count NUMBER;
BEGIN
    v_day_name := TO_CHAR(
        v_date,
        'DY',
        'NLS_DATE_LANGUAGE=ENGLISH'
    );

    IF v_day_name NOT IN ('SAT', 'SUN') THEN
        RETURN FALSE;
    END IF;

    v_next_month_start := ADD_MONTHS(TRUNC(SYSDATE, 'MM'), 1);
    v_next_month_end := LAST_DAY(v_next_month_start);

    SELECT COUNT(*)
    INTO v_holiday_count
    FROM holidays
    WHERE v_date BETWEEN v_next_month_start AND v_next_month_end
      AND (
          (recurring_yearly = 'N' AND holiday_date = v_date)
          OR (
              recurring_yearly = 'Y'
              AND TO_CHAR(holiday_date, 'MMDD') = TO_CHAR(v_date, 'MMDD')
          )
      );

    RETURN v_holiday_count = 0;
END f_can_modify;
/
