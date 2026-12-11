-- Name: IRAFASHA Schadrack
-- Student ID: 20251SEN246
-- Group: B
-- Project: E-Commerce Transaction Management and Anomaly Detection System

BEGIN
    FOR table_name IN (
        SELECT table_name
        FROM user_tables
        WHERE table_name IN (
            'PHASE6_SECONDARY_RECORDS',
            'PHASE6_PROTECTED_RECORDS',
            'PHASE6_AUDIT_LOG',
            'PHASE6_HOLIDAYS'
        )
    ) LOOP
        EXECUTE IMMEDIATE
            'DROP TABLE ' || table_name.table_name || ' CASCADE CONSTRAINTS';
    END LOOP;
END;
/

CREATE TABLE phase6_holidays (
    holiday_date DATE PRIMARY KEY,
    holiday_name VARCHAR2(100) NOT NULL,
    created_at TIMESTAMP DEFAULT SYSTIMESTAMP NOT NULL
);

CREATE TABLE phase6_audit_log (
    audit_id NUMBER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    user_name VARCHAR2(128) NOT NULL,
    action_ts TIMESTAMP DEFAULT SYSTIMESTAMP NOT NULL,
    table_name VARCHAR2(128) NOT NULL,
    operation VARCHAR2(10) NOT NULL,
    result VARCHAR2(10) NOT NULL,
    details VARCHAR2(500),
    session_id NUMBER
);

CREATE TABLE phase6_protected_records (
    record_id NUMBER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    record_value VARCHAR2(100) NOT NULL,
    created_by VARCHAR2(128) DEFAULT USER NOT NULL,
    created_at TIMESTAMP DEFAULT SYSTIMESTAMP NOT NULL
);

CREATE TABLE phase6_secondary_records (
    record_id NUMBER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    record_value VARCHAR2(100) NOT NULL,
    created_by VARCHAR2(128) DEFAULT USER NOT NULL,
    created_at TIMESTAMP DEFAULT SYSTIMESTAMP NOT NULL
);

CREATE INDEX idx_phase6_audit_result
    ON phase6_audit_log (result, action_ts);

CREATE INDEX idx_phase6_audit_table
    ON phase6_audit_log (table_name, operation);

BEGIN
    BEGIN
        EXECUTE IMMEDIATE 'CREATE ROLE phase6_employee_role';
    EXCEPTION
        WHEN OTHERS THEN
            IF SQLCODE != -1921 THEN
                RAISE;
            END IF;
    END;

    BEGIN
        EXECUTE IMMEDIATE 'CREATE ROLE phase6_auditor_role';
    EXCEPTION
        WHEN OTHERS THEN
            IF SQLCODE != -1921 THEN
                RAISE;
            END IF;
    END;

    BEGIN
        EXECUTE IMMEDIATE 'CREATE ROLE phase6_readonly_role';
    EXCEPTION
        WHEN OTHERS THEN
            IF SQLCODE != -1921 THEN
                RAISE;
            END IF;
    END;
END;
/

GRANT SELECT ON phase6_holidays TO phase6_employee_role;
GRANT SELECT ON phase6_audit_log TO phase6_employee_role;
GRANT SELECT, INSERT, UPDATE, DELETE ON phase6_protected_records
    TO phase6_employee_role;
GRANT SELECT, INSERT, UPDATE, DELETE ON phase6_secondary_records
    TO phase6_employee_role;

GRANT SELECT ON phase6_holidays TO phase6_auditor_role;
GRANT SELECT ON phase6_audit_log TO phase6_auditor_role;

GRANT SELECT ON phase6_holidays TO phase6_readonly_role;
GRANT SELECT ON phase6_audit_log TO phase6_readonly_role;
GRANT SELECT ON phase6_protected_records TO phase6_readonly_role;
GRANT SELECT ON phase6_secondary_records TO phase6_readonly_role;

GRANT phase6_employee_role TO irafasha;
GRANT phase6_auditor_role TO irafasha;
