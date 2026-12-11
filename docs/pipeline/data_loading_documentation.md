# Data loading and preparation

## Source data

The project uses the public Olist Brazilian e-commerce CSV files in
`data/raw/`. The source files cover historical activity through 2018; the
latest purchase timestamp observed in the connected Oracle database is
2018-10-17.

## Preparation files

- `scripts/data_check.py` reports raw CSV row counts, missing values,
  duplicates, payment mismatches, and delivery checks.
- `scripts/clean_orders.py` normalizes the order timestamp columns and writes
  `data/raw/olist_orders_dataset_clean.csv`.
- `scripts/clean_geolocation.py` groups raw geolocation rows by ZIP prefix,
  averages latitude/longitude, and writes
  `data/raw/olist_geolocation_dataset_clean.csv`.

The preparation scripts above were inspected but not run during this review
load. The raw CSV stayed unchanged; review records were added only to the new
staging table, and existing source rows were left untouched.

## Reproducible loading

`scripts/diagnose_reviews.py` reports logical CSV records and review-field
quality without modifying the source. `scripts/load_reviews_stage.py` parses
the raw reviews CSV with Python's UTF-8 CSV reader and appends every record to
`REVIEWS_LOAD_STAGE_CSV`. SQL*Loader was tested but rejected this file's
inconsistent quote/enclosure cases, so `database/setup/03_load_reviews.sql`
uses the tested Python fallback. The SQL*Loader control file remains as the
documented configuration for well-formed input.

After staging, `scripts/load_data.py` loads the remaining source CSV files in
foreign-key dependency order and inserts one canonical row per distinct
`review_id` into `REVIEWS`, which has a primary key on that column. Duplicate
raw review records remain in staging for auditing and anomaly detection. The
loader commits once and verifies expected row counts and relationships. It reads
`DB_USER`, `DB_PASS`, and `DB_DSN` from the process environment or ignored
`innovation/.env`.

```powershell
python scripts/load_data.py --verify-only
python scripts/diagnose_reviews.py
python scripts/load_reviews_stage.py --dsn localhost:1521/ecom_pdb
python scripts/load_data.py
```

The loader refuses to run when any source table contains rows. It never
updates or deletes existing source data. It rolls back the complete transaction
if an insert or verification fails. `scripts/load_reviews.py` remains a
backward-compatible entry point to the same loader.

`tests/verify_reviews_load.sql 99224` compares raw logical-record count with
the staging count and verifies score ranges, IDs, quote/comma preservation,
UTF-8 sample text, duplicates, and anomaly audit rows. The current local PDB
contains 98,410 `REVIEWS` rows (all distinct raw review IDs) and 99,224 staging
rows (all raw records).

## Important safety warning

The loader has no reset option and refuses to run when existing source tables
contain rows. The connection password is read from `DB_PASS`; do not put a
credential into the script.

## Verification status and gaps

`database/setup/05_verify.sql` verifies expected source-table counts and
order-item relationships. The Python loader performs the same checks after
a load. Do not use the dashboard's detection button as a data-loading test.

## Performance benchmark

Run `scripts/benchmark_anomaly_detection.py` only against a disposable schema:

```powershell
python scripts/benchmark_anomaly_detection.py --confirm-disposable --iterations 3
```

The script clears anomaly findings and their audit rows before each measured
run, commits each run, and reports minimum, median, and maximum elapsed time.
It does not benchmark an established database.
