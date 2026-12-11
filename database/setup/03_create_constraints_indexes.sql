-- Name: IRAFASHA Schadrack
-- Student ID: 20251SEN246
-- Group: B
-- Project: E-Commerce Transaction Management and Anomaly Detection System

-- Additional indexes support the common join and reporting paths.
DECLARE
    PROCEDURE create_index_if_missing (
        p_name IN VARCHAR2,
        p_sql  IN VARCHAR2
    ) IS
        v_count NUMBER;
    BEGIN
        SELECT COUNT(*)
        INTO v_count
        FROM user_indexes
        WHERE index_name = UPPER(p_name);

        IF v_count = 0 THEN
            EXECUTE IMMEDIATE p_sql;
        END IF;
    END;
BEGIN
    create_index_if_missing(
        'IDX_ORDERS_CUSTOMER',
        'CREATE INDEX idx_orders_customer ON orders(customer_id)'
    );
    create_index_if_missing(
        'IDX_ITEMS_PRODUCT',
        'CREATE INDEX idx_items_product ON order_items(product_id)'
    );
    create_index_if_missing(
        'IDX_ITEMS_SELLER',
        'CREATE INDEX idx_items_seller ON order_items(seller_id)'
    );
    create_index_if_missing(
        'IDX_PAYMENTS_ORDER',
        'CREATE INDEX idx_payments_order ON payments(order_id)'
    );
    create_index_if_missing(
        'IDX_REVIEWS_ORDER',
        'CREATE INDEX idx_reviews_order ON reviews(order_id)'
    );
    create_index_if_missing(
        'IDX_FLAGS_RULE',
        'CREATE INDEX idx_flags_rule ON anomaly_flags(rule_code)'
    );
    create_index_if_missing(
        'IDX_FLAGS_ORDER',
        'CREATE INDEX idx_flags_order ON anomaly_flags(order_id)'
    );
    create_index_if_missing(
        'IDX_FLAGS_SELLER',
        'CREATE INDEX idx_flags_seller ON anomaly_flags(seller_id)'
    );
    create_index_if_missing(
        'IDX_FLAGS_DETECTED',
        'CREATE INDEX idx_flags_detected ON anomaly_flags(detected_at)'
    );
    create_index_if_missing(
        'UIDX_FLAGS_NATURAL_KEY',
        'CREATE UNIQUE INDEX uidx_flags_natural_key ON anomaly_flags (' ||
        'rule_code, NVL(order_id, ''NO_ORDER''), NVL(seller_id, ''NO_SELLER''))'
    );
END;
/
