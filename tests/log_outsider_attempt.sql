-- Name: IRAFASHA Schadrack
-- Student ID: 20251SEN246
-- Group: B
-- Project: E-Commerce Transaction Management and Anomaly Detection System

WHENEVER SQLERROR EXIT SQL.SQLCODE

BEGIN
    pkg_audit.log_attempt(
        'OUTSIDER',
        'WORKFLOW_PKG',
        'EXECUTE',
        'DENIED',
        'Unprivileged user attempted workflow package execution.'
    );

    pkg_audit.log_attempt(
        'OUTSIDER',
        'V_CASE_STATUS',
        'SELECT',
        'DENIED',
        'Unprivileged user attempted to select workflow status.'
    );

    pkg_audit.log_attempt(
        'OUTSIDER',
        'WORKFLOW_CASE',
        'INSERT',
        'DENIED',
        'Unprivileged user attempted a direct workflow insert.'
    );
END;
/
