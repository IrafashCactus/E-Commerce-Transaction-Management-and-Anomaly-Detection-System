-- Name: IRAFASHA Schadrack
-- Student ID: 20251SEN246
-- Group: B
-- Project: E-Commerce Transaction Management and Anomaly Detection System

WHENEVER SQLERROR EXIT SQL.SQLCODE

@@06_phase6_schema.sql
@plsql/triggers/phase6_test_context_pkg.sql
@plsql/triggers/phase6_security_pkg.sql
@plsql/triggers/trg_phase6_simple_dml.sql
@plsql/triggers/trg_phase6_compound_dml.sql
