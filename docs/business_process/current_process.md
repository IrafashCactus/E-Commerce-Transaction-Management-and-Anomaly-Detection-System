# Current process represented by the project

## Context

The project is built around a historical public dataset, not a connection to a
live store, payment processor, carrier, or customer-support system. The Olist
records are supplied as CSV files and are loaded into Oracle for retrospective
analysis.

## Current workflow in this repository

1. Prepare or inspect the CSV files using the scripts under `scripts/`.
2. Load source tables into the `ecom_pdb` Oracle PDB. The documented historical
   method used SQL Developer for most tables and a Python helper for reviews.
3. Run database queries or `ANOMALY_PKG.RUN_ALL_DETECTIONS` against the loaded
   rows.
4. Review saved anomaly flags and audit entries through SQL or the Streamlit
   dashboard.

The repository does not implement a live ingestion integration or an
end-to-end automated reload. The process diagrams in this project describe an
academic target workflow and should not be presented as evidence of a
production integration.
