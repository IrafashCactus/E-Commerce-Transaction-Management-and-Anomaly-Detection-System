-- Name: IRAFASHA Schadrack
-- Student ID: 20251SEN246
-- Group: B
-- Project: E-Commerce Transaction Management and Anomaly Detection System

-- Run only against a disposable, empty application schema.
SET SERVEROUTPUT ON;

DECLARE
    v_count NUMBER;
BEGIN
    SELECT COUNT(*)
    INTO v_count
    FROM audit_log;

    IF v_count <> 0 THEN
        RAISE_APPLICATION_ERROR(
            -20050,
            'Trigger tests require an empty disposable schema'
        );
    END IF;

    INSERT INTO customers (
        customer_id,
        customer_unique_id,
        zip_prefix,
        city,
        state
    ) VALUES (
        'TESTCUSTOMER',
        'TESTUNIQUECUSTOMER',
        NULL,
        'Test City',
        'TS'
    );
    INSERT INTO orders (
        order_id,
        customer_id,
        order_status,
        purchase_ts,
        estimated_delivery_date
    ) VALUES (
        'TESTORDER',
        'TESTCUSTOMER',
        'delivered',
        TIMESTAMP '2020-01-01 00:00:00',
        TIMESTAMP '2020-01-05 00:00:00'
    );
    INSERT INTO payments (
        order_id,
        payment_sequential,
        payment_type,
        payment_installments,
        payment_value
    ) VALUES (
        'TESTORDER',
        1,
        'credit_card',
        1,
        10
    );

    SELECT COUNT(*)
    INTO v_count
    FROM audit_log
    WHERE table_name = 'payments'
      AND action = 'INSERT';

    IF v_count <> 1 THEN
        RAISE_APPLICATION_ERROR(-20051, 'Payment insert trigger did not audit');
    END IF;

    DBMS_OUTPUT.PUT_LINE('Trigger tests passed.');
END;
/

ROLLBACK;
