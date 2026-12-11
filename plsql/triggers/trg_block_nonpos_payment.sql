-- Name: IRAFASHA Schadrack
-- Student ID: 20251SEN246
-- Group: B
-- Project: E-Commerce Transaction Management and Anomaly Detection System

-- Trigger: Block non-positive payments except refunds.
CREATE OR REPLACE TRIGGER trg_block_nonpos_payment
BEFORE INSERT ON payments
FOR EACH ROW
BEGIN
    IF :NEW.payment_value <= 0 AND :NEW.payment_type != 'refund' THEN
        RAISE_APPLICATION_ERROR(-20001, 'Payment value must be positive. Got: ' || :NEW.payment_value);
    END IF;
END;
/
