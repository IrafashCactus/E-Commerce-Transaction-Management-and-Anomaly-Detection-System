# E-Commerce Transaction Management and Anomaly Detection System

**Student:** IRAFASHA Schadrack (ID: 20251SEN246)  
**Course:** Database Development with PL/SQL (INSY 8311)  
**Instructor:** Eric Maniraguha  

## 1. Project Overview
This project designs and implements a database-driven system for e-commerce transactions. It normalizes raw e-commerce data into a 3NF Oracle schema and uses PL/SQL to detect suspicious, abnormal, or inconsistent records (anomalies) such as payment mismatches and late deliveries.

## 2. Data Source
Olist Brazilian E-Commerce Public Dataset (Kaggle). 
*   **Source:** https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce
*   **Size:** 9 CSV files, ~100,000 orders (2016–2018).
*   **Licence:** CC BY-NC-SA 4.0.
*   **Details:** See `data/dataset_card.md` for quality checks and schema details.

## 3. Phase I – Business Process Modeling
*   **Process Modeled:** Order Fulfillment and Anomaly Flagging Process
*   **Modeling Tool:** draw.io (diagrams.net)
*   **Published Diagram Link:** [https://viewer.diagrams.net/?tags=%7B%7D&lightbox=1&highlight=0000ff&edit=_blank&layers=1&nav=1&dark=auto#G12EL9N68xYNtwxG_dfGqb85h9q2TqcYqm](https://viewer.diagrams.net/?tags=%7B%7D&lightbox=1&highlight=0000ff&edit=_blank&layers=1&nav=1&dark=auto#G12EL9N68xYNtwxG_dfGqb85h9q2TqcYqm)
*   **Supporting Explanation:** [docs/business_process/business_process_explanation.pdf](docs/business_process/business_process_explanation.pdf)

## 4. Phase II – Data Normalization & Design
*   **Dataset Card:** [data/dataset_card.md](data/dataset_card.md)
*   **Normalization Walkthrough:** [docs/design/normalization.md](docs/design/normalization.md)
*   **Data Dictionary:** [docs/design/data_dictionary.md](docs/design/data_dictionary.md)
*   **ERD Diagram:** [docs/design/erd.png](docs/design/erd.png)

## 5. Phase III – Database (PDB) Creation
*   **Database Version:** Oracle Database 26ai
*   **PDB Name:** `ecom_pdb`
*   **User:** `irafasha`
*   **Proof of Creation:** [Link to PDB screenshot](docs/phase3_phase4_screenshots/pdb_connection.png)
*   **Commands Used:** `CREATE PLUGGABLE DATABASE ecom_pdb ADMIN USER irafasha IDENTIFIED BY "***" ROLES=(DBA);`

## 6. Phase IV – Tables and Data Loading
*   **Table Creation Script:** [sql/01_create_tables.sql](sql/01_create_tables.sql)
*   **Proof of Tables Created:** [Link to screenshot](docs/phase3_phase4_screenshots/tables_created.png)
*   **Data Loading Method:** SQL Developer Data Import Wizard & Python (`oracledb`) for the complex `reviews` table.
*   **Proof of Data Loaded:** [Link to screenshot](docs/phase3_phase4_screenshots/data_loaded.png)

### Final Row Counts (Validated)
| Table | Row Count |
| :--- | :--- |
| customers | 99,441 |
| sellers | 3,095 |
| products | 32,951 |
| product_categories | 71 |
| geolocation | 19,017 |
| orders | 99,441 |
| order_items | 112,650 |
| payments | 103,886 |
| reviews | 98,410 |

### Data Loading Challenges Overcome
*   **Geolocation:** The raw CSV had 1 million rows with duplicate zip codes. A Python script was used to aggregate by zip code before loading (reduced to 19,017 rows).
*   **Dates:** Oracle's default date format rejected the timestamps. We used `ALTER SESSION SET NLS_DATE_FORMAT` and the `YYYY-MM-DD HH24:MI:SS` format in the import wizard.
*   **Reviews:** The CSV had embedded newlines and blank dates. A Python script using `pandas` with `engine='python'` and a `try/except` block was used to safely load 98,410 rows.

## 7. Phase V & VI – PL/SQL Development & Advanced Programming
*   **Package:** `anomaly_pkg` (Contains functions for payment mismatch, late delivery, late shipment).
*   **Execution:** Running `anomaly_pkg.run_all_detections` found **7,461 anomalies** in the real data.
    *   `ANOM_LATE_DELIVERY`: 6,534
    *   `ANOM_LATE_SHIPMENT`: 617
    *   `ANOM_PAY_MISMATCH`: 310
*   **Triggers:** 
    *   `trg_block_nonpos_payment`: Prevents negative payments (tested successfully).
    *   `trg_audit_payments`: Records all payment changes in `audit_log`.
*   **Automation:** `JOB_NIGHTLY_ANOMALY` scheduled via `DBMS_SCHEDULER` to run daily at 02:00 AM.
*   **Screenshots:** [Phase 5 Detection](docs/phase5_detection.png), [Phase 6 Trigger Block](docs/phase6_trigger_block.png)


## 8. Planned Database & PL/SQL Features
*   **Database:** 11 tables in 3NF (e.g., `orders`, `payments`, `order_items`, `anomaly_flags`, `audit_log`).
*   **PL/SQL Package:** `anomaly_pkg` containing detection functions, cursor-based batch jobs, and hold/release procedures.
*   **Triggers:** Enforce data integrity (e.g., blocking negative payments) and write to the `audit_log`.

## 9. Innovation
An interactive Streamlit analytics dashboard connected live to the Oracle PDB. It displays anomaly KPIs and allows analysts to resolve flags (e.g., release or cancel held orders) by calling PL/SQL procedures.

## 10. Repository Structure
*   `data/` - Raw CSVs and dataset card.
*   `docs/` - Phase deliverables (research, business process, normalization, data dictionary).
*   `scripts/` - Python scripts for data quality checking.
*   `innovation/` - Streamlit app code and documentation.
