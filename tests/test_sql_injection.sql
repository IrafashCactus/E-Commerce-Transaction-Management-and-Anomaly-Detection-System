-- Name: IRAFASHA Schadrack
-- Student ID: 20251SEN246
-- Group: B
-- Project: E-Commerce Transaction Management and Anomaly Detection System

WHENEVER SQLERROR EXIT SQL.SQLCODE
SET SERVEROUTPUT ON;

VAR payload VARCHAR2(100)
EXEC :payload := ''' OR 1=1 --'

DECLARE
    v_match NUMBER;
BEGIN
    SELECT workflow_pkg.fn_order_exists(:payload)
    INTO v_match
    FROM dual;

    IF v_match != 0 THEN
        RAISE_APPLICATION_ERROR(
            -20120,
            'SQL injection payload matched an order'
        );
    END IF;

    DBMS_OUTPUT.PUT_LINE(
        'SQL injection payload: no rows matched'
    );
END;
/
