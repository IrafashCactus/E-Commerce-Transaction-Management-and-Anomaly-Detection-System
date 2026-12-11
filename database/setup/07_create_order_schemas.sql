-- Name: IRAFASHA Schadrack
-- Student ID: 20251SEN246
-- Group: B
-- Project: E-Commerce Transaction Management and Anomaly Detection System

WHENEVER SQLERROR EXIT SQL.SQLCODE
SET SERVEROUTPUT ON;

DECLARE
    PROCEDURE create_user_if_missing(
        p_username IN VARCHAR2,
        p_password IN VARCHAR2
    ) IS
        v_count NUMBER;
    BEGIN
        SELECT COUNT(*)
        INTO v_count
        FROM dba_users
        WHERE username = UPPER(p_username);

        IF v_count = 0 THEN
            EXECUTE IMMEDIATE
                'CREATE USER ' || p_username ||
                ' IDENTIFIED BY "' || p_password ||
                '" DEFAULT TABLESPACE USERS TEMPORARY TABLESPACE TEMP ' ||
                'QUOTA UNLIMITED ON USERS';
        END IF;
    END;
BEGIN
    create_user_if_missing('ORDER_OWNER', '&1');
    create_user_if_missing('ORDER_APP', '&2');
END;
/

GRANT CREATE SESSION,
      CREATE TABLE,
      CREATE VIEW,
      CREATE SEQUENCE,
      CREATE PROCEDURE,
      CREATE TYPE,
      CREATE TRIGGER,
      CREATE SYNONYM,
      CREATE ANY SYNONYM,
      CREATE ROLE,
      CREATE ANY CONTEXT
TO ORDER_OWNER;

GRANT CREATE SESSION TO ORDER_APP;

GRANT SELECT ON orders TO ORDER_OWNER;
GRANT SELECT ON order_items TO ORDER_OWNER;
GRANT SELECT ON payments TO ORDER_OWNER;
GRANT SELECT ON reviews TO ORDER_OWNER;
GRANT SELECT ON products TO ORDER_OWNER;
GRANT SELECT ON product_categories TO ORDER_OWNER;
GRANT SELECT ON sellers TO ORDER_OWNER;
GRANT SELECT ON customers TO ORDER_OWNER;
GRANT SELECT ON anomaly_flags TO ORDER_OWNER;
GRANT SELECT ON v_$session TO ORDER_OWNER;
GRANT SELECT ON v_$process TO ORDER_OWNER;
