# Screenshots to take yourself

Capture genuine output from your PDB and your signed-in dashboard. The app login names are `user_clerk`, `user_reviewer`, `user_delivery`, and `user_manager`; use the passwords configured in your ignored `innovation/.env`. Do not expose passwords in screenshots. Replace `ECOM_PDB` in the commands if your service differs. Run database test scripts only against your project test PDB. `tests/test_holidays.sql` rolls back its test DML and resets the fake date; autonomous audit rows intentionally remain.

## Phase VI

### [01] `01_pdb_name.png`
**Where:** SQL*Plus / SQL Developer  
**Connect as:** `ORDER_OWNER` at `localhost:1521/ECOM_PDB` (enter password at prompt)  
**Exact command(s) or clicks:**
```sql
SELECT SYS_CONTEXT('USERENV','DB_NAME') AS db_name,
       SYS_CONTEXT('USERENV','CON_NAME') AS pdb_name
FROM dual;
```
**What the screenshot must show:** connection and `ECOM_PDB` in output.  
**Why this matters (which rubric line it satisfies):** Phase VI, identifies the PDB used for tests.  
**PDB name must be visible?** YES  
**Save to:** `screenshots/phase6/`

### [02] `02_weekday_insert_denied.png`
**Where:** SQL*Plus / SQL Developer  
**Connect as:** `ORDER_OWNER` at `localhost:1521/ECOM_PDB` (password prompt)  
**Exact command(s) or clicks:** From repository root, run `@tests/test_holidays.sql`; in SQL*Plus, first connect with `sqlplus ORDER_OWNER@localhost:1521/ECOM_PDB`. In SQL Developer, execute the script with F5. Capture the output when `Weekday snapshot INSERT: DENIED` appears.  
**What the screenshot must show:** exact denial result and PDB/connection title.  
**Why this matters (which rubric line it satisfies):** Phase VI, weekday protected-table INSERT enforcement.  
**PDB name must be visible?** YES  
**Save to:** `screenshots/phase6/`

### [03] `03_weekday_update_denied.png`
**Where:** SQL*Plus / SQL Developer  
**Connect as:** `ORDER_OWNER` at `localhost:1521/ECOM_PDB` (password prompt)  
**Exact command(s) or clicks:** Run `@tests/test_holidays.sql` and capture when `Weekday snapshot UPDATE: DENIED` appears. Use the connection steps in screenshot 02.  
**What the screenshot must show:** exact denial result and PDB/connection title.  
**Why this matters (which rubric line it satisfies):** Phase VI, weekday protected-table UPDATE enforcement.  
**PDB name must be visible?** YES  
**Save to:** `screenshots/phase6/`

### [04] `04_weekday_delete_denied.png`
**Where:** SQL*Plus / SQL Developer  
**Connect as:** `ORDER_OWNER` at `localhost:1521/ECOM_PDB` (password prompt)  
**Exact command(s) or clicks:** Run `@tests/test_holidays.sql` and capture when `Weekday snapshot DELETE: DENIED` appears. Use the connection steps in screenshot 02.  
**What the screenshot must show:** exact denial result and PDB/connection title.  
**Why this matters (which rubric line it satisfies):** Phase VI, weekday protected-table DELETE enforcement.  
**PDB name must be visible?** YES  
**Save to:** `screenshots/phase6/`

### [05] `05_weekend_insert_allowed.png`
**Where:** SQL*Plus / SQL Developer  
**Connect as:** `ORDER_OWNER` at `localhost:1521/ECOM_PDB` (password prompt)  
**Exact command(s) or clicks:** Run `@tests/test_holidays.sql` and capture when `Weekend snapshot INSERT: ALLOWED` appears. The script sets `PKG_CLOCK` to Saturday `2027-01-02`, then resets it. Use the connection steps in screenshot 02.  
**What the screenshot must show:** allowed output and PDB/connection title.  
**Why this matters (which rubric line it satisfies):** Phase VI, weekend modification behavior.  
**PDB name must be visible?** YES  
**Save to:** `screenshots/phase6/`

### [06] `06_holiday_insert_denied.png`
**Where:** SQL*Plus / SQL Developer  
**Connect as:** `ORDER_OWNER` at `localhost:1521/ECOM_PDB` (password prompt)  
**Exact command(s) or clicks:** Run `@tests/test_holidays.sql` and capture when `Holiday snapshot INSERT: DENIED` appears. The script sets `PKG_CLOCK` to the seeded New Year holiday `2027-01-01`, then resets it. Use the connection steps in screenshot 02.  
**What the screenshot must show:** exact denial output and PDB/connection title.  
**Why this matters (which rubric line it satisfies):** Phase VI, holiday modification protection.  
**PDB name must be visible?** YES  
**Save to:** `screenshots/phase6/`

