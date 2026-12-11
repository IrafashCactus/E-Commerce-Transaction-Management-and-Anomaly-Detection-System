# E-Commerce Transaction Management and Anomaly Detection System

## Project overview

This project provides a live, read-only monitoring dashboard over Oracle transaction and anomaly tables. It displays current orders, payments, shipment and delivery status, anomaly findings, seller risk, and audit activity without modifying the database. Transaction ingestion and anomaly generation remain the responsibility of upstream systems.

The dashboard refreshes every 30 seconds and uses an Oracle read-only session. The existing database is never changed by the application.

## Problem statement and objectives

E-commerce order, payment, product, seller, delivery, and review data are distributed across related records. Inconsistent totals, delayed or missing fulfilment information, incomplete product classification, and seller delivery patterns can be difficult to review manually.

The project objectives are to:

1. Organize the supplied CSV data in a relational Oracle schema.
2. Present live transaction and anomaly data through a read-only dashboard.
3. Show findings with rule, severity, status, order/seller reference, timestamp, and evidence.
4. Preserve visibility of the upstream audit trail.
5. Provide live summary counts, rule distribution, recent findings, and audit activity.
6. Demonstrate deployment of the dashboard using Docker Compose.

## Dataset and methodology

The source is the public Brazilian E-Commerce dataset by Olist on Kaggle. Its records span 2016-2018. See [the dataset card](data/dataset_card.md) for source checks and known quality issues.

The raw CSV files are retained under `data/raw/`. Derived files include a timestamp-normalized orders file and geolocation data aggregated by ZIP prefix. The repository includes a reproducible, transactional CSV loader in [scripts/load_data.py](scripts/load_data.py). It validates source columns and counts, loads tables in dependency order, and requires `--reset` before truncating existing data. See [data-loading documentation](docs/pipeline/data_loading_documentation.md).

## Architecture

```text
Olist CSV files
    | manual SQL Developer import and Python data preparation
    v
Oracle PDB: ecom_pdb
    |-- source tables: CUSTOMERS, SELLERS, PRODUCTS,
    |   PRODUCT_CATEGORIES, GEOLOCATION, ORDERS, ORDER_ITEMS,
    |   PAYMENTS, REVIEWS
    |-- ANOMALY_PKG -> ANOMALY_FLAGS
    |-- audit trigger/package activity -> AUDIT_LOG
    |-- JOB_NIGHTLY_ANOMALY (Oracle Scheduler)
    v
Streamlit dashboard (innovation/app.py)
    | Python oracledb + pandas
    v
Docker Compose on host port 8501
```

The ERD is available at [docs/design/erd.png](docs/design/erd.png). Current architecture and pipeline diagrams are stored under [docs/design/](docs/design/) and [docs/pipeline/](docs/pipeline/).

## Database structure

The schema has eleven tables:

| Group | Tables | Purpose |
|---|---|---|
| Source data | `CUSTOMERS`, `SELLERS`, `PRODUCTS`, `PRODUCT_CATEGORIES`, `GEOLOCATION`, `ORDERS`, `ORDER_ITEMS`, `PAYMENTS`, `REVIEWS` | Normalized historical e-commerce records and relationships |
| Findings | `ANOMALY_FLAGS` | One row per recorded order- or seller-level finding |
| Audit | `AUDIT_LOG` | Timestamped activity records and finding-insert history |

Primary and foreign keys are defined in [database/setup/02_create_tables.sql](database/setup/02_create_tables.sql). [database/setup/03_create_constraints_indexes.sql](database/setup/03_create_constraints_indexes.sql) creates reporting indexes and a unique natural-key index. The [data dictionary](docs/design/data_dictionary.md) describes the logical schema.

## Anomaly detection rules

The deployed `ANOMALY_PKG` currently implements eight rules. The live package source and current flag counts were checked read-only on 2026-12-10.

