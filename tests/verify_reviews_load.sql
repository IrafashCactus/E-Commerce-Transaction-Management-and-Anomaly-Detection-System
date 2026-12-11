-- Name: IRAFASHA Schadrack
-- Student ID: 20251SEN246
-- Group: B
-- Project: E-Commerce Transaction Management and Anomaly Detection System

-- Read-only verification for REVIEWS_LOAD_STAGE_CSV. Run from repository root:
-- sqlplus -L user@localhost:1521/ecom_pdb @tests/verify_reviews_load.sql 99224
-- Expected: 99,224 rows; 0 null IDs/scores; Row B=1; Row C=1; Row D=0;
-- messages over 255=0; 789 duplicate review_id groups; unique record numbers.

WHENEVER SQLERROR EXIT SQL.SQLCODE
SET SERVEROUTPUT ON
SET PAGESIZE 100
SET LINESIZE 220
SET VERIFY OFF
DEFINE EXPECTED_SOURCE_COUNT = &1

PROMPT Connected PDB (keep this visible in verification evidence)
SELECT SYS_CONTEXT('USERENV', 'CON_NAME') AS pdb_name FROM dual;

PROMPT A. CSV logical record count compared with loaded staging rows
SELECT &EXPECTED_SOURCE_COUNT AS csv_data_records,
       COUNT(*) AS staged_rows,
       COUNT(*) - &EXPECTED_SOURCE_COUNT AS difference
FROM reviews_load_stage_csv;

DECLARE
    v_actual NUMBER;
BEGIN
    SELECT COUNT(*) INTO v_actual FROM reviews_load_stage_csv;
    IF v_actual <> &EXPECTED_SOURCE_COUNT THEN
        RAISE_APPLICATION_ERROR(-20071, 'Raw CSV / stage count mismatch.');
    END IF;
END;
/

PROMPT B. Null review IDs (expected: 0)
SELECT COUNT(*) AS null_review_ids
FROM reviews_load_stage_csv
WHERE review_id IS NULL;

PROMPT C. Null or out-of-range review scores (expected: 0)
SELECT COUNT(*) AS invalid_review_scores
FROM reviews_load_stage_csv
WHERE review_score IS NULL OR review_score NOT BETWEEN 1 AND 5;

PROMPT D. Comments containing commas (expected: greater than 0)
SELECT COUNT(*) AS comments_with_commas
FROM reviews_load_stage_csv
WHERE review_comment_message IS NOT NULL
  AND REGEXP_LIKE(review_comment_message, ',');

PROMPT E. Comments containing embedded double quotes (expected: greater than 0)
SELECT COUNT(*) AS comments_with_double_quotes
FROM reviews_load_stage_csv
WHERE review_comment_message LIKE '%"%';

PROMPT F. UTF-8 Portuguese accent spot check (expected: greater than 0)
SELECT COUNT(*) AS comments_with_secretaria_accent
FROM reviews_load_stage_csv
WHERE review_comment_message LIKE '%secret' || UNISTR('\00E1') || 'ria%';

PROMPT G. Row B spot check (expected: at least 1)
SELECT COUNT(*) AS row_b_matches
FROM reviews_load_stage_csv
WHERE review_comment_message LIKE '%Qual a explica'
      || UNISTR('\00E7\00E3') || 'o!!%';

PROMPT H. Row C spot check (expected: at least 1)
SELECT COUNT(*) AS row_c_matches
FROM reviews_load_stage_csv
WHERE review_comment_message LIKE '%neubprodito%';

PROMPT H2. Row A spot check (expected: 1)
SELECT COUNT(*) AS row_a_matches
FROM reviews_load_stage_csv
WHERE review_comment_message LIKE '%Estou muito indignada pois comprei 2 cadeiras%';

PROMPT I. Row D exact spot check (actual source diagnostic: absent, expected: 0)
SELECT COUNT(*) AS row_d_matches
FROM reviews_load_stage_csv
WHERE review_comment_message LIKE '%ao ligar na Centr:%';

PROMPT J1. Messages longer than 255 characters (actual diagnostic: expected 0)
SELECT COUNT(*) AS messages_over_255
FROM reviews_load_stage_csv
WHERE LENGTH(review_comment_message) > 255;

PROMPT J2. Five longest messages (expected: 5 rows; maximum source length 208)
SELECT review_id, LENGTH(review_comment_message) AS message_length
FROM reviews_load_stage_csv
WHERE review_comment_message IS NOT NULL
ORDER BY LENGTH(review_comment_message) DESC
FETCH FIRST 5 ROWS ONLY;

PROMPT K1. Duplicate review_id groups (expected: 789, preserved in staging)
SELECT COUNT(*) AS duplicate_review_id_groups
FROM (
    SELECT review_id
    FROM reviews_load_stage_csv
    GROUP BY review_id
    HAVING COUNT(*) > 1
);

PROMPT K2. First five duplicate review_id groups present in the raw CSV
SELECT review_id, COUNT(*) AS source_occurrences
FROM reviews_load_stage_csv
GROUP BY review_id
HAVING COUNT(*) > 1
ORDER BY review_id
FETCH FIRST 5 ROWS ONLY;

PROMPT K3. Duplicate staging record numbers (expected: no rows)
SELECT source_record_no, COUNT(*) AS occurrences
FROM reviews_load_stage_csv
GROUP BY source_record_no
HAVING COUNT(*) > 1;

PROMPT L1. Appended review anomaly flags by rule (expected: 1412 evidence, 16 truncation)
SELECT rule_code, COUNT(*) AS flag_count
FROM anomaly_flags
WHERE rule_code IN ('DUPLICATE_REVIEW_ID', 'DUPLICATE_REVIEW_EVIDENCE', 'TRUNCATED_REVIEW')
GROUP BY rule_code
ORDER BY rule_code;

PROMPT L2. Matching audit records with actor and timestamp (expected: 2840)
SELECT COUNT(*) AS audit_rows,
       COUNT(user_id) AS rows_with_actor,
       COUNT(action_ts) AS rows_with_timestamp
FROM audit_log
WHERE table_name = 'ANOMALY_FLAGS'
  AND action = 'INSERT'
  AND (details LIKE 'DUPLICATE_REVIEW_ID:%'
       OR details LIKE 'DUPLICATE_REVIEW_EVIDENCE:%'
       OR details LIKE 'TRUNCATED_REVIEW:%');

PROMPT Existing REVIEWS row count is separate and is deliberately not changed.
SELECT COUNT(*) AS existing_reviews_rows FROM reviews;

EXIT SUCCESS
