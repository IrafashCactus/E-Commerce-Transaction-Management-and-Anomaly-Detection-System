-- Name: IRAFASHA Schadrack
-- Student ID: 20251SEN246
-- Group: B
-- Project: E-Commerce Transaction Management and Anomaly Detection System

CREATE OR REPLACE PACKAGE workflow_pkg AS
    FUNCTION fn_user_role(
        p_username VARCHAR2
    ) RETURN VARCHAR2;

    FUNCTION fn_current_state(
        p_case_id NUMBER
    ) RETURN VARCHAR2;

    FUNCTION fn_order_exists(
        p_order_id VARCHAR2
    ) RETURN NUMBER;

    PROCEDURE normalize_case_details(
        p_details IN OUT VARCHAR2
    );

    PROCEDURE get_source_orders(
        p_actor_username VARCHAR2,
        p_cursor OUT SYS_REFCURSOR
    );

    PROCEDURE start_case(
        p_actor_username VARCHAR2,
        p_source_order_id VARCHAR2,
        p_source_details VARCHAR2 DEFAULT NULL
    );

    PROCEDURE run_validation(
        p_actor_username VARCHAR2,
        p_case_id NUMBER
    );

    PROCEDURE resolve_anomaly(
        p_actor_username VARCHAR2,
        p_anomaly_id NUMBER,
        p_resolution VARCHAR2,
        p_resolution_note VARCHAR2
    );

    PROCEDURE review_decision(
        p_actor_username VARCHAR2,
        p_case_id NUMBER,
        p_decision VARCHAR2
    );

    PROCEDURE delivery_execute(
        p_actor_username VARCHAR2,
        p_case_id NUMBER,
        p_event_note VARCHAR2
    );

    PROCEDURE manager_closeout(
        p_actor_username VARCHAR2,
        p_case_id NUMBER,
        p_decision VARCHAR2,
        p_comments VARCHAR2 DEFAULT NULL
    );

    PROCEDURE perform_action(
        p_actor_username VARCHAR2,
        p_case_id NUMBER,
        p_action_code VARCHAR2,
        p_anomaly_id NUMBER DEFAULT NULL,
        p_decision VARCHAR2 DEFAULT NULL,
        p_details VARCHAR2 DEFAULT NULL
    );
END workflow_pkg;
/
