SHOW config_file;

CREATE EXTENSION IF NOT EXISTS pg_cron;

SELECT cron.schedule(
    'refresh_daily_fraud_summary',
    '0 1 * * *',
    'REFRESH MATERIALIZED VIEW mv_daily_fraud_summary;'
);

SELECT * FROM cron.job;

SELECT cron.unschedule('refresh_daily_fraud_summary');