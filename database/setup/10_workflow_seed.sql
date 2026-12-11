-- Name: IRAFASHA Schadrack
-- Student ID: 20251SEN246
-- Group: B
-- Project: E-Commerce Transaction Management and Anomaly Detection System

WHENEVER SQLERROR EXIT SQL.SQLCODE

INSERT INTO roles (role_code, role_name, role_description)
SELECT 'CLERK', 'Order Clerk / Sales Representative',
       'Creates workflow cases and submits existing orders for validation.'
FROM dual
WHERE NOT EXISTS (
    SELECT 1 FROM roles WHERE role_code = 'CLERK'
);

INSERT INTO roles (role_code, role_name, role_description)
SELECT 'REVIEWER', 'Anomaly Reviewer / Auditor',
       'Reviews anomalies and makes approval, rejection, or escalation decisions.'
FROM dual
WHERE NOT EXISTS (
    SELECT 1 FROM roles WHERE role_code = 'REVIEWER'
);

INSERT INTO roles (role_code, role_name, role_description)
SELECT 'DELIVERY', 'Warehouse / Delivery Staff',
       'Executes and confirms delivery for approved cases.'
FROM dual
WHERE NOT EXISTS (
    SELECT 1 FROM roles WHERE role_code = 'DELIVERY'
);

INSERT INTO roles (role_code, role_name, role_description)
SELECT 'MANAGER', 'Manager / Supervisor',
       'Handles escalations and gives final close-out approval.'
FROM dual
WHERE NOT EXISTS (
    SELECT 1 FROM roles WHERE role_code = 'MANAGER'
);

INSERT INTO roles (role_code, role_name, role_description)
SELECT 'SYSTEM', 'Automated System Actor',
       'Runs automatic validation and anomaly detection.'
FROM dual
WHERE NOT EXISTS (
    SELECT 1 FROM roles WHERE role_code = 'SYSTEM'
);

INSERT INTO users (username, role_code)
SELECT 'user_clerk', 'CLERK'
FROM dual
WHERE NOT EXISTS (
    SELECT 1 FROM users WHERE username = 'user_clerk'
);

INSERT INTO users (username, role_code)
SELECT 'user_reviewer', 'REVIEWER'
FROM dual
WHERE NOT EXISTS (
    SELECT 1 FROM users WHERE username = 'user_reviewer'
);

INSERT INTO users (username, role_code)
SELECT 'user_delivery', 'DELIVERY'
FROM dual
WHERE NOT EXISTS (
    SELECT 1 FROM users WHERE username = 'user_delivery'
);

INSERT INTO users (username, role_code)
SELECT 'user_manager', 'MANAGER'
FROM dual
WHERE NOT EXISTS (
    SELECT 1 FROM users WHERE username = 'user_manager'
);

INSERT INTO users (username, role_code)
SELECT 'SYSTEM', 'SYSTEM'
FROM dual
WHERE NOT EXISTS (
    SELECT 1 FROM users WHERE username = 'SYSTEM'
);

INSERT INTO workflow_transition_rules (
    from_state,
    action_code,
    to_state,
    required_role
)
SELECT 'INTAKE', 'START_VALIDATION', 'VALIDATION', 'CLERK'
FROM dual
WHERE NOT EXISTS (
    SELECT 1 FROM workflow_transition_rules
    WHERE from_state = 'INTAKE'
      AND action_code = 'START_VALIDATION'
);

INSERT INTO workflow_transition_rules (
    from_state,
    action_code,
    to_state,
    required_role
)
SELECT 'VALIDATION', 'FOUND_ANOMALIES', 'ANOMALY_REVIEW', 'SYSTEM'
FROM dual
WHERE NOT EXISTS (
    SELECT 1 FROM workflow_transition_rules
    WHERE from_state = 'VALIDATION'
      AND action_code = 'FOUND_ANOMALIES'
);

INSERT INTO workflow_transition_rules (
    from_state,
    action_code,
    to_state,
    required_role
)
SELECT 'VALIDATION', 'VALIDATION_CLEAN', 'DECISION', 'SYSTEM'
FROM dual
WHERE NOT EXISTS (
    SELECT 1 FROM workflow_transition_rules
    WHERE from_state = 'VALIDATION'
      AND action_code = 'VALIDATION_CLEAN'
);

