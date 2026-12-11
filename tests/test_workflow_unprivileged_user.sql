-- Name: IRAFASHA Schadrack
-- Student ID: 20251SEN246
-- Group: B
-- Project: E-Commerce Transaction Management and Anomaly Detection System

WHENEVER SQLERROR EXIT SQL.SQLCODE
SET SERVEROUTPUT ON;

DECLARE
    v_denied BOOLEAN := FALSE;
BEGIN
    BEGIN
        EXECUTE IMMEDIATE
            'SELECT order_owner.workflow_pkg.fn_order_exists(:1) FROM dual'
            USING 'TEST';
    EXCEPTION
        WHEN OTHERS THEN
            IF SQLCODE IN (-1031, -00942, -00904) THEN
                v_denied := TRUE;
            ELSE
                RAISE;
            END IF;
    END;

    IF NOT v_denied THEN
        RAISE_APPLICATION_ERROR(
            -20098,
            'Unprivileged user executed workflow_pkg'
        );
    END IF;

    DBMS_OUTPUT.PUT_LINE(
        'Unprivileged package execution: DENIED'
    );
END;
/
