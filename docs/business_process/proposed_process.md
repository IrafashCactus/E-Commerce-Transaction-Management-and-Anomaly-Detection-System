# Proposed analysis and investigation process

## Implemented live read-only flow

1. Upstream systems insert or update transaction records in Oracle.
2. Upstream processing generates anomaly findings in `ANOMALY_FLAGS` and audit
   entries in `AUDIT_LOG`.
3. The dashboard opens a read-only Oracle transaction and refreshes every 30
   seconds.
4. Analysts review aggregate counts, severity, status, recent order/seller
   evidence, and audit activity without changing the database.

The dashboard does not run the scheduler or the anomaly package. Any scheduled
or event-driven detection must be performed by an authorized upstream process.

## Investigation workflow

The dashboard exposes open findings and their current status but does not
change them. Status updates and investigation notes must be performed by an
authorized upstream process. This preserves the existing database and keeps
the dashboard strictly read-only.
