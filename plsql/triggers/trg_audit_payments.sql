-- Name: IRAFASHA Schadrack
-- Student ID: 20251SEN246
-- Group: B
-- Project: E-Commerce Transaction Management and Anomaly Detection System

-- Trigger: Audit inserts, updates, and deletes on payments.
CREATE OR REPLACE TRIGGER trg_audit_payments
AFTER INSERT OR UPDATE OR DELETE ON payments
FOR EACH ROW
DECLARE
    v_action VARCHAR2(20);
    v_order_id VARCHAR2(32);
    v_value NUMBER;
BEGIN
    IF INSERTING THEN
        v_action := 'INSERT';
        v_order_id := :NEW.order_id;
        v_value := :NEW.payment_value;
    ELSIF UPDATING THEN
        v_action := 'UPDATE';
        v_order_id := :NEW.order_id;
        v_value := :NEW.payment_value;
    ELSIF DELETING THEN
        v_action := 'DELETE';
        v_order_id := :OLD.order_id;
        v_value := :OLD.payment_value;
    END IF;

    INSERT INTO audit_log (table_name, action, ref_id, user_id, details)
    VALUES ('payments', v_action, v_order_id, USER, 'Value: ' || v_value);
END;
/
