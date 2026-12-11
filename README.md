# E-Commerce Transaction Management and Anomaly Detection System

**Student:** IRAFASHA Schadrack

**Student ID:** 20251SEN246

**Group:** B

**Course:** INSY 8311 - Database Development with PL/SQL
**Oracle PDB:** `ecom_pdb`

## Problem and objectives

E-commerce transactions involve related orders, payments, products, sellers,
delivery, reviews, anomalies, and audit records. Manual review is slow and
inconsistent, and existing records must not be changed by a monitoring tool.

The project implements:

- an immutable source-data layer;
- append-only workflow cases, state history, anomaly flags, resolutions,
  delivery events, close-out events, and audit records;
- role-gated PL/SQL procedures for CLERK, SYSTEM, REVIEWER, DELIVERY, and
  MANAGER;
- weekday and upcoming-month holiday enforcement;
- least-privilege `ORDER_OWNER` / `ORDER_APP` schemas;
- SQL injection protection and privilege tests;
- SQL Trace/TKPROF evidence;
- a role-based Streamlit innovation UI connected to the real Oracle PDB;
- a live read-only dashboard that never changes source tables.

## Dataset

- Source: [Brazilian E-Commerce Public Dataset by Olist](https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce)
- Licence: CC BY-NC-SA 4.0 as listed on the Kaggle dataset page.
- Period: 2016-2018.
- Raw dataset size: approximately 137.66 MB.
- Raw files: `data/raw/`
- Dataset description and quality checks:
  [data/dataset_card.md](data/dataset_card.md)
- The repository retains the source CSV files and a reproducible loader.

## Business process

The implementation follows the supplied
[Order-to-Delivery with Anomaly Flagging diagram](docs/business_process/Order-to-Delivery%20with%20Anomaly%20Flagging.drawio%20%284%29.pdf).

The implemented stages are:

```text
Order Intake -> Validation & Anomaly Detection -> Decision/Resolution
-> Delivery/Execution -> Close-out
```

The state machine is defined in
[database/setup/08_workflow_schema.sql](database/setup/08_workflow_schema.sql)
and enforced by
[plsql/packages/workflow_pkg_body.sql](plsql/packages/workflow_pkg_body.sql).

## Database design

- ERD: [docs/design/erd.png](docs/design/erd.png)
- Normalization:
  [docs/design/normalization.md](docs/design/normalization.md)
- Data dictionary:
  [docs/design/data_dictionary.md](docs/design/data_dictionary.md)
- Source tables:
  [database/setup/02_create_tables.sql](database/setup/02_create_tables.sql)
- Workflow tables:
  [database/setup/08_workflow_schema.sql](database/setup/08_workflow_schema.sql)
- Existing source rows are never updated or deleted by the workflow.
- Workflow records are append-only; current state is derived from the latest
  `WORKFLOW_STATE` row.

## Required repository structure

```text
IRAFASHA_20251SEN246_ECommerce/
├── README.md
├── data/
│   ├── raw/
│   └── dataset_card.md
├── docs/
│   ├── research/research_log.md
│   ├── proposal/
│   ├── business_process/
│   ├── design/
│   │   ├── normalization.md
│   │   ├── erd.png
│   │   └── data_dictionary.md
│   ├── pipeline/data_pipeline.png
│   ├── presentation/
│   ├── phase6_report.pdf
├── database/setup/
├── plsql/
│   ├── procedures/
│   ├── functions/
│   ├── packages/
│   ├── analytics/
│   └── triggers/
├── queries/
├── tests/
├── trace/
├── innovation/
│   ├── README.md
│   ├── 9_Workflow.py
│   ├── source files
│   └── screenshots/
└── screenshots/
```

The repository root is the project folder; the name above is its submission
identifier.

## Run order

Run commands from the repository root. Use a DBA account for PDB/user creation.

1. Create the PDB and application user environment:

   ```sql
   @database/setup/01_create_pdb.sql
   ```

