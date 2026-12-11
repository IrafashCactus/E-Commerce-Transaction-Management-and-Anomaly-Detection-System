-- Name: IRAFASHA Schadrack
-- Student ID: 20251SEN246
-- Group: B
-- Project: E-Commerce Transaction Management and Anomaly Detection System

-- Run only against a disposable, empty application schema.
-- The script inserts fixtures and rolls them back at the end.
SET SERVEROUTPUT ON;

DECLARE
    v_source_rows NUMBER;
    v_count       NUMBER;

    PROCEDURE assert_rule(p_rule_code VARCHAR2) IS
    BEGIN
        SELECT COUNT(*)
        INTO v_count
        FROM anomaly_flags
        WHERE rule_code = p_rule_code;

        IF v_count = 0 THEN
            RAISE_APPLICATION_ERROR(
                -20020,
                'Expected anomaly rule ' || p_rule_code
            );
        END IF;
    END;

    PROCEDURE insert_order(
        p_order_id VARCHAR2,
        p_status   VARCHAR2,
        p_purchase TIMESTAMP,
        p_carrier  TIMESTAMP DEFAULT NULL,
        p_customer TIMESTAMP DEFAULT NULL,
        p_estimate TIMESTAMP
    ) IS
    BEGIN
        INSERT INTO orders (
            order_id,
            customer_id,
            order_status,
            purchase_ts,
            delivered_carrier_date,
            delivered_customer_date,
            estimated_delivery_date
        ) VALUES (
            p_order_id,
            'TESTCUSTOMER',
            p_status,
            p_purchase,
            p_carrier,
            p_customer,
            p_estimate
        );
    END;