### [07] `07_audit_allowed.png`
**Where:** SQL*Plus / SQL Developer  
**Connect as:** `ORDER_OWNER` at `localhost:1521/ECOM_PDB` (password prompt)  
**Exact command(s) or clicks:**
```sql
SELECT SYS_CONTEXT('USERENV','CON_NAME') AS pdb_name,
       actor_username, table_name, operation, result, details, action_ts
FROM vw_workflow_audit
WHERE result = 'ALLOWED'
ORDER BY action_ts DESC
FETCH FIRST 20 ROWS ONLY;
```
**What the screenshot must show:** allowed audit rows with actor, table, action, timestamp, and PDB. Run `@tests/test_holidays.sql` first if no suitable test rows appear.  
**Why this matters (which rubric line it satisfies):** Phase VI, allowed actions are attributed and recorded.  
**PDB name must be visible?** YES  
**Save to:** `screenshots/phase6/`

### [08] `08_audit_denied.png`
**Where:** SQL*Plus / SQL Developer  
**Connect as:** `ORDER_OWNER` at `localhost:1521/ECOM_PDB` (password prompt)  
**Exact command(s) or clicks:**
```sql
SELECT SYS_CONTEXT('USERENV','CON_NAME') AS pdb_name,
       actor_username, table_name, operation, result, details, action_ts
FROM vw_workflow_audit
WHERE result = 'DENIED'
ORDER BY action_ts DESC
FETCH FIRST 20 ROWS ONLY;
```
**What the screenshot must show:** denied audit rows with actor, table, action, timestamp, and PDB. Run `@tests/test_holidays.sql` first if needed.  
**Why this matters (which rubric line it satisfies):** Phase VI, denied attempts remain auditable.  
**PDB name must be visible?** YES  
**Save to:** `screenshots/phase6/`

### [09] `09_denial_message.png`
**Where:** Streamlit  
**Connect as:** app user `user_reviewer` (password from local `.env`)  
**Exact command(s) or clicks:** Open `http://localhost:8501/Workflow`; sign in as `user_reviewer`; expand **Security demonstration**; click **Test REVIEWER denial on clerk-only action**.  
**What the screenshot must show:** `Expected denial: REVIEWER cannot start cases. START_CASE requires CLERK.` with no traceback.  
**Why this matters (which rubric line it satisfies):** Phase VI, clear role-enforcement feedback.  
**PDB name must be visible?** NO  
**Save to:** `screenshots/phase6/`

### [10] `10_tkprof_transaction1.png`
**Where:** PowerShell / text editor  
**Connect as:** N/A; use generated repository output  
**Exact command(s) or clicks:** From repository root run `Get-Content .\trace\t1_tkprof.txt`. If regenerating, run `powershell -ExecutionPolicy Bypass -File .\trace\run_phase6_trace.ps1` and follow its prompts.  
**What the screenshot must show:** TKPROF statement statistics and transaction 1 output filename/title.  
**Why this matters (which rubric line it satisfies):** Phase VI, first transaction trace evidence.  
**PDB name must be visible?** NO  
**Save to:** `screenshots/phase6/`

### [11] `11_tkprof_transaction2.png`
**Where:** PowerShell / text editor  
**Connect as:** N/A; use generated repository output  
**Exact command(s) or clicks:** From repository root run `Get-Content .\trace\t2_tkprof.txt`. If regenerating, run `powershell -ExecutionPolicy Bypass -File .\trace\run_phase6_trace.ps1` and follow its prompts.  
**What the screenshot must show:** TKPROF statement statistics and transaction 2 output filename/title.  
**Why this matters (which rubric line it satisfies):** Phase VI, second transaction trace evidence.  
**PDB name must be visible?** NO  
**Save to:** `screenshots/phase6/`

### [12] `12_sql_injection.png`
**Where:** Streamlit  
**Connect as:** any configured workflow app user  
**Exact command(s) or clicks:** Open `http://localhost:8501/Workflow`; sign in; expand **Security demonstration**; leave **Order lookup input** as `' OR 1=1 --`; click **Test SQL injection**. The current app tests this in order lookup, not in the sign-in form.  
**What the screenshot must show:** `Injection payload treated as literal; no rows matched.`  
**Why this matters (which rubric line it satisfies):** Phase VI, bind-variable input handling.  
**PDB name must be visible?** NO  
**Save to:** `screenshots/phase6/`

### [13] `13_outsider_blocked.png`
**Where:** PowerShell  
**Connect as:** Script uses local `.env` DBA credentials and a generated temporary OUTSIDER credential; do not show secrets  
**Exact command(s) or clicks:** From repository root run `powershell -ExecutionPolicy Bypass -File .\tests\run_outsider_test.ps1`. Set `ORDER_OWNER_PASSWORD` in the current PowerShell session as required by the script.  
**What the screenshot must show:** outsider privilege denial and `Outsider attempts were logged.`  
**Why this matters (which rubric line it satisfies):** Phase VI, least-privilege enforcement.  
**PDB name must be visible?** NO  
**Save to:** `screenshots/phase6/`

## Phase VII

