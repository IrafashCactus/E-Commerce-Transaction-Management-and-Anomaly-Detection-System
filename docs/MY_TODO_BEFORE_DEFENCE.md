# My checklist before the defence

## BLOCK 1 — Files to create/edit by hand

- [ ] Draw the pipeline yourself and export `docs/pipeline/data_pipeline.png` using `docs/HOW_TO_DRAW_PIPELINE.md`.
- [ ] Fill your identity and live PDB name in slide 1 of `docs/presentation/GrpB_20251SEN246_IRAFASHA_E-Commerce_Transaction_Management_presentation.pptx`.
- [ ] Verify all ten slides and insert genuine screenshots/diagrams listed in `docs/PRESENTATION_TO_FILL.md`.
- [ ] Add/verify your repository URL in the README and presentation.
- [ ] Keep real passwords only in ignored local `innovation/.env`; confirm `user_clerk`, `user_reviewer`, `user_delivery`, and `user_manager` credentials work.
- [ ] Prepare the final `.pptx` attachment and verify the GitHub URL opens for the instructor.

## BLOCK 2 — Commands to run

- [ ] From repository root, connect and identify PDB: `sqlplus ORDER_OWNER@localhost:1521/ECOM_PDB`, then run `SELECT USER, SYS_CONTEXT('USERENV','CON_NAME') FROM dual;`.
- [ ] Run the date/security and injection tests: `@tests/run_phase6_tests.sql` from SQL*Plus as the configured schema owner.
- [ ] Run outsider test from PowerShell: `powershell -ExecutionPolicy Bypass -File .\tests\run_outsider_test.ps1` (set required environment credentials first).
- [ ] Start dashboard from `innovation`: `docker compose up -d --build anomaly-dashboard`; open `http://localhost:8501`.
- [ ] Find remaining requested placeholders: `Get-ChildItem -Recurse -File -Include *.md,*.sql,*.py | Select-String -Pattern '<your_password>|<YOUR NAME>|<YOUR STUDENT ID>|<YOUR GROUP>|<GITHUB URL>|<PDB NAME>|TODO|FIXME|ChangeMe|ReplaceMe'`.
- [ ] Rehearse the live sequence in `docs/DEMO_COMMANDS.md` twice on your own PDB.

## BLOCK 3 — Screenshots to take

- [ ] `screenshots/phase6/01_pdb_name.png` — actual PDB/service output.
- [ ] `screenshots/phase6/02_weekday_insert_denied.png`, `03_weekday_update_denied.png`, `04_weekday_delete_denied.png` — protected weekday DML denials.
- [ ] `screenshots/phase6/05_weekend_insert_allowed.png`, `06_holiday_insert_denied.png` — date rule results.
- [ ] `screenshots/phase6/07_audit_allowed.png`, `08_audit_denied.png` — actor and audit result.
- [ ] `screenshots/phase6/09_denial_message.png` — readable Streamlit expected-denial message without traceback.
- [ ] `screenshots/phase6/10_tkprof_transaction1.png`, `11_tkprof_transaction2.png` — TKPROF output.
- [ ] `screenshots/phase6/12_sql_injection.png`, `13_outsider_blocked.png` — literal payload and privilege denial.
- [ ] `screenshots/phase7/14_github_readme.png` — rendered repository README.
- [ ] `screenshots/phase7/15_clerk_case_created.png`, `16_system_validation.png`, `17_reviewer_resolution.png`, `18_delivery_confirmed.png`, `19_manager_closed.png` — real role workflow.
- [ ] `screenshots/phase7/20_data_pipeline.png` — hand-drawn pipeline rendered.
- [ ] `screenshots/phase7/21_security_checks.png` — actual passing test output.
- [ ] `screenshots/phase7/email_sent.png` — sent message with recipient, subject, time, and attachment.

## BLOCK 4 — Emails/messages to send

- [ ] Complete `docs/EMAIL_TO_INSTRUCTOR.md` named blanks.
- [ ] Attach the final presentation and any other Phase VII-required file.
- [ ] Send to `eric.maniraghu@auca.ac.rw` only after checking the recipient and attachment.
- [ ] Capture the sent message as `screenshots/phase7/email_sent.png`.

## Definition of Done

- [ ] All checkboxes above are ticked.
- [ ] `git status` is clean after committing final work.
- [ ] `git log` shows the required project/documentation, screenshot, and presentation commits (including `docs/SECURITY.md` if required by the course rubric).
- [ ] Email sent and screenshotted.
- [ ] Demo rehearsed twice.

The repository's current tracked files and Git history must be checked before claiming these completion conditions. Do not mark human-captured evidence, email submission, or rehearsal complete until you have personally done them.