2. Create source tables:

   ```sql
   @database/setup/02_create_tables.sql
   ```

3. Create source indexes and constraints:

   ```sql
   @database/setup/03_create_constraints_indexes.sql
   ```

4. Load source data:

   ```powershell
   python scripts/load_data.py
   ```

5. Verify source data:

   ```sql
   @database/setup/05_verify.sql
   ```

6. Create `ORDER_OWNER` and `ORDER_APP` with temporary passwords supplied as
   SQL*Plus arguments:

   ```sql
   @database/setup/07_create_order_schemas.sql <owner_password> <app_password>
   ```

7. Create the holiday, audit, and weekday/holiday trigger objects as
   `ORDER_OWNER`:

   ```sql
   @database/setup/03_holidays_and_audit.sql
   ```

8. Run workflow setup as `ORDER_OWNER`:

   ```sql
   @database/setup/run_workflow_setup.sql
   ```

9. Run Phase VI tests as `ORDER_OWNER`:

   ```sql
   @tests/run_phase6_tests.sql
   ```

10. Run workflow tests as `ORDER_OWNER`:

   ```sql
   @tests/run_workflow_tests.sql
   ```

11. Test the application account:

   ```sql
   @tests/test_workflow_security.sql
   ```

12. Create and test a user without `APP_ROLE`:

    ```sql
    @tests/create_workflow_unprivileged_user.sql <temporary_password>
    @tests/test_workflow_unprivileged_user.sql
    ```

13. Capture and format SQL Trace/TKPROF:

    ```powershell
    powershell -ExecutionPolicy Bypass -File trace/run_phase6_trace.ps1
    ```

The loader refuses to run if any source table already contains rows. It never
updates or deletes existing source data.

Do not commit passwords. Use `<owner_password>` and `<app_password>` placeholders
in documentation and temporary local environment variables for execution.

## PL/SQL, triggers, security, and auditing

- Workflow package:
  [plsql/packages/workflow_pkg_spec.sql](plsql/packages/workflow_pkg_spec.sql)
  and
  [plsql/packages/workflow_pkg_body.sql](plsql/packages/workflow_pkg_body.sql)
- Append-only triggers:
  [plsql/triggers/wf_append_only_triggers.sql](plsql/triggers/wf_append_only_triggers.sql)
- Owner-schema weekday/holiday package:
  [plsql/triggers/phase6_owner_security_pkg.sql](plsql/triggers/phase6_owner_security_pkg.sql)
- Simple trigger:
  [plsql/triggers/trg_phase6_owner_simple_dml.sql](plsql/triggers/trg_phase6_owner_simple_dml.sql)
- Compound trigger:
  [plsql/triggers/trg_phase6_owner_compound_dml.sql](plsql/triggers/trg_phase6_owner_compound_dml.sql)
- Audit queries:
  [queries/phase6_audit_queries.sql](queries/phase6_audit_queries.sql)
  and
  [queries/workflow_queries.sql](queries/workflow_queries.sql)

The compound trigger provides statement-level enforcement and one audit
decision per batch. Simple row triggers alone would repeat checks and audit
work per row and may encounter mutating-table problems when querying the same
table.

Denied changes are rolled back, but the logger uses
`PRAGMA AUTONOMOUS_TRANSACTION`, so the denied attempt remains in the audit
log. SQL injection is prevented by static SQL and bind variables.

## Application roles

| Application user | Role | Allowed action |
|---|---|---|
| `user_clerk` | CLERK | Start a workflow case for an existing order |
| `SYSTEM` | SYSTEM | Run automatic validation and anomaly checks |
| `user_reviewer` | REVIEWER | Resolve anomalies and approve/reject/escalate |
| `user_delivery` | DELIVERY | Confirm delivery execution |
| `user_manager` | MANAGER | Approve/reject escalation and final close-out |

These are rows in `USERS`, not Oracle accounts. Every public workflow procedure
checks the application user's role.

