# Performance analysis status

## Evidence available

No controlled performance benchmark, load test, or reproducible timing
analysis is present in the repository. The Oracle Scheduler history inspected
on 2026-12-10 contained one successful `JOB_NIGHTLY_ANOMALY` run with a
reported duration of 21 seconds. This is one observed execution, not a
benchmark or a guarantee of future runtime.

The anomaly package includes grouped SQL for seller/order-level rules and a
`NOT EXISTS` check before inserting a flag. Other rules iterate over orders
and call PL/SQL functions. Do not describe the whole package as fully
set-based without reconciling the checked-in source with the deployed
package.

## Recommended evaluation

For a defensible performance study, record the Oracle version and host
resources, run only against a disposable database copy, capture SQL
execution plans and elapsed time, repeat measurements, and report dataset
size and cache conditions. Do not rerun detection on the established
submission database just to create benchmark numbers.
