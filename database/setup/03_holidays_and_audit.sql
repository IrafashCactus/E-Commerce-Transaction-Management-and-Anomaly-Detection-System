-- Name: IRAFASHA Schadrack
-- Student ID: 20251SEN246
-- Group: B
-- Project: E-Commerce Transaction Management and Anomaly Detection System

WHENEVER SQLERROR EXIT SQL.SQLCODE

DECLARE
    v_count NUMBER;
BEGIN
    SELECT COUNT(*)
    INTO v_count
    FROM user_tab_columns
    WHERE table_name = 'HOLIDAYS'
      AND column_name = 'COUNTRY_CODE';

    IF v_count = 0 THEN
        EXECUTE IMMEDIATE
            'ALTER TABLE holidays ADD (' ||
            'country_code VARCHAR2(3) DEFAULT ''RWA'' NOT NULL, ' ||
            'recurring_yearly CHAR(1) DEFAULT ''N'' NOT NULL, ' ||
            'created_by VARCHAR2(80) DEFAULT USER NOT NULL, ' ||
            'CONSTRAINT ck_holidays_recurring ' ||
            'CHECK (recurring_yearly IN (''Y'',''N'')))';
    END IF;

    SELECT COUNT(*)
    INTO v_count
    FROM user_tab_columns
    WHERE table_name = 'AUDIT_LOG'
      AND column_name = 'USERNAME';

    IF v_count = 0 THEN
        EXECUTE IMMEDIATE
            'ALTER TABLE audit_log ADD (' ||
            'username VARCHAR2(80), ' ||
            'holiday_name VARCHAR2(100), ' ||
            'session_user VARCHAR2(80), ' ||
            'machine VARCHAR2(256))';
    END IF;
END;
/

-- HOLIDAY_DATE is already indexed by the UNIQUE constraint.
DECLARE
    v_count NUMBER;
BEGIN
    SELECT COUNT(*)
    INTO v_count
    FROM user_indexes
    WHERE index_name = 'IDX_AUDIT_LOG_USERNAME';

    IF v_count = 0 THEN
        EXECUTE IMMEDIATE
            'CREATE INDEX idx_audit_log_username ' ||
            'ON audit_log (username, action_ts)';
    END IF;
END;
/

MERGE INTO holidays target
USING (
    SELECT holiday_date, holiday_name, recurring_yearly
    FROM (
        SELECT DATE '2026-01-01' AS holiday_date,
               'New Year' AS holiday_name,
               'Y' AS recurring_yearly
        FROM dual
        UNION ALL
        SELECT DATE '2026-02-01', 'National Heroes'' Day', 'Y' FROM dual
        UNION ALL
        SELECT DATE '2026-04-07', 'Genocide Memorial', 'Y' FROM dual
        UNION ALL
        SELECT DATE '2026-05-01', 'Labour Day', 'Y' FROM dual
        UNION ALL
        SELECT DATE '2026-07-01', 'Independence', 'Y' FROM dual
        UNION ALL
        SELECT DATE '2026-07-04', 'Liberation', 'Y' FROM dual
        UNION ALL
        SELECT DATE '2026-08-15', 'Assumption', 'Y' FROM dual
        UNION ALL
        SELECT DATE '2026-12-25', 'Christmas', 'Y' FROM dual
        UNION ALL
        SELECT DATE '2026-12-26', 'Boxing Day', 'Y' FROM dual
    )
) source
ON (target.holiday_date = source.holiday_date)
WHEN NOT MATCHED THEN
    INSERT (
        holiday_date,
        holiday_name,
        country_code,
        recurring_yearly,
        created_by
    ) VALUES (
        source.holiday_date,
        source.holiday_name,
        'RWA',
        source.recurring_yearly,
        USER
    );

MERGE INTO holidays target
USING (
    SELECT
        TRUNC(SYSDATE, 'MM') + 10 AS holiday_date,
        'Demo current-month holiday' AS holiday_name
    FROM dual
    UNION ALL
    SELECT
        TRUNC(SYSDATE, 'MM') + 18,
        'Demo current-month observance'
    FROM dual
    UNION ALL
    SELECT
        ADD_MONTHS(TRUNC(SYSDATE, 'MM'), 1) + 10,
        'Demo upcoming-month holiday'
    FROM dual
    UNION ALL
    SELECT
        ADD_MONTHS(TRUNC(SYSDATE, 'MM'), 1) + 18,
        'Demo upcoming-month observance'
    FROM dual
) source
ON (target.holiday_date = source.holiday_date)
WHEN NOT MATCHED THEN
    INSERT (
        holiday_date,
        holiday_name,
        country_code,
        recurring_yearly,
        created_by
    ) VALUES (
        source.holiday_date,
        source.holiday_name,
        'RWA',
        'N',
        USER
    );

CREATE OR REPLACE VIEW v_audit AS
SELECT
    audit_id,
    NVL(username, actor_username) AS username,
    action_ts,
    table_name,
    operation,
    result,
    holiday_name,
    NVL(session_user, USER) AS session_user,
    machine,
    details,
    session_id
FROM audit_log;

CREATE OR REPLACE VIEW v_case_status AS
SELECT *
FROM vw_workflow_case_summary;

CREATE OR REPLACE VIEW v_anomaly_history AS
SELECT *
FROM vw_workflow_anomalies;

CREATE OR REPLACE VIEW v_delivery AS
SELECT *
FROM vw_workflow_delivery;

CREATE OR REPLACE VIEW v_closeout AS
SELECT *
FROM vw_workflow_closeout;

GRANT SELECT ON v_audit TO APP_ROLE;
GRANT SELECT ON v_case_status TO APP_ROLE;
GRANT SELECT ON v_anomaly_history TO APP_ROLE;
GRANT SELECT ON v_delivery TO APP_ROLE;
GRANT SELECT ON v_closeout TO APP_ROLE;

CREATE OR REPLACE SYNONYM ORDER_APP.v_audit
FOR ORDER_OWNER.v_audit;
CREATE OR REPLACE SYNONYM ORDER_APP.v_case_status
FOR ORDER_OWNER.v_case_status;
CREATE OR REPLACE SYNONYM ORDER_APP.v_anomaly_history
FOR ORDER_OWNER.v_anomaly_history;
CREATE OR REPLACE SYNONYM ORDER_APP.v_delivery
FOR ORDER_OWNER.v_delivery;
CREATE OR REPLACE SYNONYM ORDER_APP.v_closeout
FOR ORDER_OWNER.v_closeout;
