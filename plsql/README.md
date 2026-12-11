# Phase V: PL/SQL design and test notes

## Business rules and object design

Business rules stay in Oracle so workflow state checks, role authorization,
anomaly recording, and audit writes execute with the data in one transaction.
The Streamlit application calls the package API and uses bind variables for
external values. `ANOMALY_PKG` owns anomaly calculations and detection;
`WORKFLOW_PKG` owns workflow actions and transitions; `PKG_AUDIT` owns audit
writes and holiday lookups; `PKG_CLOCK` supplies the testable date.

| Procedure / function | Purpose and parameters | Test coverage |
|---|---|---|
| `ANOMALY_PKG.record_anomaly` | Appends a finding; order, rule, severity and details are inputs. | `tests/test_anomaly_detection.sql` |
| `ANOMALY_PKG.update_anomaly_status` | Updates the investigation status using flag ID and status inputs. | `tests/test_anomaly_detection.sql` |
| `ANOMALY_PKG.run_all_detections` | Runs the configured rule checks over source orders. | `tests/test_anomaly_detection.sql` |
| `WORKFLOW_PKG.start_case` | Creates a case and snapshot for an existing order. | `tests/test_workflow_state_machine.sql` |
| `WORKFLOW_PKG.run_validation` | Validates a case and records anomaly findings. | `tests/test_workflow_state_machine.sql` |
| `WORKFLOW_PKG.resolve_anomaly` | Records a reviewer resolution. | `tests/test_workflow_state_machine.sql` |
| `WORKFLOW_PKG.review_decision` | Approves, rejects or escalates a case. | `tests/test_workflow_state_machine.sql` |
| `WORKFLOW_PKG.delivery_execute` | Records delivery execution. | `tests/test_workflow_state_machine.sql` |
| `WORKFLOW_PKG.manager_closeout` | Records final manager close-out. | `tests/test_workflow_state_machine.sql` |
| `WORKFLOW_PKG.get_source_orders` | Returns the clerk's candidate orders through an `OUT SYS_REFCURSOR`. | `innovation/pages/9_Workflow.py` and workflow test setup |
| `WORKFLOW_PKG.normalize_case_details` | Normalizes and returns case text through an `IN OUT VARCHAR2`. | `tests/test_workflow_state_machine.sql` |

The workflow package exposes only the routines needed by callers. Its body
keeps role checks, transition helpers, anomaly insertion, and audit helpers
private. `ANOMALY_PKG` similarly keeps individual rule predicates and the
deduplicating insert helper private.

## Cursor, bulk processing, and analytics

`WORKFLOW_PKG.get_source_orders` opens an explicit `SYS_REFCURSOR` for the
clerk's order list. `ANOMALY_PKG.run_all_detections` processes multiple source
orders. `PKG_AUDIT.log_batch` uses `FORALL` to insert a collection of audit
attempts in bulk and reduce per-row PL/SQL-to-SQL context switches.

Five analytic queries answer business questions and explain what the results
mean:

1. `analytics/01_rank_sellers_by_late_shipments.sql` ranks sellers by late
   shipment rate so operations can prioritize follow-up.
2. `analytics/02_customer_order_gap.sql` uses `LAG` to show each customer's
   time between purchases, helping characterize repeat-order behavior.
3. `analytics/03_customer_running_spend.sql` calculates each customer's
   cumulative paid spend in purchase order.
4. `analytics/04_latest_highest_severity_flag_per_seller.sql` uses
   `ROW_NUMBER` to show the most urgent recent finding per seller.
5. `analytics/05_seven_day_anomaly_trend.sql` compares rolling seven-day
   finding counts by rule to show changing detection volume.

## Design question answers

### Why is the business logic in PL/SQL?

The database is the shared point of access to source and workflow records.
Keeping authorization, valid state transitions, anomaly checks, and audit
records there prevents a client from skipping those rules. The Streamlit UI is
an adapter and does not own business decisions.

### How does code handle column type changes?

Use `%TYPE` and `%ROWTYPE` for variables that mirror table columns, keep SQL
column lists explicit, and recompile dependent objects after schema changes.
The workflow case creation routine and its tests use `%TYPE` anchors; new
database-facing variables should follow that convention.

### Which values may change?

Roles and allowed transitions are table data, not hard-coded UI choices.
Holiday dates live in `HOLIDAYS`; the date provider is isolated in
`PKG_CLOCK` for deterministic tests. Detection thresholds are rule constants
inside `ANOMALY_PKG` and should be moved to configuration data if operators
need to tune them without a deployment.

### Which errors are returned?

The public workflow API uses clear application errors for missing orders,
duplicate active cases, wrong roles, invalid transitions, invalid decisions,
and append-only violations. SQL errors that are not expected business
conditions are allowed to propagate to the caller rather than being hidden.
The Streamlit page displays a user-facing action failure and keeps details for
the demonstration operator.

### Where do commits happen?

Workflow procedures do not commit the business transaction. The application
commits after a successful procedure and rolls back if it fails. SQL tests use
rollback for test data. Audit logging that must survive a denied statement
uses an autonomous transaction and commits only its audit row.

### What do the analytic results mean?

The five queries above identify late-shipment risk, customer purchase gaps,
running customer spend, the highest-severity current seller finding, and
short-term anomaly volume. Each result can guide review or operations but is
not, by itself, proof of fraud.

### How are compilation and naming checked?

Each SQL setup script stops on SQL errors. After setup, inspect
`USER_ERRORS` for invalid objects and run the test scripts in the documented
order. Package and function names use `PKG_`, `F_` and `FN_` prefixes;
procedures use action names; parameters use `P_`; local variables use `V_`;
exceptions use `E_`.

## Test record

Run the scripts using the schema and order in the root README. Each test
asserts expected success or a specific denial and raises an application error
on mismatch. The dated local run record, PDB name, and results are in
[`docs/phase5_test_results.md`](../docs/phase5_test_results.md).

| Area | Test script | Expected result |
|---|---|---|
| Anomaly functions and package actions | `tests/test_anomaly_detection.sql` | Rule functions return expected flags; valid detection writes and invalid updates reject. |
| Workflow `IN`, `OUT`, and `IN OUT` routines | `tests/test_workflow_state_machine.sql` | Detail normalization returns canonical text; cursor and workflow actions run; invalid roles/transitions reject. |
| Weekday/weekend/holiday rules | `tests/test_holidays.sql` | Weekday and holiday writes reject; weekend writes are allowed. |
| Compound trigger and audit | `tests/test_phase6_owner_security.sql` | Allowed and denied attempts are audited; denied data changes roll back. |
| SQL injection and privilege boundaries | `tests/test_sql_injection.sql`, `tests/test_workflow_security.sql`, `tests/test_workflow_unprivileged_user.sql` | Payload is handled as a literal; unprivileged action is denied. |
| Audit batch processing | `tests/test_pkg_audit_batch.sql` | `FORALL` inserts the expected two audit rows. |

The run record lists actual results for each tested area. Run
`tests/run_tests.sql` only in a fresh disposable schema.