## Innovation

The innovation option is a role-based user interface built with Python,
Streamlit, and `python-oracledb`.

- Documentation:
  [innovation/README.md](innovation/README.md)
- Workflow page:
  [innovation/pages/9_Workflow.py](innovation/pages/9_Workflow.py)
- Database API:
  [innovation/workflow_db.py](innovation/workflow_db.py)
- Screenshots:
  [innovation/screenshots/](innovation/screenshots/)

The UI connects as `ORDER_APP`, which has `APP_ROLE`. It can execute
`WORKFLOW_PKG` and select approved views but cannot directly access source or
workflow tables. The UI cannot bypass role checks or triggers.

Create a local `innovation/.env`:

```dotenv
DB_USER=<read_only_dashboard_user>
DB_PASS=<your_password>
DB_DSN=host.docker.internal:1521/ecom_pdb
WORKFLOW_DB_USER=ORDER_APP
WORKFLOW_DB_PASS=<your_order_app_password>
```

Run:

```powershell
docker compose -f docker-compose.yml up -d --build anomaly-dashboard
```

Open `http://localhost:8501`.

## Data pipeline

The pipeline is shown in
[docs/pipeline/data_pipeline.png](docs/pipeline/data_pipeline.png):

1. Olist data source
2. Quality check and database design
3. Oracle database
4. Cleaning and loading
5. Business logic
6. Rules, security, and auditing
7. Innovation UI
8. Final results

### Challenges

- preserving existing data while adding workflow behavior;
- Oracle role behavior inside definer-rights triggers;
- deterministic testing of date-dependent rules;
- separating application-level users from Oracle database users;
- producing reproducible SQL Trace/TKPROF evidence.

### Future work

- integrate a real external order/payment/shipment system;
- schedule holiday loading;
- use identity federation for application users;
- add notification delivery;
- run repeated benchmarks with warm and cold caches;
- add stronger password lifecycle controls.

## Reports and presentation

- Phase VI report:
  [docs/phase6_report.pdf](docs/phase6_report.pdf)
- Presentation outline:
  [docs/presentation/presentation_outline.md](docs/presentation/presentation_outline.md)
- Final presentation:
  [docs/presentation/GrpB_20251SEN246_IRAFASHA_E-Commerce_Transaction_Management_presentation.pptx](docs/presentation/GrpB_20251SEN246_IRAFASHA_E-Commerce_Transaction_Management_presentation.pptx)

## APA references

Chandola, V., Banerjee, A., & Kumar, V. (2009). Anomaly detection: A survey.
_ACM Computing Surveys, 41_(3), 1-58.
https://doi.org/10.1145/1541880.1541882

Olist. (2018). _Brazilian E-Commerce Public Dataset by Olist_ [Data set].
Kaggle. https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce

Oracle. (2026). _Oracle Database PL/SQL Language Reference_.
https://docs.oracle.com/en/database/oracle/oracle-database/23/lnpls/

Oracle. (2026). _Oracle Database Security Guide_.
https://docs.oracle.com/en/database/oracle/oracle-database/23/dbseg/

## Final checklist

- [x] Existing source rows remain unchanged.
- [x] Workflow records are append-only.
- [x] Four application roles and SYSTEM actor are seeded.
- [x] `ORDER_OWNER` and `ORDER_APP` schemas are documented and deployed.
- [x] Every workflow procedure checks the caller role.
- [x] State transitions are validated by a transition table.
- [x] Simple and compound triggers are implemented.
- [x] Allowed and denied attempts are audited.
- [x] SQL Trace and TKPROF outputs are included.
- [x] SQL injection and unprivileged-user tests pass.
- [x] Innovation UI calls only `WORKFLOW_PKG`.
- [x] Eight-stage pipeline diagram is included.
- [x] Ten-slide presentation is included.
- [x] Phase VI report answers all eight questions.
- [x] Screenshots show `ECOM_PDB`.
- [x] Required script headers are present.
