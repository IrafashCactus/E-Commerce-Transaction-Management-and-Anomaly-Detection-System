# E-Commerce Transaction Management and Anomaly Detection System

## Project overview

This academic project models and analyzes the historical Brazilian Olist e-commerce dataset using Oracle AI Database 26ai Free, SQL/PL/SQL, Python, Streamlit, and Docker. It normalizes transaction data into relational tables, applies database-side rules to identify unusual records, stores findings in `ANOMALY_FLAGS`, and records related activity in `AUDIT_LOG`.

This is a retrospective analysis of historical data, not a live production transaction-monitoring service. The latest purchase timestamp in the connected database is 2018-10-17.

## Problem statement and objectives

E-commerce order, payment, product, seller, delivery, and review data are distributed across related records. Inconsistent totals, delayed or missing fulfilment information, incomplete product classification, and seller delivery patterns can be difficult to review manually.

The project objectives are to:

1. Organize the supplied CSV data in a relational Oracle schema.
2. Express explainable anomaly rules in PL/SQL.
3. Persist findings with rule, severity, status, order/seller reference, timestamp, and evidence.
4. Preserve an audit trail for anomaly inserts and selected data changes.
5. Provide a Streamlit dashboard for reviewing summary counts, rule distribution, recent findings, and audit activity.
6. Demonstrate deployment of the dashboard using Docker Compose.

## Dataset and methodology

The source is the public Brazilian E-Commerce dataset by Olist on Kaggle. Its records span 2016-2018. See [the dataset card](data/dataset_card.md) for source checks and known quality issues.

The raw CSV files are retained under `data/raw/`. Derived files include a timestamp-normalized orders file and geolocation data aggregated by ZIP prefix. The repository does not currently contain a reproducible, end-to-end loader for every source table; the documented historical workflow used SQL Developer imports and a Python helper for reviews. See [data-loading documentation](docs/pipeline/data_loading_documentation.md) before considering any reload.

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

The ERD is available at [docs/design/erd.png](docs/design/erd.png). The architecture and pipeline PNG files are currently empty; the text diagram above describes the verified implementation.

## Database structure

The schema has eleven tables:

| Group | Tables | Purpose |
|---|---|---|
| Source data | `CUSTOMERS`, `SELLERS`, `PRODUCTS`, `PRODUCT_CATEGORIES`, `GEOLOCATION`, `ORDERS`, `ORDER_ITEMS`, `PAYMENTS`, `REVIEWS` | Normalized historical e-commerce records and relationships |
| Findings | `ANOMALY_FLAGS` | One row per recorded order- or seller-level finding |
| Audit | `AUDIT_LOG` | Timestamped activity records and finding-insert history |

Primary and foreign keys are defined in [database/setup/02_create_tables.sql](database/setup/02_create_tables.sql). The separate constraints/indexes script is a note, not an executable index migration. The [data dictionary](docs/design/data_dictionary.md) describes the logical schema.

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

The package checks for an existing finding with the same rule and order/seller identity before inserting. This is a `NOT EXISTS` check, not a unique constraint on that natural key; simultaneous runs may still require database-level concurrency protection.

## Detection and transaction workflow

1. The dashboard reads summary and recent-row data from Oracle.
2. An analyst can request detection using the sidebar button. The app invokes `ANOMALY_PKG.RUN_ALL_DETECTIONS`.
3. The package calculates findings and inserts new flags and their `INSERT` audit entries. The package itself does not commit.
4. The application commits after a successful procedure call and attempts rollback after an exception. It reports when a rollback cannot be confirmed.
5. The Oracle Scheduler job `JOB_NIGHTLY_ANOMALY` is enabled with a daily `02:00` schedule.

The button was not used during the verification in this repository handover; no detection job was rerun and no baseline records were modified.

## Audit trail

The package writes an `AUDIT_LOG` `INSERT` row when it adds an anomaly flag. `TRG_AUDIT_PAYMENTS` records payment insert, update, and delete operations. The live database also contains `UPDATE_SEVERITY` audit rows, but their producer was not found in the checked-in source files; document or reconcile that provenance before relying on it as an implemented feature.

## Streamlit dashboard

The implemented dashboard in [innovation/app.py](innovation/app.py) displays:

- Total flags, affected orders, affected sellers, and audit-entry KPIs.
- Counts by all eight rules, severity distribution, and investigation status.
- Up to 25 recent findings, including order and seller IDs and the `DETAILS` evidence column.
- Audit action summaries and up to 15 recent audit rows.
- A button to invoke the Oracle detection package.

The files under `innovation/pages/`, `innovation/services/`, `innovation/db_connection.py`, and `innovation/queries.py` are placeholders. Streamlit may show their page names in navigation, but those pages/services are not implemented. Do not describe the project as having functioning order, payment, shipment, seller-analysis, investigation, or reporting sub-pages.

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

## Testing and verification

Checks completed on 2026-12-10:

- Docker Compose configuration validation passed.
- Docker image build passed.
- Python `compileall` and `pip check` passed in the image.
- Oracle package and body reported `VALID`; `USER_ERRORS` returned no package compilation errors.
- Read-only Oracle queries confirmed the current anomaly totals, rule counts, severity counts, audit action counts, and scheduler history.
- The running Streamlit app returned HTTP 200 at `/` and `/_stcore/health`; the browser rendered the dashboard.

The SQL files under `tests/` are not a complete automated test suite: most are placeholders, and `test_anomaly_detection.sql` only inspects package source for `NOT EXISTS`. No full detection run was used as a test.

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

The current audit query returned 46,719 `INSERT` rows and 22,383 `UPDATE_SEVERITY` rows (69,102 total). This differs from an earlier project handover total; the values above are the fresh query results and the `UPDATE_SEVERITY` source still needs documentation.

The scheduler is enabled and scheduled daily. Its history showed a `SUCCEEDED` run on 2026-12-03 with a 21-second duration; this single recorded success does not establish that every daily execution has succeeded. The next scheduled time reported by Oracle was 2026-12-11 02:00 (+02:00).

## Limitations and reconciliation items

- The deployed Oracle package is valid and contains all eight rules, but the modified workspace copy [plsql/packages/anomaly_pkg_body.sql](plsql/packages/anomaly_pkg_body.sql) contains only five rule references. Reconcile the checked-in source against the deployed object before using it to recreate or compile the package. Database package files were not changed during this handover.
- The `NOT EXISTS` duplicate check does not by itself prevent races between simultaneous detection runs.
- The complete source-data import is not reproducible from the SQL files. `database/setup/04_load_data.sql` documents manual imports; `scripts/load_reviews.py` truncates `REVIEWS` before loading and must not be run against the established database without explicit authorization.
- Data-loading, query, service, ancillary PL/SQL, and test placeholders remain. There is no reproducible performance benchmark.
- Several committed presentation assets are empty files, and the saved dashboard screenshot shows older, different counts. Do not use them as evidence of current results.
- `docs/presentation/final_presentation.pptx` and `docs/phase6_report.pdf` are empty. A current presentation outline and safe demonstration sequence are provided in [docs/presentation/presentation_outline.md](docs/presentation/presentation_outline.md).
- The root `docker-compose.yml` is currently untracked in Git. Add it to version control if it is intended to be part of the submitted project.

## Suggested demonstration

Use the sequence in [docs/presentation/presentation_outline.md](docs/presentation/presentation_outline.md). Keep the demo read-only: show the existing dashboard, rule/severity/status summaries, recent evidence, audit activity, and Docker configuration. Do not press **Run Anomaly Detection** during the demo.
