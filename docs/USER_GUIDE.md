# User guide

## What the system does

Online orders pass through several steps: an order is checked, exceptions are reviewed, delivery is confirmed, and a manager closes the case. Doing those steps in separate spreadsheets makes it hard to see what happened or who approved it. This project adds a tracked workflow around the existing Olist order data.

The system creates a case and adds a history entry for each step. It flags order anomalies for review, records allowed and denied database actions, and shows the current case state in a Streamlit dashboard. Clerks, reviewers, delivery staff, and managers use the workflow page; an automated SYSTEM actor runs validation.

## Accounts and roles

The application login names are `user_clerk`, `user_reviewer`, `user_delivery`, and `user_manager`. The values `admin1` through `admin4` are the configured demo passwords only if your local `innovation/.env` assigns them that way. They are not the usernames. Check your own ignored `.env` before the demo; never publish it.

| Username | Role code | Real-world role | Can do | Cannot do | Logs in where |
|---|---|---|---|---|---|
| `user_clerk` | CLERK | Order intake clerk | Start a case for an existing source order | Review, deliver, or close a case | Streamlit Workflow page |
| `user_reviewer` | REVIEWER | Exception reviewer | Resolve anomalies and make a review decision | Start cases, confirm delivery, or close cases | Streamlit Workflow page |
| `user_delivery` | DELIVERY | Delivery operator | Record delivery execution | Start/review/close cases | Streamlit Workflow page |
| `user_manager` | MANAGER | Manager | Approve or reject final close-out | Start cases or record delivery | Streamlit Workflow page |
| `SYSTEM` | SYSTEM | Automated validation actor | Run validation after case creation | Sign in as a human user | Selected by the demo checkbox; no login |

Application user records live in `USERS`; they are not Oracle database accounts. `ORDER_APP` connects the UI to Oracle and the PL/SQL package enforces the actor role.

## Workflow walkthrough

All steps take place on `innovation/pages/9_Workflow.py` at `http://localhost:8501/Workflow`. Select an existing order from the page; do not invent an order ID. The event tables are append-only. Exact outcome messages can vary slightly by action and error.

### CLERK: create a case

1. Sign in as `user_clerk` with the password configured for that username.
2. In **Create workflow case**, select an existing source order, optionally enter details, then click **Start workflow**.
3. The UI calls `WORKFLOW_PKG.START_CASE`. It appends a row to `WORKFLOW_CASES`, a starting row to `WORKFLOW_STATE`, and the source-order snapshot to `WORKFLOW_ORDER_SNAPSHOTS`.
4. Expected message: **Workflow case created.**
5. Evidence: `[SCREENSHOT: phase7/15_clerk_case_created.png]`

### SYSTEM: validate automatically

1. After a case is created, use the **Run as automated SYSTEM actor (demo)** checkbox and click **Run automatic validation** for the selected case. The current demo UI requires this explicit action; it does not launch validation immediately when the clerk submits.
2. The UI calls `WORKFLOW_PKG.RUN_VALIDATION` with actor `SYSTEM`. It appends state history and any detected rows to `ANOMALY_FLAGS`.
3. Review the visible anomaly count/results. SYSTEM is an automated actor, not a login account.
4. Evidence: `[SCREENSHOT: phase7/16_system_validation.png]`

### REVIEWER: resolve and decide

1. Sign out, then sign in as `user_reviewer`.
2. Select a case in the validation/review state. Resolve each displayed anomaly with a resolution and note; then choose the offered review decision.
3. The page calls `WORKFLOW_PKG.RESOLVE_ANOMALY` and `WORKFLOW_PKG.REVIEW_DECISION`. It appends to `ANOMALY_RESOLUTIONS` and `WORKFLOW_STATE`.
4. Expected result: resolution appears in the anomaly listing and the case advances according to the selected decision.
5. Evidence: `[SCREENSHOT: phase7/17_reviewer_resolution.png]`

### DELIVERY: confirm delivery

1. Sign out, then sign in as `user_delivery`.
2. Select the case ready for delivery and submit the delivery event note.
3. The page calls `WORKFLOW_PKG.DELIVERY_EXECUTE`. It appends to `DELIVERY_EVENTS` and `WORKFLOW_STATE`.
4. Expected message: **Delivery confirmed.** The delivery event is visible and the case advances.
5. Evidence: `[SCREENSHOT: phase7/18_delivery_confirmed.png]`

### MANAGER: close out

1. Sign out, then sign in as `user_manager`.
2. Select the case ready for close-out, choose the offered decision, enter comments if needed, and submit.
3. The page calls `WORKFLOW_PKG.MANAGER_CLOSEOUT`. It appends to `CLOSEOUT_EVENTS` and `WORKFLOW_STATE`.
4. Expected message: **Close-out recorded.** For approval, the case state displays **CLOSED**.
5. Evidence: `[SCREENSHOT: phase7/19_manager_closed.png]`

## When something goes wrong

- **Wrong role:** the package rejects the action (for example, `ORA-20082` with the required and actual role). The attempt is retained in `AUDIT_LOG` with result `DENIED` when the auditing trigger applies. Use the account permitted for that action.
- **Weekday or holiday table change:** protected-table DML is rejected with `ORA-20001` and an audit denial. The test harness can set a controlled date with `PKG_CLOCK`; reset it afterward with `PKG_CLOCK.RESET_FAKE_DATE`.
- **Illegal state transition:** `WORKFLOW_PKG` rejects transitions not allowed by the transition rules; select a case in the expected prior state and follow the available next action.
- **SQL injection string:** order lookup uses a bind value and treats `' OR 1=1 --` as literal input. It must not return every order.
- **Dashboard connection/login:** confirm Docker is running, `innovation/.env` has the required variables, and the configured username/password pair matches. Do not paste credentials into screenshots.

## Evidence views

Use the actual view names below (the project does not define `V_CASE_STATUS` or `V_AUDIT` aliases):

| Evidence | Object |
|---|---|
| Current case state and anomaly/resolution counts | `VW_WORKFLOW_CASE_SUMMARY` |
| State transitions and actors | `VW_WORKFLOW_HISTORY` |
| Anomalies and latest resolution | `VW_WORKFLOW_ANOMALIES` |
| Delivery events | `VW_WORKFLOW_DELIVERY` |
| Manager close-out events | `VW_WORKFLOW_CLOSEOUT` |
| Workflow audit events | `VW_WORKFLOW_AUDIT` |
| Workflow users and roles | `VW_WORKFLOW_USERS` |

The base `AUDIT_LOG` table stores audit records. Select from approved views when connected as `ORDER_APP`.
