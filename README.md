# ClickHouse Observability demo

Load the OpenTelemetry telescope-shop snapshot into your own ClickHouse Cloud service, shift its timestamps so the demo looks current, then walk a checkout incident in ClickStack.

| What | Name |
| --- | --- |
| ClickStack database | `otel` |
| Untouched snapshot | `otel_demo_source` (replaces `otel_v4_source`) |
| Parquet files | prefix `otel_demo_4` on `public-pme` in eu-west-3 |

Logs are about 9.5 GB and traces about 15.9 GB. Load those two with `clickhouse client`. The SQL console can time out.

## 1. Create the service

1. Sign in or register at [clickhouse.cloud](https://clickhouse.cloud/).

![Sign up for ClickHouse Cloud](docs/images/sign-up.png)

2. Name the service, pick a provider and region, and keep the standard size (16 GiB RAM). Click **Create service**.

![Create a ClickHouse Cloud service](docs/images/createservice.png)

3. Open **Connect** and save the hostname, user `default`, and password.

![Connect dialog](docs/images/connect.png)

Allow your IP if the service has an allow list. The console figures are from the [Cloud quick start](https://clickhouse.com/docs/get-started/setup/cloud).

## 2. Create the tables and load the snapshot

Open **SQL Console** and run these files in order. They use the [ClickStack schema](https://clickhouse.com/docs/clickstack/self-configured/ingesting-data/schemas) in database `otel`, with 30-day retention. `otel_logs` also has `TimestampTime`, which the parquet file and the daily job both use.

1. [`sql/01_clickstack_schema.sql`](sql/01_clickstack_schema.sql) creates `otel` and the logs, traces, metrics, and sessions tables.
2. [`sql/02_source_tables.sql`](sql/02_source_tables.sql) creates `otel_demo_source` as an empty copy of that schema.
3. [`sql/03_load_s3.sql`](sql/03_load_s3.sql) loads the public parquet files. Run one statement at a time. Logs names its columns because the file has `TimestampTime` and no `EventName`.
4. [`sql/04_trace_rollups.sql`](sql/04_trace_rollups.sql) creates `otel_traces_1m` and `otel_traces_1m_v2`, plus the `_temp` copies the job swaps.
5. [`sql/05_verify.sql`](sql/05_verify.sql) checks counts. Summary and exponential histogram can be zero. Those files are only a footer.

For logs and traces:

```bash
clickhouse client \
  --host YOUR_SERVICE.REGION.CLOUD.clickhouse.cloud \
  --secure --port 9440 \
  --user default \
  --password 'YOUR_PASSWORD'
```

## 3. Shift the timestamps

[`load_scripts/otel_demo`](load_scripts/otel_demo) is the [otel_v2 loader](https://github.com/ClickHouse/sql.clickhouse.com/tree/main/load_scripts/otel_v2). Each run reads `otel_demo_source`, places the earliest timestamp at `now() - 29 hours`, and swaps the result into `otel`. The source snapshot is left as-is. Run it once before the walkthrough. Run it again when the demo looks old. A schedule is optional.

```bash
cd load_scripts/otel_demo
cp env.example env.local   # set host and password; do not commit env.local
set -a && source env.local && set +a
./ingest.sh
```

`SELECT max(Timestamp) FROM otel.otel_logs` should be recent. You need the [clickhouse client](https://clickhouse.com/docs/install) on the machine that runs the script.

### Optional: run it every day

Any machine that can reach port 9440 can rerun `./ingest.sh`. A crontab entry is enough:

```cron
15 6 * * * cd /path/to/load_scripts/otel_demo && set -a && . ./env.local && set +a && ./ingest.sh
```

If you already use Google Cloud, [`cloudbuild.yaml`](load_scripts/otel_demo/cloudbuild.yaml) builds the same script as the Cloud Run job `ch-otel-demo` in `us-central1`. From `load_scripts/otel_demo`:

```bash
gcloud config set project YOUR_PROJECT_ID
gcloud builds submit --config cloudbuild.yaml
gcloud run jobs update ch-otel-demo \
  --region us-central1 \
  --set-env-vars CLICKHOUSE_HOST=YOUR_SERVICE.REGION.CLOUD.clickhouse.cloud,CLICKHOUSE_USER=default,CLICKHOUSE_DATABASE=otel,CLICKHOUSE_DATABASE_SOURCE=otel_demo_source,HOURS=29 \
  --set-env-vars CLICKHOUSE_PASSWORD='YOUR_PASSWORD'
gcloud run jobs execute ch-otel-demo --region us-central1 --wait
gcloud scheduler jobs create http otel-demo-daily \
  --location us-central1 \
  --schedule "15 6 * * *" \
  --time-zone "Etc/UTC" \
  --uri "https://us-central1-run.googleapis.com/apis/run.googleapis.com/v1/namespaces/YOUR_PROJECT_ID/jobs/ch-otel-demo:run" \
  --http-method POST \
  --oauth-service-account-email YOUR_SCHEDULER_SA@YOUR_PROJECT_ID.iam.gserviceaccount.com
```

The scheduler service account needs permission to run the job. If the ClickHouse service has an IP allow list, allow the machine or job that runs the script. A failed run stops before the table swap, so the previous `otel` data stays.

## 4. Walk the checkout incident

This is the [remote demo dataset](https://clickhouse.com/docs/clickstack/example-datasets/remote-demo-data) flow, against your `otel` database. Customers cannot finish paying for telescopes. Support escalated it. You confirm the cause in logs, traces, metrics, and one user's session.

ClickHouse Observability cannot query the public playground as a remote database. Connect ClickStack to **this** service instead. Set **Logs**, **Traces**, **Metrics**, and **Sessions** to database `otel`. Set the time picker to the **last 1 day**. Widen it if the error bars sit outside that window. The exact hours move each time you run the shift script.

1. Open **Search** on **Logs**. Filter `SeverityText` to `error`.

![Error logs, with a rise in the count](docs/images/demo-errors.webp)

2. Switch **Analysis Mode** to **Event Patterns**. Open **Failed to place order**. The events are from `frontend`. The body says the card charge failed because the Visa cache is full.

![Error patterns, including Failed to place order](docs/images/demo-patterns.webp)

3. Open one of those logs. The **Infrastructure** tab for `frontend` is flat, so this is not a frontend pod problem. Close it.

4. Open the **Trace** tab. Checkout crosses several services. The failing span is `payment`.

![Checkout trace ending in the payment service](docs/images/demo-trace.webp)

5. Switch the search source to **Traces**. Filter `ServiceName` to `payment` and `StatusCode` to `Error`. **Event Patterns** shows `Visa cache full: cannot add new item.` Open one, then **Infrastructure**, and set the span to 1 day. Memory and CPU on `payment` climb and then drop to 0, which is a pod restart.

6. Clear the error filter. Choose **Event Deltas**. Drag the spans slower than `1ms` and click **Filter by selection**. Those spans are Visa charges. The near-0ms spans are the cache errors.

7. Open **Chart Explorer**.
   - Data source **Traces**, metric **Maximum**, column **Duration**, where `ServiceName: payment`, group by `SpanAttributes['app.payment.card_type']`, last 1 day. Visa gets slower, then responses return in 0s.
   - Data source **Metrics**, metric **Maximum**, column `visa_validation_cache.size`, where `ServiceName: payment`. The cache climbs to `100,000` over 4–5 hours, then falls to `0`.

![Visa validation cache size for the payment service](docs/images/demo-cache.webp)

8. Open **Client Sessions**. Search `SpanAttributes.userEmail: Ronny.Windler` over the last 1 day. Press play. Scroll to the `500` on `/api/checkout`. Play from that span: checkout fails with no error on the page. Open its **Trace**. The `payment` span is the cache error.

![A customer session on the telescope shop](docs/images/demo-session.webp)

The incident: a change in `payment` filled a Visa cache to 100,000 entries, memory and CPU rose, Visa checkout slowed, and once the cache was full it rejected new cards and reported size 0.