| Rule | Severity | Implemented condition |
|---|---|---|
| `ANOM_PAY_MISMATCH` | Critical | The sum of an order's payments differs by more than BRL 0.01 from the sum of item prices and freight. Orders without payment or item rows are skipped. |
| `ANOM_LATE_SHIPMENT` | High | A seller's carrier handoff is later than an item's shipping deadline; canceled and unavailable orders are excluded. Findings are grouped by order and seller. |
| `ANOM_LATE_DELIVERY` | High | The customer delivery timestamp is later than the estimated delivery timestamp, when both are present. |
| `ANOM_MISSING_DELIVERY` | High | The customer delivery timestamp is missing, the estimated date precedes the dataset reference date (the maximum purchase timestamp), and the order is not canceled, unavailable, or delivered. |
| `ANOM_DUPLICATE_REVIEW` | Medium | More than one review row is associated with an order. |
| `ANOM_MISSING_CATEGORY` | Medium | An order item references a product with a missing category or a category that does not resolve to `PRODUCT_CATEGORIES`. Findings are grouped by order and seller. |
| `ANOM_FREIGHT_OUTLIER` | Medium | An item's freight value exceeds the implementation threshold of BRL 33.255. Findings are grouped by order and seller. |
| `ANOM_SELLER_RISK` | High | A seller's late-shipment rate is at or above the 90th percentile among sellers with at least 20 eligible seller-order pairs. |

The package checks for an existing finding with the same rule and order/seller identity before inserting. A function-based unique index also protects the natural key, including seller-only findings.

## Detection and transaction workflow

1. The dashboard reads summary and recent-row data from Oracle.
2. An analyst can request detection using the sidebar button. The app invokes `ANOMALY_PKG.RUN_ALL_DETECTIONS`.
3. Upstream processing calculates findings and inserts new flags and their `INSERT` audit entries.
4. The dashboard does not run or commit the package.
5. The Oracle Scheduler job `JOB_NIGHTLY_ANOMALY` may be managed by the upstream database process.

The dashboard never invokes the detection package, and no baseline records were modified.

## Audit trail

The package writes an `AUDIT_LOG` `INSERT` row when it adds an anomaly flag and a `UPDATE_STATUS` row when an investigation status changes. `TRG_AUDIT_PAYMENTS` records payment insert, update, and delete operations.

## Streamlit dashboard

The implemented dashboard in [innovation/app.py](innovation/app.py) displays:

- Total flags, affected orders, affected sellers, and audit-entry KPIs.
- Counts by all eight rules, severity distribution, and investigation status.
- Up to 25 recent findings, including order and seller IDs and the `DETAILS` evidence column.
- Audit action summaries and up to 15 recent audit rows.
- A button to invoke the Oracle detection package.

The Streamlit application includes order, payment, shipment/delivery, anomaly, seller, investigation, audit, and reporting pages. Every page is read-only. Shared database access and queries are implemented in [innovation/db_connection.py](innovation/db_connection.py) and [innovation/queries.py](innovation/queries.py).

## Docker deployment

Docker Desktop must be running, and the Oracle listener/PDB must be reachable from the Docker host. From the repository root:

```powershell
docker compose -f docker-compose.yml config --quiet
docker compose -f docker-compose.yml build anomaly-dashboard
docker compose -f docker-compose.yml up -d anomaly-dashboard
docker compose -f docker-compose.yml ps
```

Open `http://localhost:8501`. The root Compose file builds from `./innovation`, loads `./innovation/.env`, maps port 8501, and uses `host.docker.internal` for Oracle access.

Create `innovation/.env` locally with these keys; replace the password placeholder locally and never commit or paste the real value:

```dotenv
DB_USER=irafasha
DB_PASS=<your Oracle password>
DB_DSN=host.docker.internal:1521/ecom_pdb
```

The root `.gitignore` and `innovation/.dockerignore` exclude `.env`. The application requires `DB_PASS`; it has no default password. Do not run both the root Compose stack and the existing `innovation/docker-compose.yml` stack on port 8501 at the same time.

## Read-only behavior

