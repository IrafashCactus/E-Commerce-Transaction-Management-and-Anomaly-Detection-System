# Project scope

## Goal

Build a live read-only monitoring dashboard that presents Oracle transaction,
anomaly, investigation, and audit information in Streamlit. Transaction
ingestion and anomaly generation are performed by upstream systems.

## In scope

- Relational Oracle tables for customers, sellers, products, categories,
  geolocation, orders, items, payments, and reviews.
- `ANOMALY_FLAGS` and `AUDIT_LOG` extensions.
- A live, auto-refreshing Streamlit dashboard and Docker Compose deployment.
- Read-only database transactions and SELECT-only application queries.
- Current anomaly, investigation, and audit visibility.

## Out of scope or not implemented

- Transaction ingestion or database writes by the dashboard.
- Automated, reproducible loading of every CSV table by the dashboard.
- Machine-learning fraud classification or a claim that a flagged event is
  confirmed fraud.
- Dashboard-side order, payment, shipment, or seller integrations.
- Investigation assignment to named users.
- Order release or cancellation.
- A benchmark-backed service-level or throughput claim.
