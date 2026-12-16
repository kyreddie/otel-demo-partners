-- Source snapshot. ClickStack reads `otel`. This database keeps the original
-- timestamps so the daily job can rebuild `otel`.
--
-- `otel_demo_source` replaces the older name `otel_v4_source`.
-- A new Cloud service does not have `otel_v2_source`, so these tables copy
-- the ClickStack schema you created in sql/01_clickstack_schema.sql.

CREATE DATABASE IF NOT EXISTS otel_demo_source;

CREATE TABLE IF NOT EXISTS otel_demo_source.hyperdx_sessions
    AS otel.hyperdx_sessions;

CREATE TABLE IF NOT EXISTS otel_demo_source.otel_logs
    AS otel.otel_logs;

CREATE TABLE IF NOT EXISTS otel_demo_source.otel_metrics_exponential_histogram
    AS otel.otel_metrics_exponential_histogram;

CREATE TABLE IF NOT EXISTS otel_demo_source.otel_metrics_gauge
    AS otel.otel_metrics_gauge;

CREATE TABLE IF NOT EXISTS otel_demo_source.otel_metrics_histogram
    AS otel.otel_metrics_histogram;

CREATE TABLE IF NOT EXISTS otel_demo_source.otel_metrics_sum
    AS otel.otel_metrics_sum;

CREATE TABLE IF NOT EXISTS otel_demo_source.otel_metrics_summary
    AS otel.otel_metrics_summary;

CREATE TABLE IF NOT EXISTS otel_demo_source.otel_traces
    AS otel.otel_traces;
