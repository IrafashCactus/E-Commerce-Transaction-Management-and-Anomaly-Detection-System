
CREATE OR REPLACE PACKAGE BODY anomaly_pkg AS

    ------------------------------------------------------------------
    -- 1. PAYMENT MISMATCH
    -- Compare total payments with total order item value + freight.
    -- Do not classify missing source records as payment mismatches.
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

        -- Missing source records require a separate investigation rule.
        IF v_payment_count = 0 OR v_item_count = 0 THEN
            RETURN 0;
        END IF;

        IF ABS(v_paid - v_expected) > 0.01 THEN
            RETURN 1;
        END IF;

        RETURN 0;

    END fn_payment_mismatch;


    ------------------------------------------------------------------
    -- 2. LATE DELIVERY
    -- Historical Kaggle data:
    -- Actual customer delivery must be later than estimated delivery.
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

        IF v_count > 0 THEN
            RETURN 1;
        END IF;

        RETURN 0;

    END fn_late_delivery;


    ------------------------------------------------------------------
    -- 3. LATE SHIPMENT
    -- Historical Kaggle data:
    -- Compare actual carrier handover with each item's shipping deadline.
    --
    -- IMPORTANT:
    -- Do not use SYSDATE to classify historical orders.
    ------------------------------------------------------------------
    FUNCTION fn_late_shipment(
        p_order_id VARCHAR2
    ) RETURN NUMBER IS

        v_count NUMBER;

    BEGIN
        SELECT COUNT(*)
        INTO v_count
        FROM order_items oi
        JOIN orders o
          ON o.order_id = oi.order_id
        WHERE oi.order_id = p_order_id
          AND o.delivered_carrier_date IS NOT NULL
          AND oi.shipping_limit_date IS NOT NULL
          AND o.delivered_carrier_date > oi.shipping_limit_date
          AND o.order_status NOT IN ('canceled', 'unavailable');

        IF v_count > 0 THEN
            RETURN 1;
        END IF;

        RETURN 0;

    END fn_late_shipment;


    ------------------------------------------------------------------
    -- 4. RECORD ANOMALY
    -- Idempotency: do not insert an order/rule combination twice.
    -- Existing historical flags are preserved.
    ------------------------------------------------------------------
    PROCEDURE record_anomaly(
        p_order_id    VARCHAR2,
        p_rule_code   VARCHAR2,
        p_severity    VARCHAR2,
        p_details     VARCHAR2
    ) IS

    BEGIN

        INSERT INTO anomaly_flags (
            order_id,
            rule_code,
            severity,
            details,
            status
        )
        SELECT
            p_order_id,
            p_rule_code,
            p_severity,
            p_details,
            'new'
        FROM dual
        WHERE NOT EXISTS (
            SELECT 1
            FROM anomaly_flags
            WHERE order_id = p_order_id
              AND rule_code = p_rule_code
        );

        -- Audit only a newly inserted anomaly.
        IF SQL%ROWCOUNT > 0 THEN

            INSERT INTO audit_log (
                table_name,
                action,
                ref_id,
                details
            )
            VALUES (
                'anomaly_flags',
                'INSERT',
                p_order_id,
                p_rule_code || ' | ' || p_details
            );

        END IF;

    END record_anomaly;


    ------------------------------------------------------------------
    -- 5. MASTER DETECTION PROCESS
    ------------------------------------------------------------------
    PROCEDURE run_all_detections IS

        v_detected NUMBER := 0;

    BEGIN

        FOR r IN (
            SELECT order_id
            FROM orders
            WHERE order_status NOT IN ('canceled', 'unavailable')
        )
        LOOP

            -- Payment mismatch
            IF fn_payment_mismatch(r.order_id) = 1 THEN

                record_anomaly(
                    r.order_id,
                    'ANOM_PAY_MISMATCH',
                    'HIGH',
                    'Payment total does not match order item total plus freight'
                );

                v_detected := v_detected + 1;

            END IF;


            -- Late delivery
            IF fn_late_delivery(r.order_id) = 1 THEN

                record_anomaly(
                    r.order_id,
                    'ANOM_LATE_DELIVERY',
                    'MEDIUM',
                    'Actual customer delivery occurred after estimated delivery'
                );

                v_detected := v_detected + 1;

            END IF;


            -- Late shipment
            IF fn_late_shipment(r.order_id) = 1 THEN

                record_anomaly(
                    r.order_id,
                    'ANOM_LATE_SHIPMENT',
                    'MEDIUM',
                    'Actual carrier handover occurred after shipping deadline'
                );

                v_detected := v_detected + 1;

            END IF;

        END LOOP;

        DBMS_OUTPUT.PUT_LINE(
            'Detection completed. Conditions detected: ' || v_detected
        );

    END run_all_detections;

END anomaly_pkg;
/
