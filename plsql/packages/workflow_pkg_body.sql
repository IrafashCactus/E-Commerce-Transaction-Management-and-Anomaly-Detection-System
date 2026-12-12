-- Name: IRAFASHA Schadrack
-- Student ID: 20251SEN246
-- Group: B
-- Project: E-Commerce Transaction Management and Anomaly Detection System

CREATE OR REPLACE PACKAGE BODY workflow_pkg AS
    PROCEDURE audit_action(
        p_actor_username VARCHAR2,
        p_actor_role VARCHAR2,
        p_table_name VARCHAR2,
        p_operation VARCHAR2,
        p_result VARCHAR2,
        p_details VARCHAR2
    ) IS
    BEGIN
        INSERT INTO audit_log (
            actor_username,
            actor_role,
            table_name,
            operation,
            result,
            details,
            session_id
        ) VALUES (
            p_actor_username,
            p_actor_role,
            p_table_name,
            p_operation,
            p_result,
            p_details,
            SYS_CONTEXT('USERENV', 'SID')
        );
    END audit_action;

    PROCEDURE audit_denied(
        p_actor_username VARCHAR2,
        p_table_name VARCHAR2,
        p_operation VARCHAR2,
        p_details VARCHAR2
    ) IS
        PRAGMA AUTONOMOUS_TRANSACTION;
    BEGIN
        INSERT INTO audit_log (
            actor_username,
            actor_role,
            table_name,
            operation,
            result,
            details,
            session_id
        ) VALUES (
            p_actor_username,
            NULL,
            p_table_name,
            p_operation,
            'DENIED',
            p_details,
            SYS_CONTEXT('USERENV', 'SID')
        );
        COMMIT;
    END audit_denied;

    FUNCTION fn_user_role(
        p_username VARCHAR2
    ) RETURN VARCHAR2 IS
        v_role VARCHAR2(20);
    BEGIN
        SELECT role_code
        INTO v_role
        FROM users
        WHERE username = p_username
          AND active_flag = 'Y';
        RETURN v_role;
    EXCEPTION
        WHEN NO_DATA_FOUND THEN
            RETURN NULL;
    END fn_user_role;

    PROCEDURE require_role(
        p_actor_username VARCHAR2,
        p_required_role VARCHAR2,
        p_operation VARCHAR2
    ) IS
        v_role VARCHAR2(20);
    BEGIN
        v_role := fn_user_role(p_actor_username);

        IF v_role IS NULL THEN
            audit_denied(
                p_actor_username,
                'WORKFLOW',
                p_operation,
                'Unknown or inactive application user.'
            );
            RAISE_APPLICATION_ERROR(
                -20081,
                'Access denied: unknown or inactive application user.'
            );
        END IF;

        IF v_role != p_required_role THEN
            audit_denied(
                p_actor_username,
                'WORKFLOW',
                p_operation,
                'Required role=' || p_required_role ||
                '; actual role=' || v_role
            );
            RAISE_APPLICATION_ERROR(
                -20082,
                'Access denied: ' || p_required_role ||
                ' role required; actual role=' || v_role
            );
        END IF;
    END require_role;

    FUNCTION fn_current_state(
        p_case_id NUMBER
    ) RETURN VARCHAR2 IS
        v_state VARCHAR2(30);
    BEGIN
        SELECT to_state
        INTO v_state
        FROM workflow_state
        WHERE state_id = (
            SELECT MAX(state_id)
            FROM workflow_state
            WHERE case_id = p_case_id
        );
        RETURN v_state;
    EXCEPTION
        WHEN NO_DATA_FOUND THEN
            RAISE_APPLICATION_ERROR(
                -20083,
                'Workflow case not found: ' || p_case_id
            );
    END fn_current_state;

    FUNCTION fn_order_exists(
        p_order_id VARCHAR2
    ) RETURN NUMBER IS
        v_count NUMBER;
    BEGIN
        SELECT COUNT(*)
        INTO v_count
        FROM orders
        WHERE order_id = p_order_id;
        RETURN CASE WHEN v_count > 0 THEN 1 ELSE 0 END;
    END fn_order_exists;

    PROCEDURE normalize_case_details(
        p_details IN OUT VARCHAR2
    ) IS
    BEGIN
        IF p_details IS NOT NULL THEN
            p_details := SUBSTR(
                REGEXP_REPLACE(TRIM(p_details), '[[:space:]]+', ' '),
                1,
                500
            );
        END IF;
    END normalize_case_details;

    PROCEDURE get_source_orders(
        p_actor_username VARCHAR2,
        p_cursor OUT SYS_REFCURSOR
    ) IS
        v_role VARCHAR2(20);
    BEGIN
        v_role := fn_user_role(p_actor_username);

        IF v_role IS NULL THEN
            audit_denied(
                p_actor_username,
                'WORKFLOW',
                'GET_SOURCE_ORDERS',
                'Unknown or inactive application user.'
            );
            RAISE_APPLICATION_ERROR(
                -20099,
                'Access denied: unknown or inactive application user.'
            );
        END IF;

        OPEN p_cursor FOR
            SELECT
                order_id,
                order_status,
                purchase_ts,
                approved_at,
                delivered_carrier_date,
                delivered_customer_date,
                estimated_delivery_date
            FROM orders
            WHERE NOT EXISTS (
                SELECT 1
                FROM workflow_cases wc
                WHERE wc.source_order_id = orders.order_id
            )
            ORDER BY purchase_ts DESC
            FETCH FIRST 100 ROWS ONLY;
    END get_source_orders;

    PROCEDURE append_transition(
        p_actor_username VARCHAR2,
        p_case_id NUMBER,
        p_action_code VARCHAR2,
        p_details VARCHAR2
    ) IS
        v_from_state VARCHAR2(30);
        v_to_state VARCHAR2(30);
        v_required_role VARCHAR2(20);
        v_actor_role VARCHAR2(20);
    BEGIN
        v_from_state := fn_current_state(p_case_id);

        SELECT to_state, required_role
        INTO v_to_state, v_required_role
        FROM workflow_transition_rules
        WHERE from_state = v_from_state
          AND action_code = p_action_code;

        require_role(
            p_actor_username,
            v_required_role,
            p_action_code
        );

        v_actor_role := fn_user_role(p_actor_username);

        INSERT INTO workflow_state (
            case_id,
            from_state,
            to_state,
            action_code,
            actor_username,
            actor_role,
            details
        ) VALUES (
            p_case_id,
            v_from_state,
            v_to_state,
            p_action_code,
            p_actor_username,
            v_actor_role,
            p_details
        );
    EXCEPTION
        WHEN NO_DATA_FOUND THEN
            audit_denied(
                p_actor_username,
                'WORKFLOW_STATE',
                p_action_code,
                'Invalid transition from ' || v_from_state
            );
            RAISE_APPLICATION_ERROR(
                -20084,
                'Invalid workflow transition from ' || v_from_state ||
                ' using action ' || p_action_code
            );
    END append_transition;

    PROCEDURE insert_anomaly(
        p_case_id NUMBER,
        p_rule_code VARCHAR2,
        p_severity VARCHAR2,
        p_category VARCHAR2,
        p_details VARCHAR2
    ) IS
    BEGIN
        INSERT INTO anomaly_flags (
            case_id,
            rule_code,
            severity,
            category,
            details,
            detected_by
        )
        SELECT
            p_case_id,
            p_rule_code,
            p_severity,
            p_category,
            p_details,
            'SYSTEM'
        FROM dual
        WHERE NOT EXISTS (
            SELECT 1
            FROM anomaly_flags
            WHERE case_id = p_case_id
              AND rule_code = p_rule_code
        );
    END insert_anomaly;

    PROCEDURE start_case(
        p_actor_username VARCHAR2,
        p_source_order_id VARCHAR2,
        p_source_details VARCHAR2
    ) IS
        v_case_id workflow_cases.case_id%TYPE;
        v_source_details workflow_cases.source_details%TYPE := p_source_details;
        v_role roles.role_code%TYPE;
        v_active_case_count NUMBER;
        v_order_status VARCHAR2(20);
        v_purchase_ts TIMESTAMP;
        v_approved_at TIMESTAMP;
        v_carrier_date TIMESTAMP;
        v_customer_date TIMESTAMP;
        v_estimated_date TIMESTAMP;
    BEGIN
        normalize_case_details(v_source_details);
        require_role(p_actor_username, 'CLERK', 'START_CASE');
        v_role := fn_user_role(p_actor_username);

        IF fn_order_exists(p_source_order_id) = 0 THEN
            audit_denied(
                p_actor_username,
                'WORKFLOW_CASES',
                'START_CASE',
                'Source order does not exist: ' || p_source_order_id
            );
            RAISE_APPLICATION_ERROR(
                -20085,
                'Source order does not exist: ' || p_source_order_id
            );
        END IF;

        SELECT COUNT(*)
        INTO v_active_case_count
        FROM vw_workflow_current_state
        WHERE source_order_id = p_source_order_id
          AND current_state NOT IN ('CLOSED', 'REJECTED');

        IF v_active_case_count > 0 THEN
            audit_denied(
                p_actor_username,
                'WORKFLOW_CASES',
                'START_CASE',
                'An active case already exists for order ' ||
                p_source_order_id
            );
            RAISE_APPLICATION_ERROR(
                -20086,
                'An active workflow case already exists for this order.'
            );
        END IF;

        SELECT
            order_status,
            purchase_ts,
            approved_at,
            delivered_carrier_date,
            delivered_customer_date,
            estimated_delivery_date
        INTO
            v_order_status,
            v_purchase_ts,
            v_approved_at,
            v_carrier_date,
            v_customer_date,
            v_estimated_date
        FROM orders
        WHERE order_id = p_source_order_id;

        v_case_id := seq_workflow_cases.NEXTVAL;

        INSERT INTO workflow_cases (
            case_id,
            case_reference,
            source_order_id,
            created_by,
            source_details
        ) VALUES (
            v_case_id,
            'CASE-' || LPAD(v_case_id, 8, '0'),
            p_source_order_id,
            p_actor_username,
            v_source_details
        );

        INSERT INTO workflow_order_snapshots (
            case_id,
            source_order_id,
            order_status,
            purchase_ts,
            approved_at,
            delivered_carrier_date,
            delivered_customer_date,
            estimated_delivery_date
        ) VALUES (
            v_case_id,
            p_source_order_id,
            v_order_status,
            v_purchase_ts,
            v_approved_at,
            v_carrier_date,
            v_customer_date,
            v_estimated_date
        );

        INSERT INTO workflow_state (
            case_id,
            from_state,
            to_state,
            action_code,
            actor_username,
            actor_role,
            details
        ) VALUES (
            v_case_id,
            NULL,
            'INTAKE',
            'CREATE_CASE',
            p_actor_username,
            v_role,
            'Workflow case created from existing order.'
        );

        append_transition(
            p_actor_username,
            v_case_id,
            'START_VALIDATION',
            'Order submitted for automatic validation.'
        );

        audit_action(
            p_actor_username,
            v_role,
            'WORKFLOW_CASES',
            'START_CASE',
            'ALLOWED',
            'Case ' || v_case_id || ' started for order ' ||
            p_source_order_id
        );
    END start_case;

    PROCEDURE run_validation(
        p_actor_username VARCHAR2,
        p_case_id NUMBER
    ) IS
        v_role VARCHAR2(20);
        v_order_id VARCHAR2(32);
        v_reference_date DATE;
        v_anomaly_count NUMBER;
    BEGIN
        require_role(p_actor_username, 'SYSTEM', 'RUN_VALIDATION');
        v_role := fn_user_role(p_actor_username);

        SELECT source_order_id
        INTO v_order_id
        FROM workflow_cases
        WHERE case_id = p_case_id;

        SELECT MAX(purchase_ts)
        INTO v_reference_date
        FROM orders;

        INSERT INTO anomaly_flags (
            case_id,
            rule_code,
            severity,
            category,
            details,
            detected_by
        )
        SELECT
            p_case_id,
            'ANOM_PAY_MISMATCH',
            'CRITICAL',
            'PAYMENT',
            'Payment total differs from item total plus freight.',
            'SYSTEM'
        FROM dual
        WHERE NOT EXISTS (
            SELECT 1
            FROM anomaly_flags
            WHERE case_id = p_case_id
              AND rule_code = 'ANOM_PAY_MISMATCH'
        )
          AND ABS(
              (SELECT SUM(payment_value) FROM payments
               WHERE order_id = v_order_id)
              -
              (SELECT SUM(price + freight_value) FROM order_items
               WHERE order_id = v_order_id)
          ) > 0.01;

        INSERT INTO anomaly_flags (
            case_id,
            rule_code,
            severity,
            category,
            details,
            detected_by
        )
        SELECT
            p_case_id,
            'ANOM_LATE_DELIVERY',
            'HIGH',
            'DELIVERY',
            'Customer delivery occurred after the estimated date.',
            'SYSTEM'
        FROM orders
        WHERE order_id = v_order_id
          AND delivered_customer_date > estimated_delivery_date
          AND NOT EXISTS (
              SELECT 1
              FROM anomaly_flags
              WHERE case_id = p_case_id
                AND rule_code = 'ANOM_LATE_DELIVERY'
          );

        INSERT INTO anomaly_flags (
            case_id,
            rule_code,
            severity,
            category,
            details,
            detected_by
        )
        SELECT
            p_case_id,
            'ANOM_MISSING_DELIVERY',
            'HIGH',
            'DELIVERY',
            'Delivery is missing after the estimated date.',
            'SYSTEM'
        FROM orders
        WHERE order_id = v_order_id
          AND delivered_customer_date IS NULL
          AND estimated_delivery_date < v_reference_date
          AND order_status NOT IN ('canceled', 'unavailable', 'delivered')
          AND NOT EXISTS (
              SELECT 1
              FROM anomaly_flags
              WHERE case_id = p_case_id
                AND rule_code = 'ANOM_MISSING_DELIVERY'
          );

        INSERT INTO anomaly_flags (
            case_id,
            rule_code,
            severity,
            category,
            details,
            detected_by
        )
        SELECT
            p_case_id,
            'ANOM_DUPLICATE_REVIEW',
            'MEDIUM',
            'REVIEW',
            'More than one review exists for the order.',
            'SYSTEM'
        FROM dual
        WHERE (
            SELECT COUNT(*)
            FROM reviews
            WHERE order_id = v_order_id
        ) > 1
          AND NOT EXISTS (
              SELECT 1
              FROM anomaly_flags
              WHERE case_id = p_case_id
                AND rule_code = 'ANOM_DUPLICATE_REVIEW'
          );

        INSERT INTO anomaly_flags (
            case_id,
            rule_code,
            severity,
            category,
            details,
            detected_by
        )
        SELECT
            p_case_id,
            'ANOM_MISSING_CATEGORY',
            'MEDIUM',
            'PRODUCT',
            'One or more products have a missing or invalid category.',
            'SYSTEM'
        FROM dual
        WHERE EXISTS (
            SELECT 1
            FROM order_items oi
            JOIN products p ON p.product_id = oi.product_id
            LEFT JOIN product_categories pc
                ON pc.category_id = p.category_id
            WHERE oi.order_id = v_order_id
              AND (p.category_id IS NULL OR pc.category_id IS NULL)
        )
          AND NOT EXISTS (
              SELECT 1
              FROM anomaly_flags
              WHERE case_id = p_case_id
                AND rule_code = 'ANOM_MISSING_CATEGORY'
          );

        INSERT INTO anomaly_flags (
            case_id,
            rule_code,
            severity,
            category,
            details,
            detected_by
        )
        SELECT
            p_case_id,
            'ANOM_FREIGHT_OUTLIER',
            'MEDIUM',
            'FREIGHT',
            'One or more freight values exceed the configured threshold.',
            'SYSTEM'
        FROM dual
        WHERE EXISTS (
            SELECT 1
            FROM order_items
            WHERE order_id = v_order_id
              AND freight_value > 33.255
        )
          AND NOT EXISTS (
              SELECT 1
              FROM anomaly_flags
              WHERE case_id = p_case_id
                AND rule_code = 'ANOM_FREIGHT_OUTLIER'
          );

        INSERT INTO anomaly_flags (
            case_id,
            rule_code,
            severity,
            category,
            details,
            detected_by
        )
        SELECT
            p_case_id,
            'ANOM_LATE_SHIPMENT',
            'HIGH',
            'DELIVERY',
            'A seller handoff occurred after the shipping deadline.',
            'SYSTEM'
        FROM dual
        WHERE EXISTS (
            SELECT 1
            FROM order_items oi
            JOIN orders o ON o.order_id = oi.order_id
            WHERE oi.order_id = v_order_id
              AND o.delivered_carrier_date >
                  oi.shipping_limit_date
              AND o.order_status NOT IN ('canceled', 'unavailable')
        )
          AND NOT EXISTS (
              SELECT 1
              FROM anomaly_flags
              WHERE case_id = p_case_id
                AND rule_code = 'ANOM_LATE_SHIPMENT'
          );

        INSERT INTO anomaly_flags (
            case_id,
            rule_code,
            severity,
            category,
            details,
            detected_by
        )
        SELECT
            p_case_id,
            'ANOM_SELLER_RISK',
            'HIGH',
            'SELLER',
            'The seller late-shipment rate is at or above the 90th percentile.',
            'SYSTEM'
        FROM dual
        WHERE EXISTS (
            WITH seller_order_results AS (
                SELECT
                    oi.seller_id,
                    oi.order_id,
                    MAX(
                        CASE
                            WHEN o.delivered_carrier_date >
                                 oi.shipping_limit_date
                            THEN 1
                            ELSE 0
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
            SELECT 1
            FROM seller_rates sr
            CROSS JOIN risk_threshold rt
            JOIN order_items oi ON oi.seller_id = sr.seller_id
            WHERE oi.order_id = v_order_id
              AND sr.late_rate >= rt.p90_rate
        )
          AND NOT EXISTS (
              SELECT 1
              FROM anomaly_flags
              WHERE case_id = p_case_id
                AND rule_code = 'ANOM_SELLER_RISK'
          );

        SELECT COUNT(*)
        INTO v_anomaly_count
        FROM anomaly_flags
        WHERE case_id = p_case_id;

        IF v_anomaly_count > 0 THEN
            append_transition(
                p_actor_username,
                p_case_id,
                'FOUND_ANOMALIES',
                'Automatic validation found ' || v_anomaly_count ||
                ' anomaly category(s).'
            );
        ELSE
            append_transition(
                p_actor_username,
                p_case_id,
                'VALIDATION_CLEAN',
                'Automatic validation found no anomalies.'
            );
        END IF;

        audit_action(
            p_actor_username,
            v_role,
            'ANOMALY_FLAGS',
            'RUN_VALIDATION',
            'ALLOWED',
            'Validation completed for case ' || p_case_id
        );
    END run_validation;

    PROCEDURE resolve_anomaly(
        p_actor_username VARCHAR2,
        p_anomaly_id NUMBER,
        p_resolution VARCHAR2,
        p_resolution_note VARCHAR2
    ) IS
        v_case_id NUMBER;
        v_role VARCHAR2(20);
        v_unresolved_count NUMBER;
    BEGIN
        require_role(p_actor_username, 'REVIEWER', 'RESOLVE_ANOMALY');
        v_role := fn_user_role(p_actor_username);

        IF p_resolution NOT IN ('RESOLVED', 'ESCALATED', 'REJECTED') THEN
            audit_denied(
                p_actor_username,
                'ANOMALY_RESOLUTIONS',
                'RESOLVE_ANOMALY',
                'Invalid resolution: ' || p_resolution
            );
            RAISE_APPLICATION_ERROR(
                -20087,
                'Invalid anomaly resolution: ' || p_resolution
            );
        END IF;

        SELECT case_id
        INTO v_case_id
        FROM anomaly_flags
        WHERE anomaly_id = p_anomaly_id;

        INSERT INTO anomaly_resolutions (
            anomaly_id,
            resolution,
            resolution_note,
            reviewer_username
        ) VALUES (
            p_anomaly_id,
            p_resolution,
            p_resolution_note,
            p_actor_username
        );

        SELECT COUNT(*)
        INTO v_unresolved_count
        FROM anomaly_flags af
        WHERE af.case_id = v_case_id
          AND NOT EXISTS (
              SELECT 1
              FROM anomaly_resolutions ar
              WHERE ar.anomaly_id = af.anomaly_id
          );

        IF v_unresolved_count = 0 THEN
            append_transition(
                p_actor_username,
                v_case_id,
                'RESOLVE_ANOMALY',
                'All anomalies were resolved or dispositioned.'
            );
        END IF;

        audit_action(
            p_actor_username,
            v_role,
            'ANOMALY_RESOLUTIONS',
            'RESOLVE_ANOMALY',
            'ALLOWED',
            'Anomaly ' || p_anomaly_id || ' dispositioned as ' ||
            p_resolution
        );
    END resolve_anomaly;

    PROCEDURE review_decision(
        p_actor_username VARCHAR2,
        p_case_id NUMBER,
        p_decision VARCHAR2
    ) IS
        v_role VARCHAR2(20);
        v_action VARCHAR2(40);
    BEGIN
        require_role(p_actor_username, 'REVIEWER', 'REVIEW_DECISION');
        v_role := fn_user_role(p_actor_username);

        v_action := CASE p_decision
            WHEN 'APPROVE' THEN 'APPROVE'
            WHEN 'REJECT' THEN 'REJECT'
            WHEN 'ESCALATE' THEN 'ESCALATE'
            ELSE NULL
        END;

        IF v_action IS NULL THEN
            audit_denied(
                p_actor_username,
                'WORKFLOW_STATE',
                'REVIEW_DECISION',
                'Invalid reviewer decision: ' || p_decision
            );
            RAISE_APPLICATION_ERROR(
                -20088,
                'Invalid reviewer decision: ' || p_decision
            );
        END IF;

        append_transition(
            p_actor_username,
            p_case_id,
            v_action,
            'Reviewer decision: ' || p_decision
        );

        audit_action(
            p_actor_username,
            v_role,
            'WORKFLOW_STATE',
            'REVIEW_DECISION',
            'ALLOWED',
            'Reviewer decision ' || p_decision ||
            ' recorded for case ' || p_case_id
        );
    END review_decision;

    PROCEDURE delivery_execute(
        p_actor_username VARCHAR2,
        p_case_id NUMBER,
        p_event_note VARCHAR2
    ) IS
        v_role VARCHAR2(20);
    BEGIN
        require_role(p_actor_username, 'DELIVERY', 'DELIVERY_EXECUTE');
        v_role := fn_user_role(p_actor_username);

        INSERT INTO delivery_events (
            case_id,
            event_type,
            event_note,
            performed_by
        ) VALUES (
            p_case_id,
            'DELIVERY_CONFIRMED',
            p_event_note,
            p_actor_username
        );

        append_transition(
            p_actor_username,
            p_case_id,
            'CONFIRM_DELIVERY',
            'Delivery execution confirmed.'
        );

        audit_action(
            p_actor_username,
            v_role,
            'DELIVERY_EVENTS',
            'DELIVERY_EXECUTE',
            'ALLOWED',
            'Delivery confirmed for case ' || p_case_id
        );
    END delivery_execute;

    PROCEDURE manager_closeout(
        p_actor_username VARCHAR2,
        p_case_id NUMBER,
        p_decision VARCHAR2,
        p_comments VARCHAR2
    ) IS
        v_role VARCHAR2(20);
        v_state VARCHAR2(30);
        v_action VARCHAR2(40);
    BEGIN
        require_role(p_actor_username, 'MANAGER', 'MANAGER_CLOSEOUT');
        v_role := fn_user_role(p_actor_username);
        v_state := fn_current_state(p_case_id);

        IF p_decision NOT IN ('APPROVED', 'REJECTED') THEN
            audit_denied(
                p_actor_username,
                'CLOSEOUT_EVENTS',
                'MANAGER_CLOSEOUT',
                'Invalid manager decision: ' || p_decision
            );
            RAISE_APPLICATION_ERROR(
                -20089,
                'Invalid manager decision: ' || p_decision
            );
        END IF;

        INSERT INTO closeout_events (
            case_id,
            decision,
            comments,
            manager_username
        ) VALUES (
            p_case_id,
            p_decision,
            p_comments,
            p_actor_username
        );

        IF v_state = 'ESCALATION' THEN
            IF p_decision = 'APPROVED' THEN
                append_transition(
                    p_actor_username,
                    p_case_id,
                    'APPROVE_ESCALATION',
                    'Manager approved escalation.'
                );
                append_transition(
                    p_actor_username,
                    p_case_id,
                    'FINAL_CLOSEOUT',
                    'Manager completed final close-out.'
                );
            ELSE
                append_transition(
                    p_actor_username,
                    p_case_id,
                    'REJECT_ESCALATION',
                    'Manager rejected escalation.'
                );
            END IF;
        ELSE
            IF p_decision = 'APPROVED' THEN
                v_action := 'FINAL_CLOSEOUT';
            ELSE
                v_action := 'REJECT_CLOSEOUT';
            END IF;

            append_transition(
                p_actor_username,
                p_case_id,
                v_action,
                'Manager close-out decision: ' || p_decision
            );
        END IF;

        audit_action(
            p_actor_username,
            v_role,
            'CLOSEOUT_EVENTS',
            'MANAGER_CLOSEOUT',
            'ALLOWED',
            'Manager decision ' || p_decision ||
            ' recorded for case ' || p_case_id
        );
    END manager_closeout;

    PROCEDURE perform_action(
        p_actor_username VARCHAR2,
        p_case_id NUMBER,
        p_action_code VARCHAR2,
        p_anomaly_id NUMBER,
        p_decision VARCHAR2,
        p_details VARCHAR2
    ) IS
        v_required_role VARCHAR2(20);
    BEGIN
        v_required_role := CASE p_action_code
            WHEN 'START_VALIDATION' THEN 'CLERK'
            WHEN 'RUN_VALIDATION' THEN 'SYSTEM'
            WHEN 'RESOLVE_ANOMALY' THEN 'REVIEWER'
            WHEN 'REVIEW_DECISION' THEN 'REVIEWER'
            WHEN 'DELIVERY_EXECUTE' THEN 'DELIVERY'
            WHEN 'MANAGER_CLOSEOUT' THEN 'MANAGER'
            ELSE NULL
        END;

        IF v_required_role IS NULL THEN
            audit_denied(
                p_actor_username,
                'WORKFLOW',
                p_action_code,
                'Unknown workflow action.'
            );
            RAISE_APPLICATION_ERROR(
                -20090,
                'Unknown workflow action: ' || p_action_code
            );
        END IF;

        require_role(
            p_actor_username,
            v_required_role,
            p_action_code
        );

        CASE p_action_code
            WHEN 'RUN_VALIDATION' THEN
                run_validation(p_actor_username, p_case_id);
            WHEN 'RESOLVE_ANOMALY' THEN
                resolve_anomaly(
                    p_actor_username,
                    p_anomaly_id,
                    p_decision,
                    p_details
                );
            WHEN 'REVIEW_DECISION' THEN
                review_decision(
                    p_actor_username,
                    p_case_id,
                    p_decision
                );
            WHEN 'DELIVERY_EXECUTE' THEN
                delivery_execute(
                    p_actor_username,
                    p_case_id,
                    p_details
                );
            WHEN 'MANAGER_CLOSEOUT' THEN
                manager_closeout(
                    p_actor_username,
                    p_case_id,
                    p_decision,
                    p_details
                );
            ELSE
                NULL;
        END CASE;
    END perform_action;
END workflow_pkg;
/