### [14] `14_github_readme.png`
**Where:** GitHub  
**Connect as:** your GitHub account  
**Exact command(s) or clicks:** Open your repository URL; click `README.md`; capture the rendered project title, setup/run instructions, and repository URL.  
**What the screenshot must show:** rendered README and correct repository identity.  
**Why this matters (which rubric line it satisfies):** Phase VII, project documentation.  
**PDB name must be visible?** NO  
**Save to:** `screenshots/phase7/`

### [15] `15_clerk_case_created.png`
**Where:** Streamlit  
**Connect as:** `user_clerk` (password from local `.env`)  
**Exact command(s) or clicks:** Open `http://localhost:8501/Workflow`; sign in as `user_clerk`; select an existing order; click **Start workflow**.  
**What the screenshot must show:** `Workflow case created.` and the newly listed case.  
**Why this matters (which rubric line it satisfies):** Phase VII, role-based intake.  
**PDB name must be visible?** NO  
**Save to:** `screenshots/phase7/`

### [16] `16_system_validation.png`
**Where:** Streamlit  
**Connect as:** signed-in app user who can see the SYSTEM demo checkbox  
**Exact command(s) or clicks:** On the created case, check **Run as automated SYSTEM actor (demo)**; select the case in VALIDATION; click **Run automatic validation**. This demo action is explicit, not automatic on clerk submission.  
**What the screenshot must show:** `Validation completed.` and displayed anomaly results/counts.  
**Why this matters (which rubric line it satisfies):** Phase VII, automatic-role validation and anomaly output.  
**PDB name must be visible?** NO  
**Save to:** `screenshots/phase7/`

### [17] `17_reviewer_resolution.png`
**Where:** Streamlit  
**Connect as:** `user_reviewer` (password from local `.env`)  
**Exact command(s) or clicks:** Sign out; sign in as `user_reviewer`; select the case with an unresolved anomaly; choose a resolution, enter a note, and click **Resolve anomaly**. If the case is at DECISION, select a decision and click **Submit decision**.  
**What the screenshot must show:** `Anomaly resolution recorded.` and the resolution in the anomaly table (or `Decision recorded.` if capturing the decision step).  
**Why this matters (which rubric line it satisfies):** Phase VII, review and anomaly disposition.  
**PDB name must be visible?** NO  
**Save to:** `screenshots/phase7/`

### [18] `18_delivery_confirmed.png`
**Where:** Streamlit  
**Connect as:** `user_delivery` (password from local `.env`)  
**Exact command(s) or clicks:** Sign out; sign in as `user_delivery`; select a case in DELIVERY; enter a confirmation note; click **Confirm delivery**.  
**What the screenshot must show:** `Delivery confirmed.` and the delivery event/history.  
**Why this matters (which rubric line it satisfies):** Phase VII, delivery execution recorded.  
**PDB name must be visible?** NO  
**Save to:** `screenshots/phase7/`

### [19] `19_manager_closed.png`
**Where:** Streamlit  
**Connect as:** `user_manager` (password from local `.env`)  
**Exact command(s) or clicks:** Sign out; sign in as `user_manager`; select an eligible case; choose **APPROVED**; enter comments if needed; click **Submit close-out**.  
**What the screenshot must show:** `Close-out recorded.` and current state `CLOSED`.  
**Why this matters (which rubric line it satisfies):** Phase VII, manager close-out.  
**PDB name must be visible?** NO  
**Save to:** `screenshots/phase7/`

### [20] `20_data_pipeline.png`
**Where:** Draw.io  
**Connect as:** N/A  
**Exact command(s) or clicks:** Open the hand-drawn/exported `docs/pipeline/data_pipeline.png` in an image viewer.  
**What the screenshot must show:** all eight stages and their arrows, readable at presentation scale.  
**Why this matters (which rubric line it satisfies):** Phase VII, data pipeline communication.  
**PDB name must be visible?** NO  
**Save to:** `screenshots/phase7/`

### [21] `21_security_checks.png`
**Where:** SQL*Plus / PowerShell  
**Connect as:** `ORDER_OWNER` at `localhost:1521/ECOM_PDB` (password prompt) for fresh run  
**Exact command(s) or clicks:** From repository root in SQL*Plus run `@tests/run_phase6_tests.sql`. To show saved prior verification, run `Get-Content .\docs\phase5_test_results.md`; label it as saved results, not a fresh run.  
**What the screenshot must show:** passing test output; show PDB for a fresh run.  
**Why this matters (which rubric line it satisfies):** Phase VII, security test evidence.  
**PDB name must be visible?** YES for fresh run  
**Save to:** `screenshots/phase7/`

### [22] `email_sent.png`
**Where:** email client  
**Connect as:** your school email account  
**Exact command(s) or clicks:** Complete `docs/EMAIL_TO_INSTRUCTOR.md`, attach the final presentation, send it to `eric.maniraghu@auca.ac.rw`, then open the message in Sent.  
**What the screenshot must show:** recipient, subject, sent timestamp, and attached presentation.  
**Why this matters (which rubric line it satisfies):** Phase VII, submission evidence.  
**PDB name must be visible?** NO  
**Save to:** `screenshots/phase7/`
