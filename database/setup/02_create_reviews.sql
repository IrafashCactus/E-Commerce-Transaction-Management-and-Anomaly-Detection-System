-- Name: IRAFASHA Schadrack
-- Student ID: 20251SEN246
-- Group: B
-- Project: E-Commerce Transaction Management and Anomaly Detection System

-- Create the review staging table if absent, in the source-data owner schema.
-- The existing REVIEWS table is populated and immutable. Raw review IDs are
-- duplicated, so staging is needed to retain every CSV record and prove count
-- parity without changing the existing REVIEWS table or rejecting duplicates.

WHENEVER SQLERROR EXIT SQL.SQLCODE

CREATE TABLE IF NOT EXISTS reviews_load_stage_csv (
    source_record_no NUMBER NOT NULL,
    review_id VARCHAR2(64),
    order_id VARCHAR2(64) NOT NULL,
    review_score NUMBER(1),
    review_comment_title VARCHAR2(500),
    review_comment_message VARCHAR2(4000),
    review_creation_date DATE,
    review_answer_timestamp DATE,
    loaded_at TIMESTAMP DEFAULT SYSTIMESTAMP,
    CONSTRAINT pk_reviews_load_stage_csv PRIMARY KEY (source_record_no),
    CONSTRAINT ck_reviews_stage_csv_score CHECK (
        review_score IS NULL OR review_score BETWEEN 1 AND 5
    )
);

CREATE INDEX IF NOT EXISTS idx_reviews_stage_csv_order
    ON reviews_load_stage_csv (order_id);
CREATE INDEX IF NOT EXISTS idx_reviews_stage_csv_score
    ON reviews_load_stage_csv (review_score);

PROMPT REVIEWS_LOAD_STAGE_CSV created. Existing REVIEWS data was not changed.
