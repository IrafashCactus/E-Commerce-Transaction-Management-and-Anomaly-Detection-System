# Normalization walkthrough

## Student and project

- Student: IRAFASHA Schadrack
- Student ID: 20251SEN246
- Group: B
- Project: E-Commerce Transaction Management and Anomaly Detection System

## UNF

The source data begins as multiple wide CSV records that combine customer,
order, payment, item, product, seller, delivery, and review information.
Repeating groups and repeated attributes cause update anomalies.

## 1NF

Each table uses atomic values and a primary key:

- `ORDER_ITEMS` uses `(order_id, order_item_id)`.
- `PAYMENTS` uses `(order_id, payment_sequential)`.
- `REVIEWS` uses `review_id`.
- Repeating item and payment groups become separate rows.

## 2NF

Every non-key attribute depends on the complete primary key:

- Customer attributes depend on `customer_id`.
- Order attributes depend on `order_id`.
- Item price and freight depend on the full item key.
- Payment value depends on the full payment key.
- Product attributes depend on `product_id`.

## 3NF

Transitive dependencies are removed:

- `CUSTOMERS` contains customer geography.
- `SELLERS` contains seller geography.
- `GEOLOCATION` contains ZIP-prefix coordinates.
- `PRODUCTS` contains product attributes.
- `PRODUCT_CATEGORIES` contains category translations.
- `ORDERS` contains order-level attributes.
- `ORDER_ITEMS` contains item-level attributes and foreign keys.
- `PAYMENTS` contains payment-level attributes.
- `REVIEWS` contains review-level attributes.

## Workflow extension

The workflow extension is append-only rather than a normalized update of
existing source tables:

- `WORKFLOW_CASES` identifies an existing source order.
- `WORKFLOW_ORDER_SNAPSHOTS` preserves the source values used at case creation.
- `WORKFLOW_STATE` stores state history.
- `ANOMALY_FLAGS` stores append-only findings.
- `ANOMALY_RESOLUTIONS` stores append-only decisions.
- `DELIVERY_EVENTS` stores append-only delivery evidence.
- `CLOSEOUT_EVENTS` stores append-only manager decisions.
- `AUDIT_LOG` stores allowed and denied actions.

Current state is derived from the latest `WORKFLOW_STATE` row. This avoids
updating existing source records and prevents loss of workflow history.
