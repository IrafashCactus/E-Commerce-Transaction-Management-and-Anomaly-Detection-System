-- Name: IRAFASHA Schadrack
-- Student ID: 20251SEN246
-- Group: B
-- Project: E-Commerce Transaction Management and Anomaly Detection System
-- Business question: How many findings were detected per rule in each rolling
-- seven-day period?

WITH daily_findings AS (
    SELECT rule_code,
           TRUNC(detected_at) AS detected_date,
           COUNT(*) AS daily_count
    FROM anomaly_flags
    GROUP BY rule_code, TRUNC(detected_at)
)
SELECT rule_code,
       detected_date,
       daily_count,
       SUM(daily_count) OVER (
           PARTITION BY rule_code
           ORDER BY detected_date
           RANGE BETWEEN INTERVAL '6' DAY PRECEDING AND CURRENT ROW
       ) AS rolling_seven_day_count
FROM daily_findings
ORDER BY rule_code, detected_date DESC
FETCH FIRST 25 ROWS ONLY;
