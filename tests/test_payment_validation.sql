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
    FROM orders;

    IF v_count <> 0 THEN
        RAISE_APPLICATION_ERROR(
            -20030,
            'Payment tests require an empty disposable schema'
        );
    END IF;

    INSERT INTO product_categories (category_id, category_name_en)
    VALUES ('test_category', 'Test Category');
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

    BEGIN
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
            0
        );
        RAISE_APPLICATION_ERROR(-20031, 'Non-positive payment was accepted');
    EXCEPTION
        WHEN OTHERS THEN
            IF SQLCODE <> -20001 THEN
                RAISE;
            END IF;
    END;

    INSERT INTO payments (
        order_id,
        payment_sequential,
        payment_type,
        payment_installments,
        payment_value
    ) VALUES (
        'TESTORDER',
        1,
        'refund',
        1,
        -10
    );

    UPDATE payments
    SET payment_value = -5
    WHERE order_id = 'TESTORDER';

    DELETE FROM payments
    WHERE order_id = 'TESTORDER';

    SELECT COUNT(*)
    INTO v_count
    FROM audit_log
    WHERE table_name = 'payments'
      AND ref_id = 'TESTORDER'
      AND action IN ('INSERT', 'UPDATE', 'DELETE');

    IF v_count <> 3 THEN
        RAISE_APPLICATION_ERROR(
            -20032,
            'Expected three payment audit entries, found ' || v_count
        );
    END IF;

    DBMS_OUTPUT.PUT_LINE('Payment validation tests passed.');
END;
/

DELETE FROM audit_log
WHERE table_name = 'payments'
  AND ref_id = 'TESTORDER';

ROLLBACK;