- The application starts each Oracle transaction with `SET TRANSACTION READ ONLY`.
- The dashboard does not invoke `ANOMALY_PKG.RUN_ALL_DETECTIONS`.
- Investigation status changes are not performed by the dashboard.
- The application does not execute `INSERT`, `UPDATE`, `DELETE`, `TRUNCATE`, or DDL.
- A database user granted only `SELECT` access is recommended for defense in depth.

## Testing and verification

Checks completed before this correction:

- Docker Compose configuration validation passed.
- Docker image build passed.
- Python `compileall` and `pip check` passed in the image.
- Oracle package and body reported `VALID`; `USER_ERRORS` returned no package compilation errors.
- Read-only Oracle queries confirmed the current anomaly totals, rule counts, severity counts, audit action counts, and scheduler history.
- The running Streamlit app returned HTTP 200 at `/` and `/_stcore/health`; the browser rendered the dashboard.

The SQL tests under `tests/` now exercise all eight rules, duplicate suppression,
status updates, payment validation/audit behavior, order constraints, triggers,
and scheduler configuration. They must be run against a disposable empty
schema; they have not been executed against the established database.

Phase VI adds isolated weekday/holiday enforcement, autonomous auditing,
compound/simple triggers, role separation, SQL injection testing, SQL Trace,
and TKPROF evidence. Run `database/setup/run_phase6_setup.sql` from the
repository root, then `tests/run_phase6_tests.sql`.

## Verified results

Fresh read-only queries against the connected Oracle database on 2026-12-10 returned:

| Measure | Current value |
|---|---:|
| Anomaly flags | 46,719 |
| Affected orders | 26,000 |
| Affected sellers | 2,067 |
| Critical | 930 |
| High | 33,459 |
| Medium | 12,330 |
| Flags with status `new` | 46,719 |

| Rule | Current flags |
|---|---:|
| `ANOM_PAY_MISMATCH` | 930 |
| `ANOM_LATE_SHIPMENT` | 10,754 |
| `ANOM_LATE_DELIVERY` | 20,894 |
| `ANOM_MISSING_DELIVERY` | 1,729 |
| `ANOM_DUPLICATE_REVIEW` | 243 |
| `ANOM_MISSING_CATEGORY` | 1,473 |
| `ANOM_FREIGHT_OUTLIER` | 10,614 |
| `ANOM_SELLER_RISK` | 82 |

The earlier audit query returned 46,719 `INSERT` rows and 22,383 legacy
`UPDATE_SEVERITY` rows. The checked-in source does not define a
`UPDATE_SEVERITY` producer; do not treat those legacy rows as a current
application feature.

The scheduler is enabled and scheduled daily. Its history showed a `SUCCEEDED` run on 2026-12-03 with a 21-second duration; this single recorded success does not establish that every daily execution has succeeded. The next scheduled time reported by Oracle was 2026-12-11 02:00 (+02:00).

## Limitations and reconciliation items

- The checked-in anomaly package source now contains all eight rules and an investigation-status procedure. Compile it in a disposable schema before applying it to an established database.
- The checked-in source and test suite must be compiled and executed on a disposable Oracle schema before deployment.
- Live operation depends on upstream systems continuing to insert or update transaction and anomaly records.
- The dashboard does not generate anomaly findings itself.
- A reproducible benchmark is available for a separate disposable schema in [scripts/benchmark_anomaly_detection.py](scripts/benchmark_anomaly_detection.py).
- The saved dashboard screenshot may reflect older counts. Use the live dashboard or fresh read-only queries for current evidence.
- Presentation and report assets are generated by [scripts/build_project_artifacts.py](scripts/build_project_artifacts.py).

## Suggested demonstration

Use the sequence in [docs/presentation/presentation_outline.md](docs/presentation/presentation_outline.md). Keep the demo read-only: show live refresh, rule/severity/status summaries, recent evidence, audit activity, and Docker configuration. Confirm there is no detection or status-update control in the dashboard.
