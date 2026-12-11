-- Name: IRAFASHA Schadrack
-- Student ID: 20251SEN246
-- Group: B
-- Project: E-Commerce Transaction Management and Anomaly Detection System

-- Run from the repository root after 02_create_reviews.sql. The source has
-- inconsistent quote/enclosure cases that SQL*Loader rejects, so the tested
-- fallback is the Python csv module writing to REVIEWS_LOAD_STAGE_CSV.
-- Set DB_DSN=localhost:1521/ecom_pdb before starting SQL*Plus on Windows.
-- SQL*Loader probe syntax (not suitable for this source file):
-- sqlldr userid=IRAFASHA@localhost:1521/ecom_pdb control=database/setup/load_reviews.ctl log=docs/reviews_sqlldr.log bad=docs/reviews_sqlldr.bad direct=true errors=1000

WHENEVER SQLERROR EXIT SQL.SQLCODE
WHENEVER OSERROR EXIT FAILURE
SET VERIFY OFF

DECLARE
    v_stage_rows NUMBER;
BEGIN
    SELECT COUNT(*) INTO v_stage_rows FROM reviews_load_stage_csv;
    IF v_stage_rows <> 0 THEN
        RAISE_APPLICATION_ERROR(
            -20070,
            'REVIEWS_LOAD_STAGE_CSV is not empty; refusing a second append.'
        );
    END IF;
END;
/

PROMPT Loading all logical CSV records with the bound Python fallback.
HOST powershell -NoProfile -Command "python scripts/load_reviews_stage.py --dsn localhost:1521/ecom_pdb; exit $LASTEXITCODE"

EXIT SUCCESS
