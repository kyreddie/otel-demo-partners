-- Per-minute trace rollups in the ClickStack database.
-- The daily job refills `*_temp` and then exchanges the tables.
-- It does not create these tables, so create both copies before the first run.
-- Definitions match the ClickStack demo rollups:
-- https://clickhouse.com/blog/whats-new-in-clickstack-december-2025

CREATE TABLE IF NOT EXISTS otel.otel_traces_1m
(
    `Timestamp` DateTime,
    `ServiceName` LowCardinality(String),
    `StatusCode` LowCardinality(String),
    `count` SimpleAggregateFunction(sum, UInt64),
    `avg__Duration` AggregateFunction(avg, UInt64),
    `max__Duration` SimpleAggregateFunction(max, Int64)
)
ENGINE = AggregatingMergeTree
ORDER BY (Timestamp, ServiceName, StatusCode);

CREATE TABLE IF NOT EXISTS otel.otel_traces_1m_temp AS otel.otel_traces_1m;

CREATE TABLE IF NOT EXISTS otel.otel_traces_1m_v2
(
    `Timestamp` DateTime,
    `ServiceName` LowCardinality(String),
    `SpanName` String,
    `StatusCode` LowCardinality(String),
    `count` SimpleAggregateFunction(sum, UInt64),
    `avg__Duration` AggregateFunction(avg, UInt64),
    `max__Duration` SimpleAggregateFunction(max, Int64),
    `quantile__Duration` AggregateFunction(quantileTDigest(0.5), UInt64)
)
ENGINE = AggregatingMergeTree
ORDER BY (Timestamp, ServiceName, StatusCode, SpanName);

CREATE TABLE IF NOT EXISTS otel.otel_traces_1m_v2_temp AS otel.otel_traces_1m_v2;
