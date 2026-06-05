INSERT INTO customers (first_name, last_name, email, phone, date_of_birth, country_code)
VALUES
    ('Olena', 'Popova', 'olena.popova@example.com', '+380501112233', '2003-05-10', 'UA'),
    ('Ivan', 'Shevchenko', 'ivan.shevchenko@example.com', '+380672223344', '1995-02-15', 'UA'),
    ('Anna', 'Koval', 'anna.koval@example.com', '+380933334455', '1988-11-20', 'UA'),
    ('John', 'Smith', 'john.smith@example.com', '+12025550101', '1990-07-08', 'US'),
    ('Maria', 'Nowak', 'maria.nowak@example.com', '+48123123123', '1998-03-25', 'PL');

INSERT INTO accounts (customer_id, account_number, currency, balance, status)
VALUES
    (1, 'UAH-ACC-0001', 'UAH', 50000.00, 'ACTIVE'),
    (2, 'UAH-ACC-0002', 'UAH', 25000.00, 'ACTIVE'),
    (3, 'USD-ACC-0003', 'USD', 3000.00, 'ACTIVE'),
    (4, 'EUR-ACC-0004', 'EUR', 4500.00, 'ACTIVE'),
    (5, 'UAH-ACC-0005', 'UAH', 80000.00, 'ACTIVE');

INSERT INTO cards (account_id, card_number_hash, card_last4, card_type, status, expiration_date)
VALUES
    (1, 'hash_card_1111', '1111', 'DEBIT', 'ACTIVE', '2029-12-31'),
    (2, 'hash_card_2222', '2222', 'DEBIT', 'ACTIVE', '2028-10-31'),
    (3, 'hash_card_3333', '3333', 'CREDIT', 'ACTIVE', '2030-05-31'),
    (4, 'hash_card_4444', '4444', 'DEBIT', 'ACTIVE', '2029-08-31'),
    (5, 'hash_card_5555', '5555', 'CREDIT', 'ACTIVE', '2030-01-31');

INSERT INTO fraud_rules (rule_name, description, rule_type, threshold_value, risk_points)
VALUES
    ('High amount transaction', 'Transaction amount is greater than 10000', 'HIGH_AMOUNT', 10000, 30),
    ('High-risk country', 'Transaction is made in a high-risk country', 'HIGH_RISK_COUNTRY', NULL, 25),
    ('Multiple daily transactions', 'Customer has more than 5 transactions per day', 'MULTIPLE_DAILY_TRANSACTIONS', 5, 15)

INSERT INTO transactions (
    account_id,
    card_id,
    amount,
    currency,
    transaction_type,
    merchant_name,
    merchant_category,
    merchant_country,
    status,
    risk_score,
    transaction_time
)
VALUES
    -- Normal transactions
    (1, 1, 500.00, 'UAH', 'PURCHASE', 'Silpo', 'GROCERY', 'UA', 'PENDING', NULL, '2026-06-05 10:15:00'),
    (2, 2, 1200.00, 'UAH', 'PURCHASE', 'Rozetka', 'ELECTRONICS', 'UA', 'PENDING', NULL, '2026-06-05 12:30:00'),
    (3, 3, 150.00, 'USD', 'PURCHASE', 'Amazon', 'ONLINE_SHOPPING', 'US', 'PENDING', NULL, '2026-06-05 14:45:00'),

    -- Suspicious: high amount
    (1, 1, 20000.00, 'UAH', 'PURCHASE', 'Luxury Store', 'LUXURY', 'UA', 'PENDING', NULL, '2026-06-05 16:20:00'),

    -- Suspicious: high-risk country
    (1, 1, 15000.00, 'UAH', 'PURCHASE', 'Unknown Merchant', 'OTHER', 'RU', 'PENDING', NULL, '2026-06-05 23:50:00'),

    -- Deposit transaction
    (1, NULL, 10000.00, 'UAH', 'DEPOSIT', 'Bank Deposit', 'BANKING', 'UA', 'PENDING', NULL, '2026-06-06 09:00:00');

SELECT * FROM customers;
SELECT * FROM accounts;
SELECT * FROM cards;
SELECT * FROM fraud_rules;

SELECT * FROM transactions;
SELECT * FROM fraud_alerts;

UPDATE transactions
SET status = 'DECLINED'
WHERE transaction_id = 1;

SELECT * FROM transaction_status_history;
SELECT * FROM audit_log;
