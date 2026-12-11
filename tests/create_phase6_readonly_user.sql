-- Name: IRAFASHA Schadrack
-- Student ID: 20251SEN246
-- Group: B
-- Project: E-Commerce Transaction Management and Anomaly Detection System

WHENEVER SQLERROR EXIT SQL.SQLCODE
SET ECHO OFF
SET VERIFY OFF

BEGIN
    EXECUTE IMMEDIATE 'DROP USER phase6_readonly_user CASCADE';
EXCEPTION
    WHEN OTHERS THEN
        IF SQLCODE != -1918 THEN
            RAISE;
        END IF;
END;
/

CREATE USER phase6_readonly_user
IDENTIFIED BY "&1"
ACCOUNT UNLOCK;

GRANT CREATE SESSION TO phase6_readonly_user;
GRANT phase6_readonly_role TO phase6_readonly_user;
