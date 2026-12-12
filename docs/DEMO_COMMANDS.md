# Live defence command card

Run from the repository root. Replace `ECOM_PDB` if your service differs. SQL*Plus commands below prompt for passwords; do not type them into a recorded terminal. The workflow passwords are in your local ignored `innovation/.env`; actual app usernames are `user_clerk`, etc. `admin1`–`admin4` are only passwords if configured as such.

## STEP 1 — Open GitHub README
**Connect:** browser, your repository URL `[GITHUB URL]`  
**Run:** open the repository and click `README.md`.  
**Expected output:** rendered README with setup and project summary.  
**What to say:** “This repository contains the database workflow, security controls, dashboard, tests, and documentation.”  
**If something goes wrong:** open the local `README.md` in a Markdown preview.

## STEP 2 — Show PDB
**Connect:** `sqlplus ORDER_OWNER@localhost:1521/ECOM_PDB` (enter password at prompt).  
**Run:**
```sql
SELECT USER AS db_user,
       SYS_CONTEXT('USERENV','DB_NAME') AS db_name,
       SYS_CONTEXT('USERENV','CON_NAME') AS pdb_name
FROM dual;
```
**Expected output:** `ORDER_OWNER` and your connected PDB.  
**What to say:** “The workflow is running in this Oracle pluggable database.”  
**If something goes wrong:** verify the listener/service name and use the correct connect identifier.

## STEP 3 — Run a procedure and a function
**Connect:** `sqlplus ORDER_OWNER@localhost:1521/ECOM_PDB` (password prompt).  
**Run:** choose an existing order ID from source orders, then replace the example bind value:
```sql
SELECT order_id FROM vw_workflow_source_orders FETCH FIRST 1 ROW ONLY;
VARIABLE order_id VARCHAR2(50)
EXEC :order_id := '<existing_order_id>'
EXEC workflow_pkg.start_case('user_clerk', :order_id, 'Defence demonstration');
SELECT workflow_pkg.fn_order_exists(:order_id) AS order_exists FROM dual;
SELECT case_id, current_state, source_order_id
FROM vw_workflow_case_summary WHERE source_order_id = :order_id;
```
**Expected output:** function returns 1 and case summary shows the created case. Run only if creating a demo case is appropriate for your data.  
**What to say:** “The package validates the actor and order, then records the case and starting state.”  
**If something goes wrong:** use the UI for a fresh existing order; avoid retrying the same order if it already has a case.

## STEP 4 — Trigger and show a denied action
**Connect:** `ORDER_OWNER` SQL*Plus session above.  
**Run:** `@tests/run_phase6_tests.sql` (script runs `test_holidays.sql` and `test_sql_injection.sql`). Then:
```sql
SELECT actor_username, table_name, operation, result, details, action_ts
FROM vw_workflow_audit
WHERE result = 'DENIED'
ORDER BY action_ts DESC FETCH FIRST 10 ROWS ONLY;
```
**Expected output:** test confirmations and a denied audit row.  
**What to say:** “The database rejects the protected operation and retains evidence of the denial.”  
**If something goes wrong:** confirm the correct schema and that test fixtures are installed; do not manually edit production records.

## STEP 5 — Streamlit role workflow
**Connect:** browser at `http://localhost:8501/Workflow`; passwords from local `.env`.  
**Run:** sign in `user_clerk` → select order → **Start workflow**; enable SYSTEM checkbox → **Run automatic validation**; sign out/in `user_reviewer` → resolve anomaly and **Submit decision**; sign out/in `user_delivery` → **Confirm delivery**; sign out/in `user_manager` → **Submit close-out**.  
**Expected output:** case advances through states and eventually shows `CLOSED` when approved.  
**What to say:** “Each role sees and submits only its permitted workflow action.”  
**If something goes wrong:** select a case at the required prior state. Ensure `innovation/.env` and Docker service are configured.

## STEP 6 — SQL injection input
**Connect:** Streamlit Workflow page, any signed-in user.  
**Run:** expand **Security demonstration**; leave `' OR 1=1 --` in **Order lookup input**; click **Test SQL injection**. In this app the SQL injection demonstration is the order-lookup test, not the username/password sign-in form.  
**Expected output:** `Injection payload treated as literal; no rows matched.`  
**What to say:** “The payload is passed as a bind value, so it is treated as text rather than executable SQL.”  
**If something goes wrong:** confirm the UI is connected and the supplied payload is unchanged.

## STEP 7 — OUTSIDER blocked
**Connect:** PowerShell from repository root; local environment must provide DBA credentials and `ORDER_OWNER_PASSWORD`.  
**Run:** `powershell -ExecutionPolicy Bypass -File .\tests\run_outsider_test.ps1`  
**Expected output:** outsider privilege denial followed by `Outsider attempts were logged.`  
**What to say:** “A database user without the required application role cannot access the protected API.”  
**If something goes wrong:** verify environment variables and SQL*Plus availability; never display the generated password.

## STEP 8 — Show pipeline
**Connect:** local file viewer.  
**Run:** open `docs/pipeline/data_pipeline.png`.  
**Expected output:** your eight-stage diagram.  
**What to say:** “This shows how the source data moves through quality checks, Oracle processing, security, the dashboard, and final auditable outcomes.”  
**If something goes wrong:** open the draw.io source and export again using the instructions in `docs/HOW_TO_DRAW_PIPELINE.md`.
