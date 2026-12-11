-- Name: IRAFASHA Schadrack
-- Student ID: 20251SEN246
-- Group: B
-- Project: E-Commerce Transaction Management and Anomaly Detection System

-- Run only against a disposable, empty application schema.
SET SERVEROUTPUT ON;

DECLARE
    v_count NUMBER;
    v_invalid_accepted BOOLEAN := FALSE;
BEGIN
    SELECT COUNT(*)
    INTO v_count
    FROM orders;

    IF v_count <> 0 THEN
        RAISE_APPLICATION_ERROR(
            -20040,
            'Order tests require an empty disposable schema'
        );
    END IF;

    BEGIN
        INSERT INTO orders (
            order_id,
            customer_id,
            order_status,
            purchase_ts,
            estimated_delivery_date
        ) VALUES (
            'TESTORDER',
            'MISSINGCUSTOMER',
            'delivered',
            TIMESTAMP '2020-01-01 00:00:00',
            TIMESTAMP '2020-01-05 00:00:00'
        );
        v_invalid_accepted := TRUE;
    EXCEPTION
        WHEN OTHERS THEN
            IF SQLCODE != -2291 THEN
                RAISE;
            END IF;
    END;

    IF v_invalid_accepted THEN
        RAISE_APPLICATION_ERROR(
            -20041,
            'Invalid customer reference was accepted'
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

    SELECT COUNT(*)
    INTO v_count
    FROM orders
    WHERE order_id = 'TESTORDER';

    IF v_count <> 1 THEN
        RAISE_APPLICATION_ERROR(-20042, 'Valid order was not persisted');
    END IF;

    DBMS_OUTPUT.PUT_LINE('Order constraint tests passed.');
END;
/

ROLLBACK;
