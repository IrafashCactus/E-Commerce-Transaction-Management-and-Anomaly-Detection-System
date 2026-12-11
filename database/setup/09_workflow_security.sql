-- Name: IRAFASHA Schadrack
-- Student ID: 20251SEN246
-- Group: B
-- Project: E-Commerce Transaction Management and Anomaly Detection System

WHENEVER SQLERROR EXIT SQL.SQLCODE

BEGIN
    BEGIN
        EXECUTE IMMEDIATE 'CREATE ROLE APP_ROLE';
    EXCEPTION
        WHEN OTHERS THEN
            IF SQLCODE != -1921 THEN
                RAISE;
            END IF;
    END;
END;
/

CREATE OR REPLACE VIEW vw_workflow_action_api AS
SELECT
    c.case_id,
    c.source_order_id,
    CAST(NULL AS VARCHAR2(80)) AS actor_username,
    CAST(NULL AS VARCHAR2(40)) AS action_code,
    CAST(NULL AS NUMBER) AS anomaly_id,
    CAST(NULL AS VARCHAR2(20)) AS decision,
    CAST(NULL AS VARCHAR2(500)) AS details,
    s.to_state AS current_state
FROM workflow_cases c
JOIN workflow_state s
    ON s.state_id = (
        SELECT MAX(s2.state_id)
        FROM workflow_state s2
        WHERE s2.case_id = c.case_id
    );

CREATE OR REPLACE TRIGGER trg_workflow_action_api_insert
INSTEAD OF INSERT ON vw_workflow_action_api
FOR EACH ROW
BEGIN
    workflow_pkg.start_case(
        :NEW.actor_username,
        :NEW.source_order_id,
        :NEW.details
    );
END;
/

CREATE OR REPLACE TRIGGER trg_workflow_action_api_update
INSTEAD OF UPDATE ON vw_workflow_action_api
FOR EACH ROW
BEGIN
    workflow_pkg.perform_action(
        :NEW.actor_username,
        :NEW.case_id,
        :NEW.action_code,
        :NEW.anomaly_id,
        :NEW.decision,
        :NEW.details
    );
END;
/

GRANT EXECUTE ON workflow_pkg TO APP_ROLE;
GRANT SELECT ON vw_workflow_case_summary TO APP_ROLE;
GRANT SELECT ON vw_workflow_current_state TO APP_ROLE;
GRANT SELECT ON vw_workflow_action_api TO APP_ROLE;
GRANT SELECT ON vw_workflow_history TO APP_ROLE;
GRANT SELECT ON vw_workflow_anomalies TO APP_ROLE;
GRANT SELECT ON vw_workflow_delivery TO APP_ROLE;
GRANT SELECT ON vw_workflow_closeout TO APP_ROLE;
GRANT SELECT ON vw_workflow_audit TO APP_ROLE;
GRANT SELECT ON vw_workflow_users TO APP_ROLE;
GRANT INSERT, UPDATE ON vw_workflow_action_api TO APP_ROLE;

GRANT APP_ROLE TO ORDER_APP;

CREATE OR REPLACE SYNONYM ORDER_APP.workflow_pkg
FOR ORDER_OWNER.workflow_pkg;
CREATE OR REPLACE SYNONYM ORDER_APP.vw_workflow_case_summary
FOR ORDER_OWNER.vw_workflow_case_summary;
CREATE OR REPLACE SYNONYM ORDER_APP.vw_workflow_current_state
FOR ORDER_OWNER.vw_workflow_current_state;
CREATE OR REPLACE SYNONYM ORDER_APP.vw_workflow_action_api
FOR ORDER_OWNER.vw_workflow_action_api;
CREATE OR REPLACE SYNONYM ORDER_APP.vw_workflow_history
FOR ORDER_OWNER.vw_workflow_history;
CREATE OR REPLACE SYNONYM ORDER_APP.vw_workflow_anomalies
FOR ORDER_OWNER.vw_workflow_anomalies;
CREATE OR REPLACE SYNONYM ORDER_APP.vw_workflow_delivery
FOR ORDER_OWNER.vw_workflow_delivery;
CREATE OR REPLACE SYNONYM ORDER_APP.vw_workflow_closeout
FOR ORDER_OWNER.vw_workflow_closeout;
CREATE OR REPLACE SYNONYM ORDER_APP.vw_workflow_audit
FOR ORDER_OWNER.vw_workflow_audit;
CREATE OR REPLACE SYNONYM ORDER_APP.vw_workflow_users
FOR ORDER_OWNER.vw_workflow_users;
