-- Name: IRAFASHA Schadrack
-- Student ID: 20251SEN246
-- Group: B
-- Project: E-Commerce Transaction Management and Anomaly Detection System

-- A compound trigger combines one statement-level decision with row-level
-- enforcement and batch audit flushing. Simple row triggers alone would
-- repeat checks for every row, cannot provide one decision per statement,
-- and can encounter mutating-table errors when they query the protected table.
CREATE OR REPLACE TRIGGER trg_workflow_event_compound
FOR INSERT OR UPDATE OR DELETE ON workflow_state
COMPOUND TRIGGER
    g_attempts phase6_attempts;
    g_operation VARCHAR2(30);

    BEFORE STATEMENT IS
    BEGIN
        IF INSERTING THEN
            g_operation := 'INSERT';
        ELSIF UPDATING THEN
            g_operation := 'UPDATE';
        ELSE
            g_operation := 'DELETE';
        END IF;

        g_attempts := phase6_attempts();

        IF NOT f_can_modify THEN
            pkg_audit.log_attempt(
                USER,
                'WORKFLOW_STATE',
                g_operation,
                'DENIED',
                'Operation denied on a weekend or public holiday.'
            );
            RAISE_APPLICATION_ERROR(
                -20001,
                'Operation not allowed on a weekend or public holiday. Attempt logged.'
            );
        END IF;
    END BEFORE STATEMENT;

    BEFORE EACH ROW IS
    BEGIN
        IF NOT f_can_modify THEN
            RAISE_APPLICATION_ERROR(
                -20001,
                'Operation not allowed on a weekend or public holiday. Attempt logged.'
            );
        END IF;
    END BEFORE EACH ROW;

    AFTER EACH ROW IS
    BEGIN
        g_attempts.EXTEND;
        g_attempts(g_attempts.LAST) := phase6_attempt(
            USER,
            'WORKFLOW_STATE',
            g_operation,
            'ALLOWED',
            pkg_audit.holiday_name_for_date(pkg_clock.today),
            'Allowed workflow event batch.'
        );
    END AFTER EACH ROW;

    AFTER STATEMENT IS
    BEGIN
        pkg_audit.log_batch(g_attempts);
    END AFTER STATEMENT;
END trg_workflow_event_compound;
/
