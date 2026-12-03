CREATE OR REPLACE PACKAGE BODY anomaly_pkg AS

    -- 1. Function: Check for Payment Mismatch
    FUNCTION fn_payment_mismatch(p_order_id VARCHAR2) RETURN NUMBER IS
        v_paid     NUMBER;
        v_expected NUMBER;
    BEGIN
        SELECT NVL(SUM(payment_value), 0) INTO v_paid 
        FROM payments WHERE order_id = p_order_id;

        SELECT NVL(SUM(price + freight_value), 0) INTO v_expected 
        FROM order_items WHERE order_id = p_order_id;

        IF ABS(v_paid - v_expected) > 0.01 THEN
            RETURN 1; -- Mismatch
        ELSE
            RETURN 0;
        END IF;
    END fn_payment_mismatch;

    -- 2. Function: Check for Late Delivery (Fixed INTERVAL bug)
    FUNCTION fn_late_delivery(p_order_id VARCHAR2) RETURN NUMBER IS
        v_days NUMBER;
    BEGIN
        SELECT EXTRACT(DAY FROM (delivered_customer_date - estimated_delivery_date))
        INTO v_days
        FROM orders
        WHERE order_id = p_order_id
          AND delivered_customer_date IS NOT NULL
          AND estimated_delivery_date IS NOT NULL
          AND order_status IN ('shipped', 'delivered');

        IF v_days > 0 THEN
            RETURN 1; -- Late
        ELSE
            RETURN 0;
        END IF;
    EXCEPTION
        WHEN NO_DATA_FOUND THEN RETURN 0;
    END fn_late_delivery;

    -- 3. Function: Check for Late Shipment
    FUNCTION fn_late_shipment(p_order_id VARCHAR2) RETURN NUMBER IS
        v_count NUMBER;
    BEGIN
        SELECT COUNT(*) INTO v_count
        FROM order_items oi
        JOIN orders o ON o.order_id = oi.order_id
        WHERE oi.order_id = p_order_id
          AND oi.shipping_limit_date < SYSDATE
          AND o.delivered_carrier_date IS NULL
          AND o.order_status NOT IN ('canceled', 'unavailable', 'on_hold');

        IF v_count > 0 THEN
            RETURN 1;
        ELSE
            RETURN 0;
        END IF;
    END fn_late_shipment;

    -- 4. Procedure: Record the Anomaly
    PROCEDURE record_anomaly(
        p_order_id    VARCHAR2,
        p_rule_code   VARCHAR2,
        p_severity    VARCHAR2,
        p_details     VARCHAR2
    ) IS
    BEGIN
        INSERT INTO anomaly_flags (order_id, rule_code, severity, details, status)
        VALUES (p_order_id, p_rule_code, p_severity, p_details, 'new');

        INSERT INTO audit_log (table_name, action, ref_id, details)
        VALUES ('anomaly_flags', 'INSERT', p_order_id, p_rule_code || ' | ' || p_details);
    END record_anomaly;

    -- 5. Procedure: Master Runner
    PROCEDURE run_all_detections IS
        v_count NUMBER := 0;
    BEGIN
        FOR r IN (SELECT order_id FROM orders WHERE order_status NOT IN ('canceled', 'unavailable')) LOOP
            
            IF fn_payment_mismatch(r.order_id) = 1 THEN
                record_anomaly(r.order_id, 'ANOM_PAY_MISMATCH', 'HIGH', 'Payment does not match order total');
                v_count := v_count + 1;
            END IF;

            IF fn_late_delivery(r.order_id) = 1 THEN
                record_anomaly(r.order_id, 'ANOM_LATE_DELIVERY', 'MEDIUM', 'Delivered after estimated date');
                v_count := v_count + 1;
            END IF;

            IF fn_late_shipment(r.order_id) = 1 THEN
                record_anomaly(r.order_id, 'ANOM_LATE_SHIPMENT', 'MEDIUM', 'Ship-by date passed');
                v_count := v_count + 1;
            END IF;

        END LOOP;
        
        DBMS_OUTPUT.PUT_LINE('Detection complete. Anomalies found: ' || v_count);
    END run_all_detections;

END anomaly_pkg;
/