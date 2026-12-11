# Live defence demo script

## Student and project

- Student: IRAFASHA Schadrack
- Student ID: 20251SEN246
- Group: B
- Project: E-Commerce Transaction Management and Anomaly Detection System

## 1. Open GitHub and README

1. Open the repository and README.
2. Show the project identity, PDB name `ECOM_PDB`, run order, security model,
   and final checklist.
3. Expected output: the README links resolve and the repository structure is
   visible.

## 2. Connect to the PDB

1. Run:

   ```sql
   SELECT USER, SYS_CONTEXT('USERENV','CON_NAME') FROM dual;
   ```

2. Expected output: `ORDER_OWNER` and `ECOM_PDB`.

## 3. Run a procedure and a function

1. Run:

   ```sql
   EXEC workflow_pkg.start_case('user_clerk','<existing_order_id>', 'Demo');
   SELECT * FROM v_case_status WHERE source_order_id = '<existing_order_id>';
   SELECT f_can_modify FROM dual;
   ```

2. Expected output: a new append-only case, a `VALIDATION` state, and the
   current modification rule result.

## 4. Trigger a denied action

1. Set a normal weekday:

   ```sql
   EXEC pkg_clock.set_fake_date(DATE '2027-01-25');
   INSERT INTO workflow_order_snapshots (...)
   ```

2. Expected output: ORA-20001 with `Attempt logged`.
3. Query:

   ```sql
   SELECT username, table_name, operation, result, details
   FROM v_audit
   WHERE result = 'DENIED'
   ORDER BY action_ts DESC;
   ```

4. Expected output: the denied attempt remains in audit.

## 5. Show the Streamlit innovation

1. Open `http://localhost:8501/Workflow` and sign in as `user_clerk`.
2. Start a case, then enable the SYSTEM demonstration checkbox and run validation.
3. Sign out and sign in as `user_reviewer`; resolve anomalies and approve.
4. Sign out and sign in as `user_delivery`; confirm delivery.
5. Sign out and sign in as `user_manager`; complete close-out.
6. Expected output: the case moves through `VALIDATION`, `DECISION`,
   `DELIVERY`, `CLOSEOUT`, and `CLOSED`.

## 6. Show the pipeline and answer questions

1. Open `docs/pipeline/data_pipeline.png`.
2. Explain all eight stages.
3. Show the Phase VI report, TKPROF outputs, and security screenshots.
4. Answer questions about roles, audit persistence, SQL injection, and the
   weekday/holiday test context.

## 7. Reset test context

```sql
EXEC pkg_clock.reset_fake_date;
```
