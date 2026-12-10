# Data loading and preparation

## Source data

The project uses the public Olist Brazilian e-commerce CSV files in
`data/raw/`. The source files cover historical activity through 2018; the
latest purchase timestamp observed in the connected Oracle database is
2018-10-17.

## Preparation files

- `scripts/data_check.py` reports raw CSV row counts, missing values,
  duplicates, payment mismatches, and delivery checks. It contains a
  machine-specific absolute data path and should be made portable before
  reuse on another machine.
- `scripts/clean_orders.py` normalizes the order timestamp columns and writes
  `data/raw/olist_orders_dataset_clean.csv`.
- `scripts/clean_geolocation.py` groups raw geolocation rows by ZIP prefix,
  averages latitude/longitude, and writes
  `data/raw/olist_geolocation_dataset_clean.csv`.

These scripts were inspected but not run during verification; source files
and database records were left unchanged.

## Historical loading method

The repository records that most source tables were loaded through Oracle
SQL Developer's Data Import Wizard. Reviews were handled by
`scripts/load_reviews.py`, which uses Python and `python-oracledb`.
`database/setup/04_load_data.sql` is a note describing this process, not a
reproducible loader. There is no single script that creates and reloads all
nine source tables from the CSV files.

## Important safety warning

`scripts/load_reviews.py` truncates `REVIEWS` before inserting CSV rows and
continues after individual row errors. It is destructive and can leave an
incomplete load. Do not run it against the established database without
explicit authorization and a reviewed recovery plan. The connection
password is read from the `DB_PASS` environment variable; do not put a
credential back into the script.

## Verification status and gaps

`database/setup/05_verify.sql` is currently a placeholder, and the tests do
not verify loaded row counts. Use read-only SQL queries to verify table
counts and relationships after any separately authorized load. Do not use
the dashboard's detection button as a data-loading test.
