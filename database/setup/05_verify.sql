-- Name: IRAFASHA Schadrack
-- Student ID: 20251SEN246
-- Group: B
-- Project: E-Commerce Transaction Management and Anomaly Detection System

SET SERVEROUTPUT ON;

DECLARE
    PROCEDURE assert_count (
        p_table_name IN VARCHAR2,
        p_expected   IN NUMBER
    ) IS
        v_count NUMBER;
        v_sql   VARCHAR2(200);
    BEGIN
        v_sql := 'SELECT COUNT(*) FROM ' || p_table_name;
        EXECUTE IMMEDIATE v_sql INTO v_count;

        IF v_count <> p_expected THEN
            RAISE_APPLICATION_ERROR(
                -20010,
                p_table_name || ' expected ' || p_expected ||
                ' rows but found ' || v_count
            );
        END IF;

        DBMS_OUTPUT.PUT_LINE(
            RPAD(p_table_name, 24) || v_count || ' rows'
        );
    END;

    v_orphans NUMBER;
BEGIN
    assert_count('PRODUCT_CATEGORIES', 71);
    assert_count('GEOLOCATION', 19015);
    assert_count('CUSTOMERS', 99441);
    assert_count('SELLERS', 3095);
    assert_count('PRODUCTS', 32951);
    assert_count('ORDERS', 99441);
    assert_count('ORDER_ITEMS', 112650);
    assert_count('PAYMENTS', 103886);
    -- The raw reviews file has duplicate review IDs; the PK-constrained table
    -- stores one canonical row per distinct ID while the staging table retains
    -- every raw CSV record.
    assert_count('REVIEWS', 98410);
    assert_count('REVIEWS_LOAD_STAGE_CSV', 99224);

    SELECT COUNT(*)
    INTO v_orphans
    FROM order_items oi
    LEFT JOIN orders o ON o.order_id = oi.order_id
    LEFT JOIN products p ON p.product_id = oi.product_id
    LEFT JOIN sellers s ON s.seller_id = oi.seller_id
    WHERE o.order_id IS NULL
       OR p.product_id IS NULL
       OR s.seller_id IS NULL;

    IF v_orphans > 0 THEN
        RAISE_APPLICATION_ERROR(
            -20011,
            'Found ' || v_orphans || ' order items with invalid references'
        );
    END IF;

    DBMS_OUTPUT.PUT_LINE('Referential integrity checks passed.');
END;
/
