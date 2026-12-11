-- Name: IRAFASHA Schadrack
-- Student ID: 20251SEN246
-- Group: B
-- Project: E-Commerce Transaction Management and Anomaly Detection System

CREATE OR REPLACE PROCEDURE sp_flag_review_anomalies AS
    v_inserted NUMBER := 0;

    PROCEDURE append_flag(
        p_order_id IN reviews_load_stage_csv.order_id%TYPE,
        p_rule_code IN anomaly_flags.rule_code%TYPE,
        p_details IN anomaly_flags.details%TYPE
    ) IS
    BEGIN
        INSERT INTO anomaly_flags (
            order_id,
            rule_code,
            severity,
            status,
            details
        )
        SELECT
            p_order_id,
            p_rule_code,
            'MEDIUM',
            'new',
            SUBSTR(p_details, 1, 500)
        FROM dual
        WHERE NOT EXISTS (
            SELECT 1
            FROM anomaly_flags existing_flag
            WHERE existing_flag.order_id = p_order_id
              AND existing_flag.rule_code = p_rule_code
        );

        IF SQL%ROWCOUNT = 1 THEN
            INSERT INTO audit_log (
                table_name,
                action,
                ref_id,
                user_id,
                details
            )
            VALUES (
                'ANOMALY_FLAGS',
                'INSERT',
                p_order_id,
                USER,
                SUBSTR(p_rule_code || ': ' || p_details, 1, 500)
            );
            v_inserted := v_inserted + 1;
        END IF;
    END append_flag;
BEGIN
    -- The source ANOMALY_FLAGS natural key is order/rule based. Add one
    -- order-level flag with all duplicate IDs listed so no candidate is lost
    -- when several duplicate review IDs belong to one order.
    FOR candidate IN (
        SELECT staged.order_id,
               LISTAGG(DISTINCT staged.review_id, ',')
                   WITHIN GROUP (ORDER BY staged.review_id) AS review_ids
        FROM reviews_load_stage_csv staged
        JOIN (
            SELECT review_id
            FROM reviews_load_stage_csv
            WHERE review_id IS NOT NULL
            GROUP BY review_id
            HAVING COUNT(*) > 1
        ) duplicates ON duplicates.review_id = staged.review_id
        GROUP BY staged.order_id
    ) LOOP
        append_flag(
            candidate.order_id,
            'DUPLICATE_REVIEW_EVIDENCE',
            'Duplicate raw review IDs=' || candidate.review_ids
        );
    END LOOP;

    -- A final colon or an odd number of quote characters are candidate signals
    -- only. They are recorded for reviewer disposition; the source is untouched.
    FOR candidate IN (
        SELECT DISTINCT order_id, review_id, review_comment_message
        FROM reviews_load_stage_csv
        WHERE review_comment_message IS NOT NULL
          AND (
              RTRIM(review_comment_message) LIKE '%:'
              OR MOD(REGEXP_COUNT(review_comment_message, '"'), 2) = 1
          )
    ) LOOP
        append_flag(
            candidate.order_id,
            'TRUNCATED_REVIEW',
            'Potential truncation in raw review_id=' ||
            NVL(candidate.review_id, '<NULL>') ||
            '; message ends with colon or has an odd quote count.'
        );
    END LOOP;

    DBMS_OUTPUT.PUT_LINE(
        'Review anomaly flags appended: ' || TO_CHAR(v_inserted)
    );
    DBMS_OUTPUT.PUT_LINE(
        'Audit rows appended with database user and timestamp defaults: ' ||
        TO_CHAR(v_inserted)
    );
    -- No COMMIT: callers decide whether anomaly and audit inserts are committed.
END sp_flag_review_anomalies;
/
