<!-- Name: IRAFASHA Schadrack
Student ID: 20251SEN246
Group: B
Project: E-Commerce Transaction Management and Anomaly Detection System -->

## Data Quality and Load Verification — REVIEWS

The raw Olist reviews file contains 99,224 logical records across 104,720
physical lines. The CSV parser read all seven fields in every record using
UTF-8. There are 3,852 multi-line comments, 14,447 comments containing commas,
172 containing embedded double quotes, 22,658 comments containing non-ASCII
text, and 87,656 missing titles. All scores
are in the range 1–5, all dates match `YYYY-MM-DD HH24:MI:SS`, and the longest
comment is 208 characters. The raw file has 789 duplicate `review_id` groups.
The Row D example ending in `ao ligar na Centr:` is absent from this copy of
the source; one different message ends in a colon and 15 messages have an odd
number of double-quote characters. These are flagged as potential review
anomalies; informal punctuation alone is not treated as proof of truncation.

The SQL*Loader control file uses `OPTIONS (SKIP=1, ERRORS=1000, DIRECT=TRUE)`,
`CHARACTERSET UTF8`, comma delimiters, and `OPTIONALLY ENCLOSED BY '"'`.
Optional enclosure is needed for commas and line breaks inside quoted comments;
`CHAR(4000)` provides a wide input buffer; UTF-8 preserves Portuguese accents.
SQL*Loader rejected inconsistent quote/enclosure cases with
`second enclosure string not present` and reached its error limit after loading
7,666 rows. The tested fallback uses Python's UTF-8 CSV parser and appends all
99,224 rows to `REVIEWS_LOAD_STAGE_CSV`. The existing `IRAFASHA.REVIEWS` table
contains all 98,410 distinct raw IDs and remains unchanged.

Verification compares the source diagnostic count (99,224) with staging rows,
checks null IDs and invalid scores, and spot-checks commas, quotes, accented
text, and sample rows A–C. Actual results are parity 99,224/99,224; null IDs
0; invalid scores 0; accent match 4; Row A=1; Row B=1; Row C=1; Row D=0;
comments over 255 characters 0; duplicate ID groups 789. The duplicate check
shows those source duplicates; staging record numbers themselves are unique.
The anomaly procedure appended order-level duplicate findings for 1,412 orders
with full duplicate-ID evidence, plus 16 truncation candidates. Each new
finding has an audit record carrying the actor and timestamp. The local PDB
run record shows 1,412 initial duplicate flags, 1,412 aggregate evidence
flags, and 16 truncation flags (2,840 audit rows across the two procedure
runs). Attach
screenshots with `ECOM_PDB` visible for the row-count, quality checks, and
anomaly-flag output (for example `REVIEWS_ECOM_PDB_row_count.png`,
`REVIEWS_ECOM_PDB_quality_checks.png`, and
`REVIEWS_ECOM_PDB_anomaly_flags.png`).

The raw CSV was never modified. The Row D defect described in the supplied
example is not present in the actual file examined; any detected candidates
are retained and flagged for reviewer disposition, not corrected.
