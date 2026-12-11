# Final presentation outline

## Slide 1 - Title

- E-Commerce Transaction Management and Anomaly Detection System
- IRAFASHA Schadrack
- Student ID: 20251SEN246
- Group B
- Course: INSY 8311 - Database Development with PL/SQL
- Instructor: Eric Maniraguha
- GitHub: IrafashCactus/E-Commerce-Transaction-Management-and-Anomaly-Detection-System

## Slide 2 - Problem

- E-commerce events span orders, payments, delivery, anomalies, and audit.
- Manual review is slow and inconsistent.
- Existing historical records must remain unchanged.
- The system needs explainable, role-controlled processing.

## Slide 3 - Solution

- Append-only workflow tables and state history.
- A role-gated PL/SQL state machine.
- `ORDER_OWNER` / `ORDER_APP` database separation.
- A role-based Streamlit innovation UI.
- Existing source tables remain immutable.

## Slide 4 - Data and database design

- Olist source data and documented quality checks.
- Normalized source schema.
- New workflow tables: roles, users, cases, state history, anomalies,
  resolutions, delivery, close-out, holidays, and audit.
- Sequences, indexes, constraints, ERD, and data dictionary.

## Slide 5 - Business process

- Order Intake -> Validation -> Decision/Resolution.
- Delivery/Execution -> Close-out.
- CLERK starts the case.
- SYSTEM validates automatically.
- REVIEWER resolves anomalies and makes decisions.
- DELIVERY confirms execution.
- MANAGER approves or rejects final close-out.

## Slide 6 - PL/SQL approach

- `WORKFLOW_PKG` contains the complete workflow API.
- `require_role` checks every public procedure.
- `workflow_transition_rules` validates every transition.
- Current state is derived from the latest append-only history row.
- The UI cannot directly update source tables or workflow tables.

## Slide 7 - Triggers, security, and auditing

- Weekday and upcoming-month holiday rule.
- Simple trigger and compound trigger.
- Autonomous audit logging preserves denied attempts.
- SQL injection uses static SQL and bind variables.
- `APP_ROLE` grants package execution and approved view access only.
- A user without `APP_ROLE` is denied.

## Slide 8 - Innovation live demo

- Python Streamlit application connected to the real Oracle PDB.
- Select an application actor: CLERK, REVIEWER, DELIVERY, MANAGER, or SYSTEM.
- Start a case using an existing order ID.
- Run validation, resolve anomalies, approve/escalate/reject, confirm delivery,
  and close out.
- Show that the database rejects an incorrect role.

## Slide 9 - Results and data pipeline

- Role checks and complete state-machine tests pass.
- Weekday, weekend, holiday, audit, injection, and privilege tests pass.
- SQL Trace/TKPROF compares allowed and denied transactions.
- Pipeline: source -> quality/design -> database -> cleaning/loading ->
  business logic -> rules/security/audit -> innovation -> final results.

## Slide 10 - Conclusion and future work

- Existing database rows remain unchanged.
- Workflow data is append-only and fully auditable.
- Future work: external system integration, scheduled holiday loading,
  identity federation, and repeated production-scale benchmarks.

## Safe live demo sequence

1. Open `http://localhost:8501`.
2. Show the read-only dashboard.
3. Open the Workflow page.
4. Sign in as `user_clerk` and start a case from an existing order.
5. Enable the SYSTEM demonstration checkbox and run validation.
6. Sign out and sign in as `user_reviewer`; resolve anomalies and approve.
7. Sign out and sign in as `user_delivery`; confirm delivery.
8. Sign out and sign in as `user_manager`; close out the case.
9. Show the state history and audit rows.
10. Demonstrate that an incorrect role is denied. Do not display passwords or connection strings.
