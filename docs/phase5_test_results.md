# Local verification record

**Run date:** 2026-12-11  
**Oracle PDB:** `ECOM_PDB`  
**Environment:** local Oracle Database Free, SQL*Plus, and Python Streamlit AppTest

This record captures executable checks performed against the project scripts
and local database. `tests/run_tests.sql` must run in an empty disposable
schema; it is guarded against accidental execution on the populated source
schema.

| Area | Verification | Result |
|---|---|---|
| Source schema setup | Created a fresh `PHASE5_QA` schema and ran `database/setup/run_setup.sql`. | Passed; setup completed without compilation errors. |
| Phase V source package tests | Ran `tests/run_tests.sql` in `PHASE5_QA`. | Passed: anomaly detection, payment validation, order constraints, triggers, and scheduler. |
| Workflow package | Ran `tests/run_workflow_tests.sql` as `ORDER_OWNER`. | Passed: `IN`, `OUT`, and `IN OUT` routines, role denials, append-only checks, full workflow state machine, and `PKG_AUDIT.log_batch` bulk insert. |
| Phase VI date rules | Ran `tests/run_phase6_tests.sql` as `ORDER_OWNER`. | Passed: weekday insert/update/delete denied, weekend insert allowed, holiday insert denied; six audit rows added. |
| Phase VI trigger and audit security | Ran `tests/test_phase6_security.sql` as the PDB administrator. | Passed: allowed and denied DML audited; source data protected; injection payload treated literally. |
| Application account security | Ran `tests/test_workflow_security.sql` as `ORDER_APP`. | Passed: bind-variable lookup worked and direct source-table access was denied. |
| Unprivileged user | Created a temporary user without `APP_ROLE`, ran `tests/test_workflow_unprivileged_user.sql`, then removed the user. | Passed: package execution denied. |
| Analytic questions | Executed all five queries in `plsql/analytics/` against `ECOM_PDB`. | Passed; all returned results. |
| Workflow login | Streamlit AppTest connected to `ECOM_PDB` and loaded local ignored `innovation/.env`. | Passed for all four users: configured password accepted and incorrect password rejected. |
| Compose configuration | Ran `docker compose --env-file innovation/.env -f innovation/docker-compose.yml config --quiet`. | Passed. The Docker engine was unavailable in this environment, so the container itself was not started. |
| SQL Trace/TKPROF evidence | Reviewed the existing allowed/denied transaction trace outputs and comparison files in `trace/`. | Evidence files are present. This verification did not recapture traces. |
| Presentation | Checked the submitted PowerPoint file. | 10 slides. |

The Phase VI PDF report and screenshots are included under `docs/` and
`screenshots/`. The report identifies the PDB as `ECOM_PDB` and documents the
date-rule and audit evidence.

## Completion status

The repository implementation, documentation, presentation, and local
database/UI checks are complete. A live oral defense and any required email or
course-platform submission must still be completed by the student; this local
verification cannot establish that those external steps occurred.
