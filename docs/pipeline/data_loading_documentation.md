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

These scripts were inspected but not run during verification; source files
and database records were left unchanged.

## Reproducible loading

`scripts/load_data.py` validates the nine CSV files, loads them in
dependency order with `executemany`, commits once, and verifies expected
row counts and order-item relationships. It requires `DB_USER`, `DB_PASS`,
and `DB_DSN`.

```powershell
python scripts/load_data.py --verify-only
python scripts/load_data.py --reset
```

The `--reset` flag is intentionally required before any table is deleted.
The loader rolls back the complete transaction if an insert or verification
fails. `scripts/load_reviews.py` remains as a backward-compatible entry point
to the same loader; it no longer truncates or silently skips rows by itself.

## Important safety warning

Do not run `--reset` against an established database without explicit
authorization and a reviewed recovery plan. The connection password is read
from `DB_PASS`; do not put a credential into the script.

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
