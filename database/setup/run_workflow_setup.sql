-- Name: IRAFASHA Schadrack
-- Student ID: 20251SEN246
-- Group: B
-- Project: E-Commerce Transaction Management and Anomaly Detection System

WHENEVER SQLERROR EXIT SQL.SQLCODE

@database/setup/08_workflow_schema.sql
@database/setup/11_workflow_views.sql
@plsql/triggers/wf_append_only_triggers.sql
@database/setup/10_workflow_seed.sql
@plsql/packages/workflow_pkg_spec.sql
@plsql/packages/workflow_pkg_body.sql
@plsql/triggers/phase6_owner_test_context_pkg.sql
@plsql/triggers/phase6_owner_security_pkg.sql
@plsql/triggers/trg_phase6_owner_simple_dml.sql
@plsql/triggers/trg_phase6_owner_compound_dml.sql
@database/setup/09_workflow_security.sql
