-- Name: IRAFASHA Schadrack
-- Student ID: 20251SEN246
-- Group: B
-- Project: E-Commerce Transaction Management and Anomaly Detection System

WHENEVER SQLERROR EXIT SQL.SQLCODE
SET SERVEROUTPUT ON;

DECLARE
    v_count NUMBER;
    v_denied BOOLEAN := FALSE;
BEGIN
    SELECT COUNT(*)
    INTO v_count
    FROM irafasha.phase6_protected_records;

    DBMS_OUTPUT.PUT_LINE(
        'Read-only user SELECT: ALLOWED (' || v_count || ' rows)'
    );

    BEGIN
        EXECUTE IMMEDIATE
            'INSERT INTO irafasha.phase6_protected_records (record_value) ' ||
            'VALUES (:1)'
            USING 'UNAUTHORIZED INSERT';
    EXCEPTION
        WHEN OTHERS THEN
            IF SQLCODE IN (-1031, -41900) THEN
                v_denied := TRUE;
            ELSE
                RAISE;
            END IF;
    END;

    IF NOT v_denied THEN
        RAISE_APPLICATION_ERROR(
            -20064,
            'Read-only user was able to insert'
        );
    END IF;

    DBMS_OUTPUT.PUT_LINE(
        'Read-only user INSERT: DENIED (insufficient privilege)'
    );
END;
/
