-- Load the published OpenTelemetry snapshot into the source tables.
-- The files live under the prefix `otel_demo_4` in the public bucket
-- s3://public-pme/otel_demo_4/ (eu-west-3). That prefix stays as published.
-- The database they load into is `otel_demo_source` (not `otel_v4_source`).
--
-- Run one INSERT at a time. logs is about 9.5 GB and traces is about 15.9 GB,
-- so the SQL console may time out. The clickhouse client is the reliable path.
-- ClickHouse Cloud exposes these tables on a cluster named `default`.

-- Logs names columns because the file has TimestampTime and does not have
-- EventName. The other files match the insertable columns of their tables.

INSERT INTO otel_demo_source.otel_logs
(
    Timestamp,
    TimestampTime,
    TraceId,
    SpanId,
    TraceFlags,
    SeverityText,
    SeverityNumber,
    ServiceName,
    Body,
    ResourceSchemaUrl,
    ResourceAttributes,
    ScopeSchemaUrl,
    ScopeName,
    ScopeVersion,
    ScopeAttributes,
    LogAttributes
)
SELECT
    Timestamp,
    TimestampTime,
    TraceId,
    SpanId,
    TraceFlags,
    SeverityText,
    SeverityNumber,
    ServiceName,
    Body,
    ResourceSchemaUrl,
    ResourceAttributes,
    ScopeSchemaUrl,
    ScopeName,
    ScopeVersion,
    ScopeAttributes,
    LogAttributes
FROM s3Cluster('default', 'https://public-pme.s3.eu-west-3.amazonaws.com/otel_demo_4/otel_logs.parquet');

INSERT INTO otel_demo_source.hyperdx_sessions
SELECT * FROM s3Cluster('default', 'https://public-pme.s3.eu-west-3.amazonaws.com/otel_demo_4/hyperdx_sessions.parquet');

INSERT INTO otel_demo_source.otel_traces
SELECT * FROM s3Cluster('default', 'https://public-pme.s3.eu-west-3.amazonaws.com/otel_demo_4/otel_traces.parquet');

INSERT INTO otel_demo_source.otel_metrics_gauge
SELECT * FROM s3Cluster('default', 'https://public-pme.s3.eu-west-3.amazonaws.com/otel_demo_4/otel_metrics_gauge.parquet');

INSERT INTO otel_demo_source.otel_metrics_histogram
SELECT * FROM s3Cluster('default', 'https://public-pme.s3.eu-west-3.amazonaws.com/otel_demo_4/otel_metrics_histogram.parquet');

INSERT INTO otel_demo_source.otel_metrics_sum
SELECT * FROM s3Cluster('default', 'https://public-pme.s3.eu-west-3.amazonaws.com/otel_demo_4/otel_metrics_sum.parquet');

INSERT INTO otel_demo_source.otel_metrics_summary
SELECT * FROM s3Cluster('default', 'https://public-pme.s3.eu-west-3.amazonaws.com/otel_demo_4/otel_metrics_summary.parquet');

INSERT INTO otel_demo_source.otel_metrics_exponential_histogram
SELECT * FROM s3Cluster('default', 'https://public-pme.s3.eu-west-3.amazonaws.com/otel_demo_4/otel_metrics_exponential_histogram.parquet');
