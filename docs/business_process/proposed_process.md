# Proposed analysis and investigation process

## Implemented batch-analysis flow

1. Load the historical transaction data into the normalized Oracle tables.
2. Run the eight PL/SQL rules manually through the Streamlit control or by the
   enabled Oracle Scheduler job.
3. Insert new findings into `ANOMALY_FLAGS`; record finding inserts in
   `AUDIT_LOG`.
4. Review aggregate counts, severity, status, recent order/seller evidence,
   and audit activity in the dashboard.

The deployed job is configured daily at 02:00. A single successful scheduler
run was present in the history checked on 2026-12-10; that is not proof of
success for every scheduled execution.

## Not yet implemented

The current dashboard is read-only apart from the detection action. The
separate Streamlit pages for order management, payments, shipment delivery,
seller analysis, investigations, audit-log browsing, and reports are
placeholders. No implemented dashboard workflow was found for assigning an
investigator, changing a flag's status, resolving an order, or cancelling an
order. Those actions must not be represented as working features.
