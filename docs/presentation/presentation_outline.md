# Academic presentation outline and safe demo

## Presentation outline

### 1. Introduction and problem statement

- E-commerce data spans orders, line items, payments, products, sellers,
  delivery, and reviews.
- This project presents live Oracle transaction and anomaly records.
- Clarify that ingestion and anomaly generation happen upstream; the dashboard
  is read-only.

### 2. Project objectives

- Consume transaction and anomaly records from Oracle.
- Present live summaries in Streamlit.
- Preserve the database by using read-only transactions and SELECT-only queries.
- Deploy the dashboard with
  Docker Compose.

### 3. Dataset and methodology

- Explain that the dashboard does not load or rewrite source data.
- Describe the upstream transaction and anomaly ingestion boundary.

### 4. System architecture

- Walk through CSV preparation, Oracle PDB `ecom_pdb`, `ANOMALY_PKG`,
  `ANOMALY_FLAGS`, `AUDIT_LOG`, the scheduler, Streamlit, and Docker.
- Use the generated architecture and pipeline diagrams.

### 5. Database design

- Describe the nine source tables and the two extension tables.
- Explain the order-item composite key and foreign-key relationships.
- Show the ERD with a caveat that the diagram should be checked against the
  current DDL before final submission.

### 6. PL/SQL anomaly-detection engine

- Explain the package entry point `ANOMALY_PKG.RUN_ALL_DETECTIONS`.
- Describe the use of `NOT EXISTS` before inserting a matching finding.
- Explain that the dashboard never runs or commits the detection package.
- Explain that the checked-in package source contains all eight rules and
  should be compiled in a disposable schema before deployment.

### 7. The eight anomaly rules

| Rule | Severity | Brief explanation |
|---|---|---|
| `ANOM_PAY_MISMATCH` | Critical | Payment total differs from item price plus freight by more than BRL 0.01. |
| `ANOM_LATE_SHIPMENT` | High | Carrier handoff occurs after a seller's item shipping deadline. |
| `ANOM_LATE_DELIVERY` | High | Customer delivery is after the estimated date. |
| `ANOM_MISSING_DELIVERY` | High | Delivery is missing after the estimated date and historical reference date. |
| `ANOM_DUPLICATE_REVIEW` | Medium | More than one review is attached to an order. |
| `ANOM_MISSING_CATEGORY` | Medium | A product category is missing or does not resolve. |
| `ANOM_FREIGHT_OUTLIER` | Medium | Item freight exceeds the implemented BRL 33.255 threshold. |
| `ANOM_SELLER_RISK` | High | Seller late rate is at/above the 90th percentile with at least 20 eligible pairs. |

Explain that these rules identify analytical findings, not confirmed fraud.

### 8. Audit and investigation workflow

- Show how new flags are written to `ANOMALY_FLAGS` and insert events to
  `AUDIT_LOG`.
- Mention the payment audit trigger.
- Demonstrate current status visibility for open findings.
- Explain that status updates are performed upstream and are not available in
  the dashboard.

### 9. Streamlit dashboard

- Demonstrate automatic 30-second refresh, KPIs, rule counts, severity,
  status, recent order/seller
  evidence, and audit activity.
- Show the implemented order, payment, shipment, anomaly, seller,
  investigation, audit, and report pages.
- Use the live dashboard, not the old saved screenshot.

### 10. Docker deployment

- Show the root Compose context (`./innovation`), `.env` loading, port 8501,
  host access to Oracle, and restart policy.
- Show environment-variable names only. Do not display `.env` or its
  password.
- Explain the port-8501 conflict if the older `innovation` Compose service is
  still running.

### 11. Results and evaluation

Use the fresh read-only results checked on 2026-12-10:

- 46,719 flags; 26,000 affected orders; 2,067 affected sellers.
- Severity: 930 Critical, 33,459 High, and 12,330 Medium.
- Rule counts: 930 payment mismatch; 10,754 late shipment; 20,894 late
  delivery; 1,729 missing delivery; 243 duplicate review; 1,473 missing
  category; 10,614 freight outlier; and 82 seller risk.
- All current flags have status `new`.
- Audit totals currently query to 46,719 `INSERT` and 22,383
  `UPDATE_SEVERITY` rows; explain that this differs from an earlier handover
  and that the severity-update producer remains undocumented.

### 12. Limitations and future improvements

- Compile and validate the checked-in PL/SQL source in a disposable schema.
- Run the SQL test suite on a disposable database.
- Report benchmark results from the disposable-schema timing script, including
  iteration count and host/database details.
- Add named-user investigation assignment if required by a future scope.

## Safe demonstration sequence

1. Confirm Oracle and the already-running dashboard are available. If port
   8501 is already occupied by the existing application, reuse it rather than
   starting a second Compose stack.
2. Open `http://localhost:8501`. Confirm that the dashboard is read-only and
   does not expose a detection action.
3. Show the live refresh timestamp, overview totals, and explain that the
   dashboard only reads upstream-managed records.
4. Show the eight rule counts, severity distribution, and investigation
   status.
5. Show recent findings. Scroll the table horizontally to demonstrate order,
   seller, and evidence fields without changing any record.
6. Show the audit summary and latest audit rows.
7. If database access is available, show read-only scheduler status/history
   and package validity. Do not execute the job or package.
8. Show the Docker configuration and environment-variable names, keeping
   `.env` contents hidden.
9. Close by stating that the dashboard is read-only and that upstream systems
   own transaction ingestion and anomaly generation.

## Presentation artifact status

The presentation and report are generated by
`scripts/build_project_artifacts.py`. Re-run the script after changing the
presentation content.
