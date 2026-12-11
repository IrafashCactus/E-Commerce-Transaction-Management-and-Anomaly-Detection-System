-- Name: IRAFASHA Schadrack
-- Student ID: 20251SEN246
-- Group: B
-- Project: E-Commerce Transaction Management and Anomaly Detection System


CREATE OR REPLACE PACKAGE anomaly_pkg AS

    e_payment_mismatch EXCEPTION;
    e_no_data EXCEPTION;

    FUNCTION fn_payment_mismatch(
        p_order_id VARCHAR2
    ) RETURN NUMBER;

    FUNCTION fn_late_delivery(
        p_order_id VARCHAR2
    ) RETURN NUMBER;

    FUNCTION fn_late_shipment(
        p_order_id VARCHAR2
    ) RETURN NUMBER;

    PROCEDURE record_anomaly(
        p_order_id    VARCHAR2,
        p_rule_code   VARCHAR2,
        p_severity    VARCHAR2,
        p_details     VARCHAR2,
        p_seller_id   VARCHAR2 DEFAULT NULL
    );

    PROCEDURE update_anomaly_status(
        p_flag_id   NUMBER,
        p_status    VARCHAR2,
        p_details   VARCHAR2 DEFAULT NULL
    );

    PROCEDURE run_all_detections;

END anomaly_pkg;
/
