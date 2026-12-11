-- Name: IRAFASHA Schadrack
-- Student ID: 20251SEN246
-- Group: B
-- Project: E-Commerce Transaction Management and Anomaly Detection System

WHENEVER SQLERROR EXIT SQL.SQLCODE

-- Run against a disposable application schema after database setup.
@tests/test_anomaly_detection.sql
@tests/test_payment_validation.sql
@tests/test_order_processing.sql
@tests/test_triggers.sql
@tests/test_scheduler.sql
