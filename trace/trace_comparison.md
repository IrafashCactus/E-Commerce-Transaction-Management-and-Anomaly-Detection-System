# Name: IRAFASHA Schadrack
# Student ID: 20251SEN246
# Group: B
# Project: E-Commerce Transaction Management and Anomaly Detection System

## Trace comparison

The allowed transaction performs an insert on a weekend. The denied transaction
attempts the same insert on a weekday, but the trigger raises ORA-20060 after
the autonomous audit insert.

The current TKPROF output shows:

- Allowed transaction: 31 recursive parses, 200 executions, 326 fetches,
  0.48 CPU seconds and 0.67 elapsed seconds.
- Denied transaction: 6 recursive parses, 6 executions, 2 fetches,
  0.03 CPU seconds and 0.03 elapsed seconds.
- The allowed insert processed 1,000 rows. The denied insert processed zero
  rows because the compound trigger rejected the statement before row
  processing.

Use `trace/tkprof/allowed_transaction.txt` and
`trace/tkprof/denied_transaction.txt` for the exact values.
