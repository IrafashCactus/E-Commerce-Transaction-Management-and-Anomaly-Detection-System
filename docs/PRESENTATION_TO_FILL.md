# Presentation content to fill in

Open `docs/presentation/GrpB_20251SEN246_IRAFASHA_E-Commerce_Transaction_Management_presentation.pptx`. The exact current slide text is listed under each slide. Replace draft wording as appropriate and keep your personal details blank until you enter them yourself.

### Slide 1 — Title
**Placeholder text to look for in the .pptx:** Current slide text is `E-Commerce Transaction Management`; `Order-to-delivery anomaly workflow`; `IRAFASHA Schadrack`; `20251SEN246`; `Group B`; `Course: INSY 8311`; `Instructor: Eric Maniraguha`; `GitHub: IrafashCactus/E-Commerce-Transaction-Management-and-Anomaly-Detection-System`. These are the exact text strings extracted from slide 1.  
**Replace with (my content):** E-Commerce Transaction Management and Anomaly Detection System; `[YOUR NAME]`; `[STUDENT ID]`; `[GROUP]`; `Course: INSY 8311 — Database Development with PL/SQL`; `Instructor: Eric Maniraguha`; `GitHub: [GITHUB URL]`; `PDB: [PDB NAME]`. Preserve the named blanks in the working copy until you personally fill them.  
**What I must fill in myself:** replace every bracketed field with my own verified details.  
**Screenshot to insert on this slide:** none.  
**Speaker notes:** Introduce yourself and the project. State the course and explain that the system adds a controlled, auditable workflow around e-commerce order data.

### Slide 2 — Problem
**Placeholder text to look for in the .pptx:** `Problem`; `Clerks, reviewers, delivery staff, managers, and auditors`; `Manual review is slow and inconsistent`; `Existing data must remain unchanged`.  
**Replace with (my content):** Order processing involves intake, validation, exception review, delivery, and close-out. When these steps are tracked separately, teams can lose the current status and decision history. The project adds one traceable workflow while preserving the existing source order records.  
**What I must fill in myself:** add a real example from the project context if desired.  
**Screenshot to insert on this slide:** none.  
**Speaker notes:** Explain the operational problem in plain language. Emphasize the need to know the current case state, responsible role, and reason for each decision.

### Slide 3 — Solution
**Placeholder text to look for in the .pptx:** `Solution`; `Append-only workflow tables and state history`; `Role-gated PL/SQL state machine`; `Read-only monitoring and role-based innovation UI`; `Objectives: control, audit, explain, and demonstrate`.  
**Replace with (my content):** Oracle stores source and workflow data. `WORKFLOW_PKG` enforces role checks and legal state transitions. Append-only event tables preserve case history. The Streamlit dashboard gives each application role a focused set of actions.  
**What I must fill in myself:** confirm the final architecture diagram reflects your deployed setup.  
**Screenshot to insert on this slide:** none.  
**Speaker notes:** Walk from the database rules to the user interface. Explain that the interface calls the PL/SQL API and does not directly update workflow tables.

### Slide 4 — Data and DB design
**Placeholder text to look for in the .pptx:** `Data and database design`; `Olist source dataset and documented quality checks`; `Normalized source schema plus immutable workflow extension`; `ERD, data dictionary, sequences, indexes, and constraints`.  
**Replace with (my content):** The project uses Olist Brazilian e-commerce records. Quality checks and a normalized schema support orders and related entities. Workflow data adds users, cases, state history, anomaly flags and resolutions, delivery events, close-outs, holidays, and auditing.  
**What I must fill in myself:** insert the current ERD and report only row counts verified on my own PDB.  
**Screenshot to insert on this slide:** none (ERD image).  
**Speaker notes:** Identify the source data and show how the workflow entities relate to orders. Distinguish preserved source records from new workflow event records.

### Slide 5 — Business process
**Placeholder text to look for in the .pptx:** `Business process`; `Order Intake -> Validation -> Decision/Resolution`; `Delivery/Execution -> Close-out`; `CLERK, SYSTEM, REVIEWER, DELIVERY, and MANAGER`.  
**Replace with (my content):** CLERK starts a case → SYSTEM checks the order and flags anomalies → REVIEWER resolves exceptions and decides → DELIVERY records execution → MANAGER closes or rejects close-out. Each transition is checked against the workflow rules and recorded in history.  
**What I must fill in myself:** insert the approved draw.io swimlane from the project deliverable.  
**Screenshot to insert on this slide:** none (process diagram).  
**Speaker notes:** Follow one case through its roles. Point out that a user cannot skip a required state or perform another role’s action.

