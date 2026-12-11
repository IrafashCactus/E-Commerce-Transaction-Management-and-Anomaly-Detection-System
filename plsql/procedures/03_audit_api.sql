-- Name: IRAFASHA Schadrack
-- Student ID: 20251SEN246
-- Group: B
-- Project: E-Commerce Transaction Management and Anomaly Detection System
-- Run after the holiday and audit schema extensions have been installed.

WHENEVER SQLERROR EXIT SQL.SQLCODE
@plsql/packages/pkg_audit.sql
