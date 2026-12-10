# Project scope

## Goal

Build an academic prototype that stores historical Olist e-commerce records
in Oracle, identifies explainable anomalies with PL/SQL, records findings and
audit activity, and presents read-only review information in Streamlit.

## In scope

- Relational Oracle tables for customers, sellers, products, categories,
  geolocation, orders, items, payments, and reviews.
- `ANOMALY_FLAGS` and `AUDIT_LOG` extensions.
- Eight deployed anomaly rules in `ANOMALY_PKG`.
- A Streamlit overview dashboard and a Docker Compose deployment.
- Historical data quality analysis and academic documentation.

## Out of scope or not implemented

- Live or streaming production transaction monitoring.
- Automated, reproducible loading of every CSV table.
- Machine-learning fraud classification or a claim that a flagged event is
  confirmed fraud.
- Working implementations for the additional Streamlit page/service
  placeholders.
- Dashboard-based investigation assignment, status resolution, order release,
  or order cancellation.
- A benchmark-backed service-level or throughput claim.
