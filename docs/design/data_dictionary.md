# Data dictionary

## Source tables

| Table | Column | Type | Null | Description | FK |
|---|---|---|---|---|---|
| CUSTOMERS | customer_id | VARCHAR2(32) | No | Unique order customer identifier | - |
| CUSTOMERS | customer_unique_id | VARCHAR2(32) | No | Customer person identifier | - |
| CUSTOMERS | zip_prefix | VARCHAR2(5) | Yes | ZIP prefix | GEOLOCATION |
| ORDERS | order_id | VARCHAR2(32) | No | Source order identifier | - |
| ORDERS | customer_id | VARCHAR2(32) | No | Customer for the order | CUSTOMERS |
| ORDERS | order_status | VARCHAR2(20) | No | Source status | - |
| ORDERS | purchase_ts | TIMESTAMP | No | Purchase timestamp | - |
| ORDER_ITEMS | order_id | VARCHAR2(32) | No | Source order | ORDERS |
| ORDER_ITEMS | order_item_id | NUMBER | No | Item sequence | - |
| ORDER_ITEMS | product_id | VARCHAR2(32) | No | Product | PRODUCTS |
| ORDER_ITEMS | seller_id | VARCHAR2(32) | No | Seller | SELLERS |
| ORDER_ITEMS | price | NUMBER(10,2) | No | Item price | - |
| ORDER_ITEMS | freight_value | NUMBER(10,2) | No | Freight value | - |
| PAYMENTS | order_id | VARCHAR2(32) | No | Source order | ORDERS |
| PAYMENTS | payment_sequential | NUMBER | No | Payment sequence | - |
| PAYMENTS | payment_value | NUMBER(10,2) | No | Payment amount | - |
| REVIEWS | review_id | VARCHAR2(32) | No | Review identifier | - |
| REVIEWS | order_id | VARCHAR2(32) | No | Source order | ORDERS |
| REVIEWS | review_score | NUMBER(1) | No | Review score | - |
| REVIEWS_LOAD_STAGE_CSV | source_record_no | NUMBER | No | Raw CSV logical record number; staging primary key | - |
| REVIEWS_LOAD_STAGE_CSV | review_id | VARCHAR2(64) | Yes | Raw review identifier, duplicates preserved | - |
| REVIEWS_LOAD_STAGE_CSV | review_comment_message | VARCHAR2(4000) | Yes | Raw comment body including quoted commas and line breaks | - |
| PRODUCTS | product_id | VARCHAR2(32) | No | Product identifier | - |
| PRODUCTS | category_id | VARCHAR2(50) | Yes | Product category | PRODUCT_CATEGORIES |
| SELLERS | seller_id | VARCHAR2(32) | No | Seller identifier | - |
| PRODUCT_CATEGORIES | category_id | VARCHAR2(50) | No | Category identifier | - |
| GEOLOCATION | zip_prefix | VARCHAR2(5) | No | ZIP prefix | - |

## Workflow tables

| Table | Column | Type | Null | Description | FK |
|---|---|---|---|---|---|
| ROLES | role_code | VARCHAR2(20) | No | Application role code | - |
| USERS | username | VARCHAR2(80) | No | Application user | ROLES |
| WORKFLOW_CASES | case_id | NUMBER | No | Workflow case identifier | - |
| WORKFLOW_CASES | source_order_id | VARCHAR2(32) | No | Existing source order | - |
| WORKFLOW_CASES | created_by | VARCHAR2(80) | No | CLERK that started the case | USERS |
| WORKFLOW_ORDER_SNAPSHOTS | case_id | NUMBER | No | Workflow case | WORKFLOW_CASES |
| WORKFLOW_ORDER_SNAPSHOTS | order_status | VARCHAR2(20) | No | Captured source status | - |
| WORKFLOW_STATE | case_id | NUMBER | No | Workflow case | WORKFLOW_CASES |
| WORKFLOW_STATE | from_state | VARCHAR2(30) | Yes | Previous state | - |
| WORKFLOW_STATE | to_state | VARCHAR2(30) | No | New state | - |
| WORKFLOW_STATE | actor_username | VARCHAR2(80) | No | Actor | - |
| ANOMALY_FLAGS | case_id | NUMBER | No | Workflow case | WORKFLOW_CASES |
| ANOMALY_FLAGS | rule_code | VARCHAR2(40) | No | Detection rule | - |
| ANOMALY_FLAGS | severity | VARCHAR2(10) | No | Finding severity | - |
| ANOMALY_FLAGS | category | VARCHAR2(30) | No | Finding category | - |
| ANOMALY_RESOLUTIONS | anomaly_id | NUMBER | No | Finding | ANOMALY_FLAGS |
| ANOMALY_RESOLUTIONS | resolution | VARCHAR2(20) | No | RESOLVED, ESCALATED, or REJECTED | - |
| DELIVERY_EVENTS | case_id | NUMBER | No | Workflow case | WORKFLOW_CASES |
| DELIVERY_EVENTS | event_type | VARCHAR2(40) | No | Delivery event | - |
| CLOSEOUT_EVENTS | case_id | NUMBER | No | Workflow case | WORKFLOW_CASES |
| CLOSEOUT_EVENTS | decision | VARCHAR2(20) | No | APPROVED or REJECTED | - |
| HOLIDAYS | holiday_date | DATE | No | Holiday date | - |
| HOLIDAYS | recurring_yearly | CHAR(1) | No | Y or N | - |
| AUDIT_LOG | username | VARCHAR2(80) | Yes | Application/database username | - |
| AUDIT_LOG | action_ts | TIMESTAMP | No | Attempt timestamp | - |
| AUDIT_LOG | table_name | VARCHAR2(128) | No | Protected table or view | - |
| AUDIT_LOG | operation | VARCHAR2(30) | No | INSERT, UPDATE, DELETE, SELECT, or EXECUTE | - |
| AUDIT_LOG | result | VARCHAR2(10) | No | ALLOWED or DENIED | - |
| AUDIT_LOG | holiday_name | VARCHAR2(100) | Yes | Matching holiday | - |
| AUDIT_LOG | session_user | VARCHAR2(80) | Yes | Oracle session user | - |
| AUDIT_LOG | machine | VARCHAR2(256) | Yes | Oracle host machine | - |
