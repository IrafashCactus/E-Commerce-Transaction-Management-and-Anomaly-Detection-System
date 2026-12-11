-- Name: IRAFASHA Schadrack
-- Student ID: 20251SEN246
-- Group: B
-- Project: E-Commerce Transaction Management and Anomaly Detection System


CREATE OR REPLACE PACKAGE BODY anomaly_pkg AS

    ------------------------------------------------------------------
    -- PRIVATE REPORTING COUNTERS
    ------------------------------------------------------------------
    g_detected NUMBER := 0;
    g_inserted NUMBER := 0;
    g_skipped  NUMBER := 0;

    ------------------------------------------------------------------
    -- PRIVATE FUNCTION: PAYMENT MISMATCH
    ------------------------------------------------------------------
    FUNCTION fn_payment_mismatch(
        p_order_id VARCHAR2
    ) RETURN NUMBER IS
        v_payment_count NUMBER;
        v_item_count    NUMBER;
        v_paid          NUMBER;
        v_expected      NUMBER;
    BEGIN
        SELECT COUNT(*), NVL(SUM(payment_value), 0)
        INTO v_payment_count, v_paid
        FROM payments
        WHERE order_id = p_order_id;

        SELECT COUNT(*), NVL(SUM(price + freight_value), 0)
        INTO v_item_count, v_expected
        FROM order_items
        WHERE order_id = p_order_id;

        IF v_payment_count = 0 OR v_item_count = 0 THEN
            RETURN 0;
        END IF;

        IF ABS(v_paid - v_expected) > 0.01 THEN
            RETURN 1;
        END IF;

        RETURN 0;
    END fn_payment_mismatch;

    ------------------------------------------------------------------
    -- PRIVATE FUNCTION: LATE DELIVERY
    ------------------------------------------------------------------
    FUNCTION fn_late_delivery(
        p_order_id VARCHAR2
    ) RETURN NUMBER IS
        v_count NUMBER;
    BEGIN
        SELECT COUNT(*)
        INTO v_count
        FROM orders
        WHERE order_id = p_order_id
          AND delivered_customer_date IS NOT NULL
          AND estimated_delivery_date IS NOT NULL
          AND delivered_customer_date > estimated_delivery_date;

        RETURN CASE WHEN v_count > 0 THEN 1 ELSE 0 END;
    END fn_late_delivery;

    ------------------------------------------------------------------
    -- PRIVATE FUNCTION: LATE SHIPMENT
    ------------------------------------------------------------------
    FUNCTION fn_late_shipment(
        p_order_id VARCHAR2
    ) RETURN NUMBER IS
        v_count NUMBER;
    BEGIN
        SELECT COUNT(*)
        INTO v_count
        FROM order_items oi
        JOIN orders o ON o.order_id = oi.order_id
        WHERE oi.order_id = p_order_id
          AND o.delivered_carrier_date IS NOT NULL
          AND oi.shipping_limit_date IS NOT NULL
          AND o.delivered_carrier_date > oi.shipping_limit_date
          AND o.order_status NOT IN ('canceled', 'unavailable');

        RETURN CASE WHEN v_count > 0 THEN 1 ELSE 0 END;
    END fn_late_shipment;

    ------------------------------------------------------------------
    -- PRIVATE FUNCTION: MISSING DELIVERY
    ------------------------------------------------------------------
    FUNCTION fn_missing_delivery(
        p_order_id VARCHAR2,
        p_reference_date DATE
    ) RETURN NUMBER IS
        v_count NUMBER;
    BEGIN
        SELECT COUNT(*)
        INTO v_count
        FROM orders
        WHERE order_id = p_order_id
          AND delivered_customer_date IS NULL
          AND estimated_delivery_date IS NOT NULL
          AND estimated_delivery_date < p_reference_date
          AND order_status NOT IN (
              'canceled', 'unavailable', 'delivered'
          );

        RETURN CASE WHEN v_count > 0 THEN 1 ELSE 0 END;
    END fn_missing_delivery;

    ------------------------------------------------------------------
    -- PRIVATE FUNCTION: DUPLICATE REVIEW
    ------------------------------------------------------------------
    FUNCTION fn_duplicate_review(
        p_order_id VARCHAR2
    ) RETURN NUMBER IS
        v_count NUMBER;
    BEGIN
        SELECT COUNT(*)
        INTO v_count
        FROM reviews
        WHERE order_id = p_order_id;

        RETURN CASE WHEN v_count > 1 THEN 1 ELSE 0 END;
    END fn_duplicate_review;

    ------------------------------------------------------------------
    -- PRIVATE HELPER: INSERT ANOMALY
    -- 1 = inserted; 0 = existing finding skipped
    ------------------------------------------------------------------
    FUNCTION insert_anomaly(
        p_order_id  VARCHAR2,
        p_rule_code VARCHAR2,
        p_severity  VARCHAR2,
        p_details   VARCHAR2,
        p_seller_id VARCHAR2
    ) RETURN NUMBER IS
    BEGIN
        INSERT INTO anomaly_flags (
            order_id,
            seller_id,
            rule_code,
            severity,
            details,
            status
        )
        SELECT
            p_order_id,
            p_seller_id,
            p_rule_code,
            p_severity,
            p_details,
            'new'
        FROM dual
        WHERE NOT EXISTS (
            SELECT 1
            FROM anomaly_flags af
            WHERE (
                af.order_id = p_order_id
                OR (af.order_id IS NULL AND p_order_id IS NULL)
            )
              AND af.rule_code = p_rule_code
              AND (
                  af.seller_id = p_seller_id
                  OR (
                      af.seller_id IS NULL
                      AND p_seller_id IS NULL
                  )
              )
        );

        IF SQL%ROWCOUNT = 1 THEN
            INSERT INTO audit_log (
                table_name,
                action,
                ref_id,
                details
            )
            VALUES (
                'ANOMALY_FLAGS',
                'INSERT',
                p_order_id,
                p_rule_code || ' | ' ||
                NVL(p_details, '') ||
                CASE
                    WHEN p_seller_id IS NOT NULL
                    THEN ' | SELLER_ID=' || p_seller_id
                    ELSE ''
                END
            );

            RETURN 1;
        END IF;

        RETURN 0;
    END insert_anomaly;

    ------------------------------------------------------------------
    -- PUBLIC PROCEDURE: RECORD ANOMALY
    ------------------------------------------------------------------
    PROCEDURE record_anomaly(
        p_order_id  VARCHAR2,
        p_rule_code VARCHAR2,
        p_severity  VARCHAR2,
        p_details   VARCHAR2,
        p_seller_id VARCHAR2
    ) IS
        v_result NUMBER;
    BEGIN
        v_result := insert_anomaly(
            p_order_id,
            p_rule_code,
            p_severity,
            p_details,
            p_seller_id
        );

        IF v_result = 1 THEN
            g_inserted := g_inserted + 1;
        ELSE
            g_skipped := g_skipped + 1;
        END IF;
    END record_anomaly;


    ------------------------------------------------------------------
    -- PUBLIC INVESTIGATION STATUS UPDATE
    ------------------------------------------------------------------
    PROCEDURE update_anomaly_status(
        p_flag_id NUMBER,
        p_status  VARCHAR2,
        p_details VARCHAR2
    ) IS
        v_previous_status VARCHAR2(20);
        v_rows_updated    NUMBER;
    BEGIN
        IF p_status NOT IN ('new', 'investigating', 'resolved', 'closed') THEN
            RAISE_APPLICATION_ERROR(
                -20002,
                'Invalid anomaly status: ' || p_status
            );
        END IF;

        SELECT status
        INTO v_previous_status
        FROM anomaly_flags
        WHERE flag_id = p_flag_id
        FOR UPDATE;

        UPDATE anomaly_flags
        SET status = p_status,
            resolved_at = CASE
                WHEN p_status IN ('resolved', 'closed') THEN SYSTIMESTAMP
                ELSE NULL
            END,
            details = CASE
                WHEN p_details IS NOT NULL THEN p_details
                ELSE details
            END
        WHERE flag_id = p_flag_id;

        v_rows_updated := SQL%ROWCOUNT;

        IF v_rows_updated <> 1 THEN
            RAISE_APPLICATION_ERROR(
                -20003,
                'Anomaly flag not found: ' || p_flag_id
            );
        END IF;

        INSERT INTO audit_log (
            table_name,
            action,
            ref_id,
            user_id,
            details
        )
        VALUES (
            'ANOMALY_FLAGS',
            'UPDATE_STATUS',
            TO_CHAR(p_flag_id),
            USER,
            'Status changed from ' || v_previous_status ||
            ' to ' || p_status ||
            CASE
                WHEN p_details IS NOT NULL
                THEN '. ' || p_details
                ELSE ''
            END
        );
    END update_anomaly_status;


    ------------------------------------------------------------------
    -- MASTER DETECTION PROCESS: ALL EIGHT RULES
    ------------------------------------------------------------------
    PROCEDURE run_all_detections IS

        v_reference_date DATE;

    BEGIN
        g_detected := 0;
        g_inserted := 0;
        g_skipped  := 0;

        SELECT MAX(purchase_ts)
        INTO v_reference_date
        FROM orders;

        IF v_reference_date IS NULL THEN
            RAISE_APPLICATION_ERROR(
                -20001,
                'Cannot run detection: no purchase dates found.'
            );
        END IF;

        --------------------------------------------------------------
        -- RULE 1: PAYMENT MISMATCH
        -- Aggregate payments and items separately to avoid
        -- multiplying rows when joining the two detail tables.
        --------------------------------------------------------------
        FOR r IN (
            WITH payment_totals AS (
                SELECT order_id,
                       COUNT(*) AS payment_count,
                       SUM(payment_value) AS paid
                FROM payments
                GROUP BY order_id
            ),
            item_totals AS (
                SELECT order_id,
                       COUNT(*) AS item_count,
                       SUM(price + freight_value) AS expected
                FROM order_items
                GROUP BY order_id
            )
            SELECT o.order_id,
                   p.paid,
                   i.expected
            FROM orders o
            JOIN payment_totals p ON p.order_id = o.order_id
            JOIN item_totals i ON i.order_id = o.order_id
            WHERE o.order_status NOT IN ('canceled', 'unavailable')
              AND p.payment_count > 0
              AND i.item_count > 0
              AND ABS(p.paid - i.expected) > 0.01
        )
        LOOP
            g_detected := g_detected + 1;

            record_anomaly(
                r.order_id,
                'ANOM_PAY_MISMATCH',
                'CRITICAL',
                'Payment total does not match order item total plus freight. ' ||
                'Paid: ' || TO_CHAR(r.paid) ||
                '; Expected: ' || TO_CHAR(r.expected),
                NULL
            );
        END LOOP;

        --------------------------------------------------------------
        -- RULE 2: LATE DELIVERY
        --------------------------------------------------------------
        FOR r IN (
            SELECT order_id,
                   delivered_customer_date,
                   estimated_delivery_date
            FROM orders
            WHERE order_status NOT IN ('canceled', 'unavailable')
              AND delivered_customer_date IS NOT NULL
              AND estimated_delivery_date IS NOT NULL
              AND delivered_customer_date > estimated_delivery_date
        )
        LOOP
            g_detected := g_detected + 1;

            record_anomaly(
                r.order_id,
                'ANOM_LATE_DELIVERY',
                'HIGH',
                'Actual customer delivery occurred after estimated delivery. ' ||
                'Actual: ' ||
                TO_CHAR(r.delivered_customer_date, 'YYYY-MM-DD HH24:MI:SS') ||
                '; Estimated: ' ||
                TO_CHAR(r.estimated_delivery_date, 'YYYY-MM-DD HH24:MI:SS'),
                NULL
            );
        END LOOP;

        --------------------------------------------------------------
        -- RULE 3: LATE SHIPMENT
        -- One finding per order and seller.
        --------------------------------------------------------------
        FOR r IN (
            SELECT
                oi.order_id,
                oi.seller_id,
                SUM(
                    CASE
                        WHEN o.delivered_carrier_date >
                             oi.shipping_limit_date
                        THEN 1 ELSE 0
                    END
                ) AS late_items,
                MIN(
                    CASE
                        WHEN o.delivered_carrier_date >
                             oi.shipping_limit_date
                        THEN oi.shipping_limit_date
                    END
                ) AS earliest_late_deadline,
                MAX(o.delivered_carrier_date) AS carrier_handover
            FROM order_items oi
            JOIN orders o ON o.order_id = oi.order_id
            WHERE oi.seller_id IS NOT NULL
              AND oi.shipping_limit_date IS NOT NULL
              AND o.delivered_carrier_date IS NOT NULL
              AND o.order_status NOT IN ('canceled', 'unavailable')
            GROUP BY oi.order_id, oi.seller_id
            HAVING SUM(
                CASE
                    WHEN o.delivered_carrier_date >
                         oi.shipping_limit_date
                    THEN 1 ELSE 0
                END
            ) > 0
        )
        LOOP
            g_detected := g_detected + 1;

            record_anomaly(
                r.order_id,
                'ANOM_LATE_SHIPMENT',
                'HIGH',
                'Seller missed shipping deadline. Late items: ' ||
                r.late_items ||
                '. Earliest missed deadline: ' ||
                TO_CHAR(r.earliest_late_deadline, 'YYYY-MM-DD HH24:MI:SS') ||
                '. Carrier handover: ' ||
                TO_CHAR(r.carrier_handover, 'YYYY-MM-DD HH24:MI:SS'),
                r.seller_id
            );
        END LOOP;

        --------------------------------------------------------------
        -- RULE 4: MISSING DELIVERY
        --------------------------------------------------------------
        FOR r IN (
            SELECT order_id, estimated_delivery_date
            FROM orders
            WHERE delivered_customer_date IS NULL
              AND estimated_delivery_date IS NOT NULL
              AND estimated_delivery_date < v_reference_date
              AND order_status NOT IN (
                  'canceled', 'unavailable', 'delivered'
              )
        )
        LOOP
            g_detected := g_detected + 1;

            record_anomaly(
                r.order_id,
                'ANOM_MISSING_DELIVERY',
                'HIGH',
                'Order was not delivered by its estimated delivery date. ' ||
                'Estimated: ' ||
                TO_CHAR(r.estimated_delivery_date, 'YYYY-MM-DD') ||
                '; Dataset reference date: ' ||
                TO_CHAR(v_reference_date, 'YYYY-MM-DD'),
                NULL
            );
        END LOOP;

        --------------------------------------------------------------
        -- RULE 5: DUPLICATE REVIEW
        --------------------------------------------------------------
        FOR r IN (
            SELECT o.order_id, COUNT(*) AS review_count
            FROM orders o
            JOIN reviews rv ON rv.order_id = o.order_id
            WHERE o.order_status NOT IN ('canceled', 'unavailable')
            GROUP BY o.order_id
            HAVING COUNT(*) > 1
        )
        LOOP
            g_detected := g_detected + 1;

            record_anomaly(
                r.order_id,
                'ANOM_DUPLICATE_REVIEW',
                'MEDIUM',
                'Multiple review records exist for this order. ' ||
                'Review count: ' || r.review_count,
                NULL
            );
        END LOOP;

        --------------------------------------------------------------
        -- RULE 6: MISSING OR INVALID PRODUCT CATEGORY
        -- One finding per order and seller.
        --------------------------------------------------------------
        FOR r IN (
            SELECT
                oi.order_id,
                oi.seller_id,
                COUNT(DISTINCT p.product_id) AS affected_products
            FROM order_items oi
            JOIN products p ON p.product_id = oi.product_id
            LEFT JOIN product_categories pc
                ON pc.category_id = p.category_id
            WHERE oi.seller_id IS NOT NULL
              AND (
                  p.category_id IS NULL
                  OR pc.category_id IS NULL
              )
            GROUP BY oi.order_id, oi.seller_id
        )
        LOOP
            g_detected := g_detected + 1;

            record_anomaly(
                r.order_id,
                'ANOM_MISSING_CATEGORY',
                'MEDIUM',
                'Products with missing or invalid category: ' ||
                r.affected_products,
                r.seller_id
            );
        END LOOP;

        --------------------------------------------------------------
        -- RULE 7: FREIGHT OUTLIER
        -- IQR-derived upper threshold: 33.255.
        -- One finding per order and seller.
        --------------------------------------------------------------
        FOR r IN (
            SELECT
                order_id,
                seller_id,
                COUNT(*) AS outlier_items,
                MAX(freight_value) AS highest_freight
            FROM order_items
            WHERE seller_id IS NOT NULL
              AND freight_value > 33.255
            GROUP BY order_id, seller_id
        )
        LOOP
            g_detected := g_detected + 1;

            record_anomaly(
                r.order_id,
                'ANOM_FREIGHT_OUTLIER',
                'MEDIUM',
                'Potential freight outlier. Items above threshold: ' ||
                r.outlier_items ||
                '; highest freight: ' ||
                TO_CHAR(r.highest_freight) ||
                '; threshold: 33.255',
                r.seller_id
            );
        END LOOP;

        --------------------------------------------------------------
        -- RULE 8: SELLER RISK
        -- Minimum 20 eligible seller-order pairs.
        -- Risk threshold is the 90th percentile of seller late rates.
        --------------------------------------------------------------
        FOR r IN (
            WITH seller_order_results AS (
                SELECT
                    oi.seller_id,
                    oi.order_id,
                    MAX(
                        CASE
                            WHEN o.delivered_carrier_date >
                                 oi.shipping_limit_date
                            THEN 1 ELSE 0
                        END
                    ) AS is_late
                FROM order_items oi
                JOIN orders o ON o.order_id = oi.order_id
                WHERE oi.seller_id IS NOT NULL
                  AND oi.shipping_limit_date IS NOT NULL
                  AND o.delivered_carrier_date IS NOT NULL
                  AND o.order_status NOT IN ('canceled', 'unavailable')
                GROUP BY oi.seller_id, oi.order_id
            ),
            seller_rates AS (
                SELECT
                    seller_id,
                    COUNT(*) AS eligible_orders,
                    SUM(is_late) AS late_orders,
                    100 * SUM(is_late) / COUNT(*) AS late_rate
                FROM seller_order_results
                GROUP BY seller_id
                HAVING COUNT(*) >= 20
            ),
            risk_threshold AS (
                SELECT
                    PERCENTILE_CONT(0.90)
                    WITHIN GROUP (ORDER BY late_rate) AS p90_rate
                FROM seller_rates
            )
            SELECT
                sr.seller_id,
                sr.eligible_orders,
                sr.late_orders,
                sr.late_rate,
                rt.p90_rate
            FROM seller_rates sr
            CROSS JOIN risk_threshold rt
            WHERE sr.late_rate >= rt.p90_rate
        )
        LOOP
            g_detected := g_detected + 1;

            record_anomaly(
                NULL,
                'ANOM_SELLER_RISK',
                'HIGH',
                'Seller has an elevated late-shipment rate. ' ||
                'Late orders: ' || r.late_orders ||
                '; eligible orders: ' || r.eligible_orders ||
                '; late rate: ' || TO_CHAR(ROUND(r.late_rate, 2)) ||
                '%; 90th percentile threshold: ' ||
                TO_CHAR(ROUND(r.p90_rate, 2)) || '%',
                r.seller_id
            );
        END LOOP;

        --------------------------------------------------------------
        -- DETECTION REPORT
        --------------------------------------------------------------
        DBMS_OUTPUT.PUT_LINE('========================================');
        DBMS_OUTPUT.PUT_LINE('ANOMALY DETECTION REPORT');
        DBMS_OUTPUT.PUT_LINE('========================================');

        DBMS_OUTPUT.PUT_LINE(
            'Dataset reference date: ' ||
            TO_CHAR(v_reference_date, 'YYYY-MM-DD')
        );

        DBMS_OUTPUT.PUT_LINE(
            'Conditions detected : ' || g_detected
        );

        DBMS_OUTPUT.PUT_LINE(
            'New flags inserted  : ' || g_inserted
        );

        DBMS_OUTPUT.PUT_LINE(
            'Existing flags skipped: ' || g_skipped
        );

        DBMS_OUTPUT.PUT_LINE('========================================');

    END run_all_detections;

END anomaly_pkg;
/
