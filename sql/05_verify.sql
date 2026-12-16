-- Row counts and timestamp range of the untouched snapshot.
SELECT 'hyperdx_sessions' AS table, count() AS rows, min(Timestamp) AS min_ts, max(Timestamp) AS max_ts
FROM otel_demo_source.hyperdx_sessions
UNION ALL
SELECT 'otel_logs', count(), min(Timestamp), max(Timestamp) FROM otel_demo_source.otel_logs
UNION ALL
SELECT 'otel_traces', count(), min(Timestamp), max(Timestamp) FROM otel_demo_source.otel_traces
UNION ALL
SELECT 'otel_metrics_gauge', count(), min(TimeUnix), max(TimeUnix) FROM otel_demo_source.otel_metrics_gauge
UNION ALL
SELECT 'otel_metrics_histogram', count(), min(TimeUnix), max(TimeUnix) FROM otel_demo_source.otel_metrics_histogram
UNION ALL
SELECT 'otel_metrics_sum', count(), min(TimeUnix), max(TimeUnix) FROM otel_demo_source.otel_metrics_sum
UNION ALL
SELECT 'otel_metrics_summary', count(), min(TimeUnix), max(TimeUnix) FROM otel_demo_source.otel_metrics_summary
UNION ALL
SELECT 'otel_metrics_exponential_histogram', count(), min(TimeUnix), max(TimeUnix) FROM otel_demo_source.otel_metrics_exponential_histogram
ORDER BY table;

-- After the daily job has run, the newest logs in `otel` should be recent.
-- SELECT max(Timestamp) FROM otel.otel_logs;
