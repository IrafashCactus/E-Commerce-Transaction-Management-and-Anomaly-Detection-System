-- Name: IRAFASHA Schadrack
-- Student ID: 20251SEN246
-- Group: B
-- Project: E-Commerce Transaction Management and Anomaly Detection System

-- Creates the application schema objects in a new or empty Oracle schema.
-- PDB creation and application-user grants remain environment-specific.
@database/setup/02_create_tables.sql
@database/setup/03_create_constraints_indexes.sql
@plsql/procedures/02_anomaly_api.sql
@plsql/triggers/trg_audit_payments.sql
@plsql/triggers/trg_block_nonpos_payment.sql
@plsql/triggers/scheduler_jobs.sql
