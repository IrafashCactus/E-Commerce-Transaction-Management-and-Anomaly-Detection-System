-- Name: IRAFASHA Schadrack
-- Student ID: 20251SEN246
-- Group: B
-- Project: E-Commerce Transaction Management and Anomaly Detection System

-- Schedule anomaly detection nightly at 02:00.
BEGIN
    BEGIN
        DBMS_SCHEDULER.drop_job('JOB_NIGHTLY_ANOMALY', force => TRUE);
    EXCEPTION WHEN OTHERS THEN NULL;
    END;

    DBMS_SCHEDULER.create_job (
        job_name        => 'JOB_NIGHTLY_ANOMALY',
        job_type        => 'PLSQL_BLOCK',
        job_action      => 'BEGIN anomaly_pkg.run_all_detections; END;',
        start_date      => SYSTIMESTAMP,
        repeat_interval => 'FREQ=DAILY;BYHOUR=2;BYMINUTE=0',
        enabled         => TRUE
    );
END;
/
