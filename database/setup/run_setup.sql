-- Creates the application schema objects in a new or empty Oracle schema.
-- PDB creation and application-user grants remain environment-specific.
@@02_create_tables.sql
@@03_create_constraints_indexes.sql
@@../../plsql/packages/anomaly_pkg_spec.sql
@@../../plsql/packages/anomaly_pkg_body.sql
@@../../plsql/triggers/trg_audit_payments.sql
@@../../plsql/triggers/trg_block_nonpos_payment.sql
@@../../plsql/triggers/scheduler_jobs.sql
