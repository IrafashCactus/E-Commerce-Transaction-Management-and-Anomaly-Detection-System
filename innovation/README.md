# Innovation: Role-Based Workflow UI

**Tool:** Python 3.10 + Streamlit 1.65.0 + `python-oracledb` 26.2.0

**Project:** E-Commerce Transaction Management and Anomaly Detection System

**Student:** IRAFASHA Schadrack

**Student ID:** 20251SEN246

**Group:** B

## Purpose

The innovation component demonstrates the order-to-delivery workflow through
the real Oracle PDB. It provides a user interface for the four application
roles and the automated SYSTEM actor:

- CLERK: starts a case for an existing order.
- SYSTEM: runs automatic validation and anomaly detection.
- REVIEWER: resolves anomalies and approves, rejects, or escalates.
- DELIVERY: confirms delivery execution.
- MANAGER: approves or rejects final close-out.

The UI does not contain business rules. It calls `WORKFLOW_PKG`, and Oracle
enforces actor role and state transition validation.

## Database connection

The UI connects as `ORDER_APP`, which has `APP_ROLE`. It can:

- execute `WORKFLOW_PKG`;
- select approved workflow views;
- insert/update the action API view through `INSTEAD OF` triggers.

It cannot directly access source tables or workflow tables.

Create `innovation/.env` locally:

```dotenv
DB_USER=<read_only_dashboard_user>
DB_PASS=<your_password>
DB_DSN=host.docker.internal:1521/ecom_pdb
WORKFLOW_DB_USER=ORDER_APP
WORKFLOW_DB_PASS=<your_order_app_password>
```

Never commit real passwords.

The database host is `host.docker.internal`, the service is `ecom_pdb`, the
runtime schema is `ORDER_APP`, and the password is supplied through
`WORKFLOW_DB_PASS`. Use `<your_password>` placeholders in documentation.

## Workflow user sign-in

The Workflow page requires a user sign-in. Set `WORKFLOW_PASS_USER_CLERK`,
`WORKFLOW_PASS_USER_REVIEWER`, `WORKFLOW_PASS_USER_DELIVERY`, and
`WORKFLOW_PASS_USER_MANAGER` in the local, git-ignored `innovation/.env` or in
the process environment. The login values have no source-code defaults and
are never stored in tracked source files.

## Run

From the repository root:

```powershell
docker compose -f docker-compose.yml up -d --build anomaly-dashboard
```

Open `http://localhost:8501` and select the **Workflow** page.

For direct local execution:

```powershell
python -m pip install -r innovation/requirements.txt
$env:DB_DSN = "localhost:1521/ecom_pdb"
streamlit run innovation/9_Workflow.py
```

The application reads other local values from `innovation/.env`; process
environment variables take precedence. Use `localhost:1521/ecom_pdb` when
running Python on Windows and `host.docker.internal:1521/ecom_pdb` in Docker.

## Demonstration sequence

1. Sign in as `user_clerk` with its locally configured password.
2. Start a case using an existing order.
3. Enable the SYSTEM demonstration checkbox and run validation.
4. Sign out and sign in as `user_reviewer`; resolve anomalies and decide.
5. Sign out and sign in as `user_delivery`; confirm delivery.
6. Sign out and sign in as `user_manager`; complete close-out.
7. Show state history and audit rows.
8. Attempt an action with the wrong role and show the Oracle denial.

## Security demonstration

- `ORDER_APP` cannot directly query `ORDERS`.
- A user without `APP_ROLE` cannot execute `WORKFLOW_PKG`.
- SQL injection input is passed to a static bind-variable query.
- The UI cannot update existing source rows.
- The UI cannot insert or update workflow tables directly.

## Screenshots

Store screenshots in the repository-level `screenshots/` folder, grouped into
`phase4/`, `phase6/`, `phase7/`, and `dashboard/`. Current database and workflow
evidence should show the PDB name `ECOM_PDB`.

The required role evidence is:

- CLERK starts a case.
- SYSTEM runs validation.
- REVIEWER resolves and decides.
- DELIVERY confirms delivery.
- MANAGER closes out.
- The security demonstration shows SQL injection failure and wrong-role denial.

Business rules live in PL/SQL. The UI calls `WORKFLOW_PKG` only and cannot
bypass role checks, transition checks, or triggers.
