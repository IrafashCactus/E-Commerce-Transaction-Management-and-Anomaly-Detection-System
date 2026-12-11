## 3. Data Quality Check (Raw source counts)
*These counts were computed from the raw CSV files using `scripts/data_check.py`; they describe source quality, not the current Oracle table counts. Derived preparation files exist: `olist_orders_dataset_clean.csv` normalizes timestamps, and `olist_geolocation_dataset_clean.csv` aggregates points by ZIP prefix. The original source CSVs remain in `data/raw/`.*

### 3.1 Row Counts
| Table | Rows | Columns |
| :--- | :--- | :--- |
| customers | 99,441 | 5 |
| sellers | 3,095 | 4 |
| products | 32,951 | 9 |
| orders | 99,441 | 8 |
| order_items | 112,650 | 7 |
| payments | 103,886 | 5 |
| reviews | 99,224 | 7 |
| geolocation | 1,000,163 | 5 |
| categories | 71 | 2 |

### 3.2 Missing Values
*   **products:** 610 missing `product_category_name`, 610 missing name/description lengths, 2 missing dimensions.
*   **orders:** 160 missing `order_approved_at`, 1,783 missing `order_delivered_carrier_date`, 2,965 missing `order_delivered_customer_date`.
*   **reviews:** 87,656 missing `review_comment_title`, 58,247 missing `review_comment_message`.

### 3.3 Duplicates
*   **geolocation:** 261,831 duplicate rows (multiple points per zip code).

### 3.4 Critical Anomaly Counts (For Phase 1/2 Defense)
*   **Non-positive payments:** 9 orders (payment_value ≤ 0).
*   **Payment mismatches:** 380 orders (0.38% of 99,440 total orders). 
    *   Breakdown: Credit Card (340), Boleto (29), Voucher (11), Debit Card (10).
*   **Late deliveries:** 7,827 orders delivered after the estimated date.
*   **Missing delivery dates:** 8 orders marked 'delivered' with no delivery timestamp.

### 3.5 Order Statuses (For Exclusions)
*   delivered (96,478), shipped (1,107), canceled (625), unavailable (609), invoiced (314), processing (301), created (5), approved (2).

## 4. Dataset identity

- Source: [Brazilian E-Commerce Public Dataset by Olist](https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce)
- Licence: CC BY-NC-SA 4.0 as listed on the Kaggle dataset page.
- Raw file size: approximately 137.66 MB.
- Records: 2016-2018.
- Data is used for academic analysis and demonstration only.

## 5. Cleaning and quality results

| Measure | Before cleaning | After cleaning |
|---|---:|---:|
| Orders | 99,441 | 99,441 |
| Order items | 112,650 | 112,650 |
| Payments | 103,886 | 103,886 |
| Reviews | 99,224 raw records | 98,410 distinct review IDs in REVIEWS; all 99,224 rows retained in staging |
| Geolocation rows | 1,000,163 | 19,015 |

Issues:

- Missing product category and product dimensions.
- Missing order approval, carrier, and customer delivery timestamps.
- Missing review comments.
- Duplicate geolocation rows.
- Timestamp fields stored as text in raw CSV files.
- Numeric fields require explicit Oracle conversion.
- No existing source rows are modified by the workflow implementation.

## Data Quality Issues — olist_order_reviews_dataset.csv

The diagnostic was generated from the original file with
`python scripts/diagnose_reviews.py`. CSV parsing used UTF-8 and preserved
quoted fields containing commas and embedded line breaks. Counts below refer
to data records (the header is excluded), except the physical-line count.

| # | Issue | Count | Handling |
|---:|---|---:|---|
| 1 | Physical lines vs logical records | 104,720 lines; 99,224 records | Parse as RFC-style quoted CSV records; do not split on physical lines. |
| 2 | Multi-line review comments | 3,852 records | SQL*Loader optionally-enclosed fields allow line breaks inside quoted comments. |
| 3 | Comments containing a comma | 14,447 records | Preserve the whole optionally-enclosed field. |
| 4 | Comments containing an embedded double quote | 172 records | SQL*Loader CSV enclosure handling; verify loaded quote characters. |
| 5 | Inconsistent or unbalanced comment quoting | 15 odd-quote comments; 0 structurally unclosed CSV records | Keep parsed values unchanged and flag odd quote counts as potential anomalies for review. |
| 6 | Accented/non-ASCII comment text | 22,658 records | Read as UTF-8 and load with SQL*Loader `CHARACTERSET UTF8` or the Python UTF-8 fallback. |
| 7 | Missing `review_comment_title` | 87,656 records | Load as `NULL`; do not invent a title. |
| 8 | Long comments | 0 over 255; 0 over 1,000; max length 208 characters | Stage supports `VARCHAR2(4000)`; current source values fit below 255. |
| 9 | Truncated line / Row D sample | Row D exact sample absent; 1 comment ends with `:` | Do not rewrite the source. Treat colon-ending or unbalanced-quote comments as potential anomalies. |
| 10 | `review_score` null or outside 1–5 | 0 records | Keep a range check in the staging table and verify after load. |
| 11 | Duplicate `review_id` | 789 duplicate-ID groups (1,603 rows; 814 excess records) | Preserve all raw rows in `REVIEWS_LOAD_STAGE_CSV`; the existing `REVIEWS` primary key cannot represent duplicate IDs. |
| 12 | Bad date format | 0 creation dates; 0 answer timestamps | Parse with the explicit `YYYY-MM-DD HH24:MI:SS` mask. |

The current local `IRAFASHA.REVIEWS` table contains 98,410 rows, matching the
98,410 distinct review IDs in the raw file. A read-only comparison found no
missing or extra review IDs. The raw file has 99,224 records because it
contains 814 excess duplicate-ID records. The staging load is separate and
does not update, delete, truncate, or reload the existing `REVIEWS` table.
Its primary key cannot represent duplicate review IDs; staging preserves all
99,224 source records for exact row-count verification. `REVIEWS_LOAD_STAGE`
contains the incomplete rows from an SQL*Loader probe; the tested load and
verification target is the separate `REVIEWS_LOAD_STAGE_CSV` table. The
probe was not cleared because existing database data must not be deleted.

The raw CSV is never modified. Truncated rows are flagged, not rewritten.
Cleaning happens only in the load/cleaning script that writes to the REVIEWS
table (or a staging table), never to the source file.

Diagnostic output is saved in `docs/dataset_card_reviews_diagnostic.txt`.
