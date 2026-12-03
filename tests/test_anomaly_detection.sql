-- The project's prior test.sql contained this anomaly summary query.
SELECT rule_code, COUNT(*) AS total_flagged
FROM anomaly_flags
GROUP BY rule_code;
