CREATE OR REPLACE VIEW vw_recent_transactions AS
SELECT
    t.transaction_id,
    c.customer_id,
    c.first_name,
    c.last_name,
    t.amount,
    t.currency,
    t.transaction_type,
    t.merchant_name,
    t.merchant_country,
    t.status,
    t.risk_score,
    t.transaction_time
FROM transactions t
JOIN accounts a USING (account_id)
JOIN customers c USING (customer_id)
ORDER BY t.transaction_time DESC;


CREATE OR REPLACE VIEW vw_flagged_transactions AS
SELECT
    t.transaction_id,
    c.customer_id,
    c.first_name,
    c.last_name,
    t.amount,
    t.currency,
    t.merchant_name,
    t.merchant_country,
    t.status,
    t.risk_score,
    fa.reason,
    fa.created_at AS alert_created_at
FROM transactions t
JOIN accounts a USING (account_id)
JOIN customers c USING (customer_id)
JOIN fraud_alerts fa USING (transaction_id)
WHERE t.status = 'FLAGGED';


CREATE OR REPLACE VIEW vw_customer_risk_profile AS
SELECT
    c.customer_id,
    c.first_name,
    c.last_name,
    COUNT(t.transaction_id) AS total_transactions,
    COUNT(*) FILTER (WHERE t.status = 'FLAGGED') AS flagged_transactions,
    COALESCE(AVG(t.risk_score), 0) AS average_risk_score,
    COUNT(fa.alert_id) AS fraud_alerts
FROM customers c
JOIN accounts a USING (customer_id)
JOIN transactions t USING (account_id)
JOIN fraud_alerts fa USING (transaction_id)
GROUP BY c.customer_id, c.first_name, c.last_name;


CREATE MATERIALIZED VIEW mv_daily_fraud_summary AS
SELECT
    t.transaction_time::DATE AS transaction_date,
    COUNT(t.transaction_id) AS total_transactions,
    SUM(t.amount) AS total_transaction_amount,
    COUNT(*) FILTER (WHERE t.status = 'FLAGGED') AS flagged_transactions,
    COALESCE(SUM(t.amount) FILTER (WHERE t.status = 'FLAGGED'), 0) AS suspicious_transaction_amount,
    COALESCE(AVG(t.risk_score), 0) AS average_risk_score,
    COUNT(fa.alert_id) AS total_fraud_alerts
FROM transactions t
LEFT JOIN fraud_alerts fa USING (transaction_id) -- to count all transactions for the day even if they do not have alerts
GROUP BY t.transaction_time::DATE;
