# Name: IRAFASHA Schadrack
# Student ID: 20251SEN246
# Group: B
# Project: E-Commerce Transaction Management and Anomaly Detection System

## Transaction comparison

T1 creates a workflow case, an immutable order snapshot, and the initial
workflow events. T2 performs a reviewer approval after validation and anomaly
resolution.

Run `trace/run_phase6_trace.ps1` to regenerate `trace/t1_tkprof.txt` and
`trace/t2_tkprof.txt`.

## Actual TKPROF totals

| Measure | T1: create case | T2: reviewer approve |
|---|---:|---:|
| Recursive parse calls | 49 | 2 |
| Recursive execute calls | 118 | 15 |
| Recursive fetch calls | 152 | 7 |
| Recursive CPU seconds | 0.20 | 0.02 |
| Recursive elapsed seconds | 0.29 | 0.02 |
| Rows processed | 188 | 13 |

T1 has 24.5 times as many parse calls and 7.9 times as many execute calls as
T2. T1 also performs 18.5 times as many fetch calls.

## Conclusions

1. T1 performs more inserts because it creates a case, snapshot, initial state,
   and transition event.
2. T2 performs more state reads and transition validation before the approval
   insert.
3. Bind variables should be retained for repeated order, case, and anomaly
   lookups to improve library-cache reuse.
4. The compound trigger adds batch audit work to workflow event writes.
5. The exact totals above are from the current Oracle 23ai host; repeat the
   test with warm and cold caches before production tuning.
