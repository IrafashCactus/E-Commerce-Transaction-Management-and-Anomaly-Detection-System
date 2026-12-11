-- Name: IRAFASHA Schadrack
-- Student ID: 20251SEN246
-- Group: B
-- Project: E-Commerce Transaction Management and Anomaly Detection System
-- Build order entry point for the WORKFLOW_PKG procedure API.

WHENEVER SQLERROR EXIT SQL.SQLCODE
@plsql/packages/workflow_pkg_spec.sql
@plsql/packages/workflow_pkg_body.sql