BEGIN
    SELECT COUNT(*)
    INTO v_source_rows
    FROM (
        SELECT 1 FROM customers
        UNION ALL
        SELECT 1 FROM sellers
        UNION ALL
        SELECT 1 FROM products
        UNION ALL
        SELECT 1 FROM orders
        UNION ALL
        SELECT 1 FROM order_items
        UNION ALL
        SELECT 1 FROM payments
        UNION ALL
        SELECT 1 FROM reviews
        UNION ALL
        SELECT 1 FROM anomaly_flags
        UNION ALL
        SELECT 1 FROM audit_log
    );

    IF v_source_rows <> 0 THEN
        RAISE_APPLICATION_ERROR(
            -20021,
            'Anomaly tests require an empty disposable schema'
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

    INSERT INTO sellers (seller_id, zip_prefix, city, state)
    VALUES ('TESTSELLER1', NULL, 'Test City', 'TS');
    INSERT INTO sellers (seller_id, zip_prefix, city, state)
    VALUES ('TESTSELLER2', NULL, 'Test City', 'TS');

    INSERT INTO products (
        product_id,
        category_id,
        name_length,
        description_length,
        photos_qty,
        weight_g,
        length_cm,
        height_cm,
        width_cm
    ) VALUES (
        'TESTPRODUCT',
        'test_category',
        10,
        10,
        1,
        100,
        10,
        10,
        10
    );

    INSERT INTO products (
        product_id,
        category_id,
        name_length,
        description_length,
        photos_qty,
        weight_g,
        length_cm,
        height_cm,
        width_cm
    ) VALUES (
        'TESTPRODUCTNOCATEGORY',
        NULL,
        10,
        10,
        1,
        100,
        10,
        10,
        10
    );

    insert_order(
        'TESTPAYMENT',
        'delivered',
        TIMESTAMP '2020-01-01 00:00:00',
        TIMESTAMP '2020-01-03 00:00:00',
        TIMESTAMP '2020-01-04 00:00:00',
        TIMESTAMP '2020-01-05 00:00:00'
    );
    INSERT INTO payments (
        order_id,
        payment_sequential,
        payment_type,
        payment_installments,
        payment_value
    ) VALUES (
        'TESTPAYMENT',
        1,
        'credit_card',
        1,
        50
    );
    INSERT INTO order_items (
        order_id,
        order_item_id,
        product_id,
        seller_id,
        shipping_limit_date,
        price,
        freight_value
    ) VALUES (
        'TESTPAYMENT',
        1,
        'TESTPRODUCT',
        'TESTSELLER1',
        TIMESTAMP '2020-01-02 00:00:00',
        100,
        10
    );

    insert_order(
        'TESTLATEDELIVERY',
        'delivered',
        TIMESTAMP '2020-01-01 00:00:00',
        TIMESTAMP '2020-01-03 00:00:00',
        TIMESTAMP '2020-01-06 00:00:00',
        TIMESTAMP '2020-01-05 00:00:00'
    );

    insert_order(
        'TESTMISSINGDELIVERY',
        'shipped',
        TIMESTAMP '2019-01-01 00:00:00',
        TIMESTAMP '2019-01-03 00:00:00',
        NULL,
        TIMESTAMP '2019-01-05 00:00:00'
    );

    insert_order(
        'TESTDUPLICATEREVIEW',
        'delivered',
        TIMESTAMP '2020-01-01 00:00:00',
        TIMESTAMP '2020-01-03 00:00:00',
        TIMESTAMP '2020-01-04 00:00:00',
        TIMESTAMP '2020-01-05 00:00:00'
    );
    INSERT INTO reviews (
        review_id,
        order_id,
        review_score,
        creation_date
    ) VALUES (
        'TESTREVIEW1',
        'TESTDUPLICATEREVIEW',
        4,
        DATE '2020-01-06'
    );
    INSERT INTO reviews (
        review_id,
        order_id,
        review_score,
        creation_date
    ) VALUES (
        'TESTREVIEW2',
        'TESTDUPLICATEREVIEW',
        3,
        DATE '2020-01-07'
    );

    insert_order(
        'TESTMISSINGCATEGORY',
        'delivered',
        TIMESTAMP '2020-01-01 00:00:00',
        TIMESTAMP '2020-01-03 00:00:00',
        TIMESTAMP '2020-01-04 00:00:00',
        TIMESTAMP '2020-01-05 00:00:00'
    );
    INSERT INTO order_items (
        order_id,
        order_item_id,
        product_id,
        seller_id,
        shipping_limit_date,
        price,
        freight_value
    ) VALUES (
        'TESTMISSINGCATEGORY',
        1,
        'TESTPRODUCTNOCATEGORY',
        'TESTSELLER1',
        TIMESTAMP '2020-01-02 00:00:00',
        10,
        10
    );

    insert_order(
        'TESTFREIGHTOUTLIER',
        'delivered',
        TIMESTAMP '2020-01-01 00:00:00',
        TIMESTAMP '2020-01-03 00:00:00',
        TIMESTAMP '2020-01-04 00:00:00',
        TIMESTAMP '2020-01-05 00:00:00'
    );
    INSERT INTO order_items (
        order_id,
        order_item_id,
        product_id,
        seller_id,
        shipping_limit_date,
        price,
        freight_value
    ) VALUES (
        'TESTFREIGHTOUTLIER',
        1,
        'TESTPRODUCT',
        'TESTSELLER1',
        TIMESTAMP '2020-01-02 00:00:00',
        10,
        40
    );

    insert_order(
        'TESTLATESHIPMENT',
        'delivered',
        TIMESTAMP '2020-01-01 00:00:00',
        TIMESTAMP '2020-01-03 00:00:00',
        TIMESTAMP '2020-01-04 00:00:00',
        TIMESTAMP '2020-01-05 00:00:00'
    );
    INSERT INTO order_items (
        order_id,
        order_item_id,
        product_id,
        seller_id,
        shipping_limit_date,
        price,
        freight_value
    ) VALUES (
        'TESTLATESHIPMENT',
        1,
        'TESTPRODUCT',
        'TESTSELLER1',
        TIMESTAMP '2020-01-02 00:00:00',
        10,
        10
    );

    IF anomaly_pkg.fn_payment_mismatch('TESTPAYMENT') != 1 THEN
        RAISE_APPLICATION_ERROR(-20024, 'Payment mismatch function failed');
    END IF;
    IF anomaly_pkg.fn_late_delivery('TESTLATEDELIVERY') != 1 THEN
        RAISE_APPLICATION_ERROR(-20025, 'Late-delivery function failed');
    END IF;
    IF anomaly_pkg.fn_late_shipment('TESTLATESHIPMENT') != 1 THEN
        RAISE_APPLICATION_ERROR(-20026, 'Late-shipment function failed');
    END IF;
    DBMS_OUTPUT.PUT_LINE('Anomaly calculation functions: PASS');

    anomaly_pkg.record_anomaly(
        'TESTPAYMENT',
        'ANOM_TEST_MANUAL',
        'LOW',
        'Manual record-anomaly procedure test',
        'TESTSELLER1'
    );

    FOR i IN 1 .. 20 LOOP
        insert_order(
            'TESTRISK1' || LPAD(i, 3, '0'),
            'delivered',
            TIMESTAMP '2020-01-01 00:00:00',
            TIMESTAMP '2020-01-03 00:00:00',
            TIMESTAMP '2020-01-04 00:00:00',
            TIMESTAMP '2020-01-05 00:00:00'
        );
        INSERT INTO order_items (
            order_id,
            order_item_id,
            product_id,
            seller_id,
            shipping_limit_date,
            price,
            freight_value
        ) VALUES (
            'TESTRISK1' || LPAD(i, 3, '0'),
            1,
            'TESTPRODUCT',
            'TESTSELLER1',
            TIMESTAMP '2020-01-02 00:00:00',
            10,
            10
        );

        insert_order(
            'TESTRISK2' || LPAD(i, 3, '0'),
            'delivered',
            TIMESTAMP '2020-01-01 00:00:00',
            TIMESTAMP '2020-01-01 12:00:00',
            TIMESTAMP '2020-01-04 00:00:00',
            TIMESTAMP '2020-01-05 00:00:00'
        );
        INSERT INTO order_items (
            order_id,
            order_item_id,
            product_id,
            seller_id,
            shipping_limit_date,
            price,
            freight_value
        ) VALUES (
            'TESTRISK2' || LPAD(i, 3, '0'),
            1,
            'TESTPRODUCT',
            'TESTSELLER2',
            TIMESTAMP '2020-01-02 00:00:00',
            10,
            10
        );
    END LOOP;

    anomaly_pkg.run_all_detections;

    SELECT COUNT(*)
    INTO v_count
    FROM anomaly_flags
    WHERE order_id = 'TESTPAYMENT'
      AND rule_code = 'ANOM_TEST_MANUAL';
    IF v_count != 1 THEN
        RAISE_APPLICATION_ERROR(-20027, 'record_anomaly did not append one flag');
    END IF;

    assert_rule('ANOM_PAY_MISMATCH');
    assert_rule('ANOM_LATE_SHIPMENT');
    assert_rule('ANOM_LATE_DELIVERY');
    assert_rule('ANOM_MISSING_DELIVERY');
    assert_rule('ANOM_DUPLICATE_REVIEW');
    assert_rule('ANOM_MISSING_CATEGORY');
    assert_rule('ANOM_FREIGHT_OUTLIER');
    assert_rule('ANOM_SELLER_RISK');

    SELECT COUNT(*)
    INTO v_count
    FROM anomaly_flags;

    anomaly_pkg.run_all_detections;

    SELECT COUNT(*)
    INTO v_source_rows
    FROM anomaly_flags;

    IF v_source_rows <> v_count THEN
        RAISE_APPLICATION_ERROR(
            -20022,
            'Repeated detection created duplicate findings'
        );
    END IF;

    SELECT MIN(flag_id)
    INTO v_count
    FROM anomaly_flags
    WHERE rule_code = 'ANOM_PAY_MISMATCH';

    anomaly_pkg.update_anomaly_status(
        v_count,
        'investigating',
        'Test investigation update'
    );

    SELECT COUNT(*)
    INTO v_source_rows
    FROM anomaly_flags
    WHERE flag_id = v_count
      AND status = 'investigating';

    IF v_source_rows <> 1 THEN
        RAISE_APPLICATION_ERROR(
            -20023,
            'Investigation status update did not persist'
        );
    END IF;

    DBMS_OUTPUT.PUT_LINE('Anomaly detection tests passed.');
END;
/

DELETE FROM audit_log
WHERE ref_id LIKE 'TEST%';

ROLLBACK;
