-- ==========================================================
-- PHASE 6: TRIGGERS AND AUTOMATION
-- ==========================================================

-- 1. Trigger: Block Non-Positive Payments (The Restriction Rule)
CREATE OR REPLACE TRIGGER trg_block_nonpos_payment
BEFORE INSERT ON payments
FOR EACH ROW
BEGIN
    -- We allow negative payments ONLY if they are refunds
    IF :NEW.payment_value <= 0 AND :NEW.payment_type != 'refund' THEN
        RAISE_APPLICATION_ERROR(-20001, 'Payment value must be positive. Got: ' || :NEW.payment_value);
    END IF;
END;
/

-- 2. Trigger: Audit all payment edits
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
-- 3. The Smart Automation: Schedule the package to run nightly at 02:00 AM
BEGIN
    -- Check if job exists and drop it first to avoid errors
    BEGIN
        DBMS_SCHEDULER.drop_job('JOB_NIGHTLY_ANOMALY', force => TRUE);
    EXCEPTION WHEN OTHERS THEN NULL;
    END;

    DBMS_SCHEDULER.create_job (
        job_name        => 'JOB_NIGHTLY_ANOMALY',
        job_type        => 'PLSQL_BLOCK',
        job_action      => 'BEGIN anomaly_pkg.run_all_detections; END;',
        start_date      => SYSTIMESTAMP,
        repeat_interval => 'FREQ=DAILY;BYHOUR=2;BYMINUTE=0',
        enabled         => TRUE
    );
END;
/