INSERT INTO workflow_transition_rules (
    from_state,
    action_code,
    to_state,
    required_role
)
SELECT 'ANOMALY_REVIEW', 'RESOLVE_ANOMALY', 'DECISION', 'REVIEWER'
FROM dual
WHERE NOT EXISTS (
    SELECT 1 FROM workflow_transition_rules
    WHERE from_state = 'ANOMALY_REVIEW'
      AND action_code = 'RESOLVE_ANOMALY'
);

INSERT INTO workflow_transition_rules (
    from_state,
    action_code,
    to_state,
    required_role
)
SELECT 'DECISION', 'APPROVE', 'DELIVERY', 'REVIEWER'
FROM dual
WHERE NOT EXISTS (
    SELECT 1 FROM workflow_transition_rules
    WHERE from_state = 'DECISION'
      AND action_code = 'APPROVE'
);

INSERT INTO workflow_transition_rules (
    from_state,
    action_code,
    to_state,
    required_role
)
SELECT 'DECISION', 'REJECT', 'REJECTED', 'REVIEWER'
FROM dual
WHERE NOT EXISTS (
    SELECT 1 FROM workflow_transition_rules
    WHERE from_state = 'DECISION'
      AND action_code = 'REJECT'
);

INSERT INTO workflow_transition_rules (
    from_state,
    action_code,
    to_state,
    required_role
)
SELECT 'DECISION', 'ESCALATE', 'ESCALATION', 'REVIEWER'
FROM dual
WHERE NOT EXISTS (
    SELECT 1 FROM workflow_transition_rules
    WHERE from_state = 'DECISION'
      AND action_code = 'ESCALATE'
);

INSERT INTO workflow_transition_rules (
    from_state,
    action_code,
    to_state,
    required_role
)
SELECT 'DELIVERY', 'CONFIRM_DELIVERY', 'CLOSEOUT', 'DELIVERY'
FROM dual
WHERE NOT EXISTS (
    SELECT 1 FROM workflow_transition_rules
    WHERE from_state = 'DELIVERY'
      AND action_code = 'CONFIRM_DELIVERY'
);

INSERT INTO workflow_transition_rules (
    from_state,
    action_code,
    to_state,
    required_role
)
SELECT 'ESCALATION', 'APPROVE_ESCALATION', 'CLOSEOUT', 'MANAGER'
FROM dual
WHERE NOT EXISTS (
    SELECT 1 FROM workflow_transition_rules
    WHERE from_state = 'ESCALATION'
      AND action_code = 'APPROVE_ESCALATION'
);

INSERT INTO workflow_transition_rules (
    from_state,
    action_code,
    to_state,
    required_role
)
SELECT 'ESCALATION', 'REJECT_ESCALATION', 'REJECTED', 'MANAGER'
FROM dual
WHERE NOT EXISTS (
    SELECT 1 FROM workflow_transition_rules
    WHERE from_state = 'ESCALATION'
      AND action_code = 'REJECT_ESCALATION'
);

INSERT INTO workflow_transition_rules (
    from_state,
    action_code,
    to_state,
    required_role
)
SELECT 'CLOSEOUT', 'FINAL_CLOSEOUT', 'CLOSED', 'MANAGER'
FROM dual
WHERE NOT EXISTS (
    SELECT 1 FROM workflow_transition_rules
    WHERE from_state = 'CLOSEOUT'
      AND action_code = 'FINAL_CLOSEOUT'
);

INSERT INTO workflow_transition_rules (
    from_state,
    action_code,
    to_state,
    required_role
)
SELECT 'CLOSEOUT', 'REJECT_CLOSEOUT', 'REJECTED', 'MANAGER'
FROM dual
WHERE NOT EXISTS (
    SELECT 1 FROM workflow_transition_rules
    WHERE from_state = 'CLOSEOUT'
      AND action_code = 'REJECT_CLOSEOUT'
);
