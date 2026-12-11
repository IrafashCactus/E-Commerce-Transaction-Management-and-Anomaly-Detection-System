-- Name: IRAFASHA Schadrack
-- Student ID: 20251SEN246
-- Group: B
-- Project: E-Commerce Transaction Management and Anomaly Detection System

-- Verifies scheduler configuration in the application schema.
SET SERVEROUTPUT ON;

DECLARE
    v_count NUMBER;
BEGIN
    SELECT COUNT(*)
    INTO v_count
    FROM user_scheduler_jobs
    WHERE job_name = 'JOB_NIGHTLY_ANOMALY'
      AND enabled = 'TRUE'
      AND repeat_interval = 'FREQ=DAILY;BYHOUR=2;BYMINUTE=0';

    IF v_count <> 1 THEN
        RAISE_APPLICATION_ERROR(
            -20060,
            'Nightly anomaly scheduler job is missing or misconfigured'
        );
    END IF;

    DBMS_OUTPUT.PUT_LINE('Scheduler tests passed.');
END;
/