### Slide 6 — PL/SQL approach
**Placeholder text to look for in the .pptx:** `PL/SQL approach`; `Role-check helper used by every public procedure`; `Transition-table validation`; `Append-only anomaly, resolution, delivery, and close-out records`.  
**Replace with (my content):** `WORKFLOW_PKG` provides the workflow API: `START_CASE`, `RUN_VALIDATION`, `RESOLVE_ANOMALY`, `REVIEW_DECISION`, `DELIVERY_EXECUTE`, and `MANAGER_CLOSEOUT`. It checks application roles and transition rules before appending case events.  
**What I must fill in myself:** verify package names against the installed schema.  
**Screenshot to insert on this slide:** none.  
**Speaker notes:** Give one example of a procedure call and describe the role check. Explain that state is derived from the latest history event.

### Slide 7 — Triggers, security, and auditing
**Placeholder text to look for in the .pptx:** `Triggers, security, and auditing`; `Weekday and upcoming-month holiday enforcement`; `Simple and compound triggers`; `Autonomous audit logging`; `ORDER_OWNER / ORDER_APP and APP_ROLE least privilege`.  
**Replace with (my content):** Database triggers enforce the date-based modification rule and audit allowed or denied changes. The workflow package checks roles and legal transitions. Static SQL and bind variables treat user input as data. The `ORDER_APP` runtime account receives package and approved-view access.  
**What I must fill in myself:** insert your fresh test evidence and confirm your security design diagram.  
**Screenshot to insert on this slide:** `08_audit_denied.png` (or your clearest denied-action evidence).  
**Speaker notes:** Show a denied operation and its audit record. Explain how the audit survives a rejected change and why the dashboard does not receive direct table-write permissions.

### Slide 8 — Innovation live demo
**Placeholder text to look for in the .pptx:** `Innovation live demo`; `Python Streamlit role-based workflow UI`; `Calls WORKFLOW_PKG only`; `Cannot bypass role checks or triggers`; `Real Oracle PDB connection`.  
**Replace with (my content):** The Streamlit workflow UI signs in application users and offers actions for their roles. Demonstration: create a case as CLERK, validate as SYSTEM, review as REVIEWER, confirm delivery as DELIVERY, then close out as MANAGER.  
**What I must fill in myself:** rehearse on my own PDB; remove test cases or select a clean existing case as appropriate.  
**Screenshot to insert on this slide:** `15_clerk_case_created.png` or a composite of role actions.  
**Speaker notes:** Demonstrate one case from creation to close-out. Show the current state and explain which actor owns each step.

### Slide 9 — Results and data pipeline
**Placeholder text to look for in the .pptx:** `Results and data pipeline`; `Role, state-machine, injection, and privilege tests pass`; `SQL Trace and TKPROF evidence`; `Eight-stage pipeline: source -> quality/design -> database -> cleaning/loading -> business logic -> rules/security/audit -> innovation -> final results`.  
**Replace with (my content):** Tests cover the workflow state machine, role enforcement, weekday/weekend/holiday behavior, audit logging, SQL injection handling, and unprivileged access. The pipeline is: source → quality/design → database → cleaning/loading → business logic → rules/security/auditing → innovation → final results.  
**What I must fill in myself:** replace results with verified current counts and insert your hand-drawn pipeline at 2x export quality.  
**Screenshot to insert on this slide:** `20_data_pipeline.png`.  
**Speaker notes:** Summarize the evidence rather than claiming unverified metrics. Trace how source records become a checked, auditable case outcome.

### Slide 10 — Conclusion and future work
**Placeholder text to look for in the .pptx:** `Conclusion and future work`; `Immutable source data with append-only workflow history`; `Future: external integration and scheduled holiday loading`; `Future: stronger identity federation and repeated benchmarks`.  
**Replace with (my content):** The project adds controlled order-to-delivery processing, exception handling, and an auditable history while preserving source data. Future work could connect external order systems, schedule holiday updates, add identity federation, and benchmark production-scale workloads.  
**What I must fill in myself:** add any limitations confirmed during the live demo.  
**Screenshot to insert on this slide:** none.  
**Speaker notes:** Close by restating the value of role control and traceable decisions. Invite questions and be ready to discuss limitations and future improvements.
