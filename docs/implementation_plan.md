# Phase VII implementation plan

## Student and project

- Student: IRAFASHA Schadrack
- Student ID: 20251SEN246
- Group: B
- Project: E-Commerce Transaction Management and Anomaly Detection System

## Chosen data policy

Existing application tables are immutable. The implementation adds append-only
workflow tables and derives current state from the latest `WORKFLOW_STATE`
record. Existing order IDs are referenced, but the workflow does not insert,
update, or delete rows in `ORDERS`, `PAYMENTS`, `ORDER_ITEMS`, or
`ANOMALY_FLAGS`.

## File-by-file implementation

| File | Purpose |
|---|---|
| `database/setup/07_create_order_schemas.sql` | Creates `ORDER_OWNER` and `ORDER_APP`, database roles, source-table read grants, and quotas. |
| `database/setup/08_workflow_schema.sql` | Creates append-only roles, users, cases, state history, anomalies, resolutions, delivery, close-out, audit, and holiday tables. |
| `database/setup/09_workflow_security.sql` | Creates `APP_ROLE`, grants package/view access, creates synonyms, and adds `INSTEAD OF` action views. |
| `database/setup/run_workflow_setup.sql` | Runs the workflow setup in the required order. |
| `plsql/packages/workflow_pkg_spec.sql` | Public role-gated workflow API. |
| `plsql/packages/workflow_pkg_body.sql` | State-machine enforcement, anomaly checks, append-only transitions, audit, and role checks. |
| `plsql/triggers/wf_append_only_triggers.sql` | Prevents update/delete on append-only workflow tables. |
| `plsql/triggers/phase6_owner_security_pkg.sql` | Owner-schema weekday/holiday function and autonomous audit logger. |
| `queries/workflow_queries.sql` | Current state, history, anomaly, delivery, close-out, and audit queries. |
| `tests/test_workflow_roles.sql` | Tests CLERK, REVIEWER, DELIVERY, MANAGER, and SYSTEM permissions. |
| `tests/test_workflow_state_machine.sql` | Tests valid and invalid transitions and append-only behavior. |
| `tests/test_workflow_security.sql` | Tests SQL injection, direct-table denial, and unprivileged-user denial. |
| `innovation/workflow_db.py` | Connects the UI to `ORDER_APP` and calls only the package API. |
| `innovation/pages/9_Workflow.py` | Role-based workflow UI for all four human roles and SYSTEM validation. |
| `README.md` | Phase VII identity, architecture, run order, security, pipeline, references, and limitations. |
| `docs/phase6_report.pdf` | Answers all eight Phase VI questions with evidence. |
| `docs/pipeline/data_pipeline.png` | Eight-stage pipeline diagram. |
| `docs/presentation/GrpB_20251SEN246_IRAFASHA_E-Commerce_Transaction_Management_presentation.pptx` | Ten-slide final deck. |

## Roles and procedure ownership

| Actor | Role | Allowed procedures |
|---|---|---|
| `user_clerk` | CLERK | `start_case` |
| `SYSTEM` | SYSTEM | `run_validation` |
| `user_reviewer` | REVIEWER | `resolve_anomaly`, `review_decision` |
| `user_delivery` | DELIVERY | `delivery_execute` |
| `user_manager` | MANAGER | `manager_closeout` |

Every public procedure calls `require_role` before any insert or state change.

## State machine

```text
INTAKE -> VALIDATION -> ANOMALY_REVIEW -> DECISION -> DELIVERY -> CLOSEOUT -> CLOSED
                       \-> DECISION
DECISION -> REJECTED
DECISION -> ESCALATION -> CLOSEOUT -> CLOSED
                         \-> REJECTED
CLOSEOUT -> REJECTED
```

The transition table stores the allowed `from_state`, `action`, `to_state`, and
required role. No transition is accepted outside this table.

## Security model

- `ORDER_OWNER` owns all new tables, sequences, indexes, packages, triggers,
  roles, audit data, and holidays.
- `ORDER_APP` has `CREATE SESSION`, `APP_ROLE`, and package/view access only.
- `ORDER_APP` has no direct table access.
- The UI calls package procedures through synonyms.
- Bind variables are used for every external identifier.
- Weekday/holiday enforcement applies to protected Phase VI tables; workflow
  actions are protected by role checks and transition validation.

## Implementation assumptions

- The requirement defining `IS_HOLIDAY_OR_WEEKEND` as true for weekends conflicts
  with the mandatory rule and test checklist requiring weekends to be allowed.
  The implementation therefore keeps the function's weekend semantics but
  defines `F_CAN_MODIFY` so weekends are allowed while weekdays and holidays
  are denied.
- Existing orders are the source of truth and are referenced by ID only.
- A CLERK starts a workflow case for an existing order rather than inserting
  an order into the existing `ORDERS` table.
- New order creation is represented in append-only `WORKFLOW_CASES` metadata
  if the project later adds a separate source system.
- The diagram's decision diamonds are represented by explicit REVIEWER
  procedures.

## Requirement-to-code mapping

| Requirement | Implementation |
|---|---|
| Four business roles and SYSTEM actor | `ROLES`, `USERS`, and seeded application users |
| Two Oracle schemas | `ORDER_OWNER` and `ORDER_APP` |
| APP_ROLE and synonyms | `database/setup/09_workflow_security.sql` |
| Immutable existing data | Workflow package only reads source tables and inserts new workflow rows |
| Append-only state history | `WORKFLOW_STATE` plus append-only triggers |
| Role-gated procedures | `WORKFLOW_PKG.require_role` called by every public action |
| Diagram state machine | `WORKFLOW_TRANSITION_RULES` and `WORKFLOW_PKG` |
| Validation/anomaly detection | `WORKFLOW_PKG.run_validation` |
| Reviewer resolution and decisions | `resolve_anomaly` and `review_decision` |
| Delivery and close-out | `delivery_execute` and `manager_closeout` |
| Weekday/holiday rule | `PHASE6_OWNER_SECURITY_PKG.fn_is_restricted` |
| Simple and compound trigger | `TRG_PHASE6_OWNER_SIMPLE_DML`, `TRG_PHASE6_OWNER_COMPOUND_DML` |
| Autonomous denied audit | `PHASE6_OWNER_SECURITY_PKG.log_attempt` |
| SQL Trace/TKPROF | `trace/run_trace_tests.ps1` and `trace/tkprof/*` |
| SQL injection prevention | Static SQL and bind variables in `FN_ORDER_EXISTS` |
| Least privilege | `APP_ROLE`, approved views, and direct-table denial tests |
| Innovation UI | Streamlit workflow page calling `WORKFLOW_PKG` only |
| Eight-stage pipeline | `docs/pipeline/data_pipeline.png` |
| Ten-slide presentation | `docs/presentation/...presentation.pptx` |
| Phase VI report | `docs/phase6_report.pdf` |
