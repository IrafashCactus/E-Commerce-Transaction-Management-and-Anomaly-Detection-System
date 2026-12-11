-- Name: IRAFASHA Schadrack
-- Student ID: 20251SEN246
-- Group: B
-- Project: E-Commerce Transaction Management and Anomaly Detection System

WHENEVER SQLERROR CONTINUE
SET SERVEROUTPUT ON;

BEGIN
    workflow_pkg.run_validation('SYSTEM', 1);
EXCEPTION
    WHEN OTHERS THEN
        DBMS_OUTPUT.PUT_LINE(
            'WORKFLOW_PKG: ' || SQLERRM
        );
END;
/

SELECT *
FROM v_case_status;

INSERT INTO workflow_case (
    case_reference,
    source_order_id,
    created_by
) VALUES (
    'OUTSIDER_TEST',
    'NO_ORDER',
    'OUTSIDER'
);
