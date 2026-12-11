# Phase VI performance analysis

## Trace evidence

Two transactions were traced with `DBMS_SESSION.SESSION_TRACE_ENABLE` and
formatted with TKPROF:

- `trace/tkprof/allowed_transaction.txt`
- `trace/tkprof/denied_transaction.txt`

Both transactions attempted to insert 1,000 rows into
`PHASE6_PROTECTED_RECORDS`. The allowed weekend transaction inserted 1,000
rows. The denied weekday transaction inserted zero rows because the compound
trigger rejected the statement before row processing.

## TKPROF comparison

| Measure | Allowed | Denied |
|---|---:|---:|
| Recursive parse calls | 31 | 6 |
| Recursive execute calls | 200 | 6 |
| Recursive fetch calls | 326 | 2 |
| Recursive CPU seconds | 0.48 | 0.03 |
| Recursive elapsed seconds | 0.67 | 0.03 |
| Rows processed | 1,004 | 2 |

The denied transaction still performs parsing and audit work, but it avoids
the protected-table insert and sequence generation. The allowed transaction
uses more buffers and processes more rows.

## Improvement

Keep the compound trigger for statement-level enforcement, retain the
holiday primary-key lookup, and repeat the test with warm/cold caches and
larger datasets before changing production tuning. The current measurements
are a focused correctness comparison, not a production throughput benchmark.
