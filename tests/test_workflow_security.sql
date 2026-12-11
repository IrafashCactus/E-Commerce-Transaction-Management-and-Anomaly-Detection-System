-- Name: IRAFASHA Schadrack
-- Student ID: 20251SEN246
-- Group: B
-- Project: E-Commerce Transaction Management and Anomaly Detection System

WHENEVER SQLERROR EXIT SQL.SQLCODE
SET SERVEROUTPUT ON;

DECLARE
    v_result NUMBER;
    v_denied BOOLEAN := FALSE;
BEGIN
    v_result := workflow_pkg.fn_order_exists(
        ''' OR 1=1--'
    );

    IF v_result != 0 THEN
        RAISE_APPLICATION_ERROR(
            -20096,
            'SQL injection payload matched an order'
        );
    END IF;

    DBMS_OUTPUT.PUT_LINE(
        'Bind-variable order lookup: SAFE'
    );

    BEGIN
        EXECUTE IMMEDIATE
            'SELECT COUNT(*) FROM orders'
            INTO v_result;
    EXCEPTION
        WHEN OTHERS THEN
            IF SQLCODE IN (-1031, -00942) THEN
                v_denied := TRUE;
            ELSE
                RAISE;
            END IF;
    END;

    IF NOT v_denied THEN
        RAISE_APPLICATION_ERROR(
            -20097,
            'ORDER_APP has direct source-table access'
        );
    END IF;

    DBMS_OUTPUT.PUT_LINE(
        'ORDER_APP direct table access: DENIED'
    );
END;
/
