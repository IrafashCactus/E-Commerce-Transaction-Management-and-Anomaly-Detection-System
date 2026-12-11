# Current live monitoring process

## Context

The dashboard monitors transaction and anomaly records already present in
Oracle. It does not connect directly to a store, payment processor, carrier,
or customer-support system. Those upstream systems own ingestion and anomaly
generation.

## Current workflow in this repository

1. Upstream systems write transaction records to Oracle.
2. Upstream processing writes findings and audit entries.
3. The dashboard opens a read-only transaction and refreshes every 30 seconds.
4. Analysts review current orders, payments, shipment status, anomaly findings,
   seller risk, investigations, audit records, and reports.

The dashboard never inserts, updates, deletes, runs detection, or changes
investigation status. The existing database remains unchanged by the
application.
