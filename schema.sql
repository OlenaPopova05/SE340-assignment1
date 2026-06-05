CREATE DATABASE banking_fraud_monitoring;

DROP TABLE IF EXISTS audit_log CASCADE;
DROP TABLE IF EXISTS fraud_alerts CASCADE;
DROP TABLE IF EXISTS fraud_rules CASCADE;
DROP TABLE IF EXISTS transaction_status_history CASCADE;
DROP TABLE IF EXISTS transactions CASCADE;
DROP TABLE IF EXISTS cards CASCADE;
DROP TABLE IF EXISTS accounts CASCADE;
DROP TABLE IF EXISTS customers CASCADE;

CREATE TABLE customers (
    -- BIGSERIAL - PostgreSQL generates new id automatically, so you can just insert the client without id (BIGINT + auto-increment sequence)
    customer_id     BIGSERIAL PRIMARY KEY,
    first_name      VARCHAR(100) NOT NULL,
    last_name       VARCHAR(100) NOT NULL,
    email           VARCHAR(255) NOT NULL UNIQUE CHECK (email LIKE '%@%'),
    phone           VARCHAR(30),
    date_of_birth   DATE NOT NULL,
    country_code    CHAR(2) NOT NULL CHECK (country_code = UPPER(country_code)),
    created_at      TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    is_active       BOOLEAN NOT NULL DEFAULT TRUE
);

CREATE TABLE accounts (
    account_id      BIGSERIAL PRIMARY KEY,
    -- BIGINT - we take the existing value from customers table with this type
    -- ON UPDATE CASCADE - if customer_id is updated in customers table, then here it will be updated too
    -- ON DELETE RESTRICT - customer can not be deleted if they have any accounts
    customer_id     BIGINT NOT NULL REFERENCES customers(customer_id) ON UPDATE CASCADE ON DELETE RESTRICT,
    account_number  VARCHAR(50) NOT NULL UNIQUE,
    currency        CHAR(3) NOT NULL CHECK (currency IN ('UAH', 'USD', 'EUR')),
    balance         NUMERIC(14, 2) NOT NULL DEFAULT 0 CHECK (balance >= 0),
    status          VARCHAR(20) NOT NULL DEFAULT 'ACTIVE' CHECK (status IN ('ACTIVE', 'FROZEN', 'CLOSED')),
    opened_at       TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE cards (
    card_id           BIGSERIAL PRIMARY KEY,
    account_id        BIGINT NOT NULL REFERENCES accounts(account_id) ON UPDATE CASCADE ON DELETE RESTRICT,
    card_number_hash  VARCHAR(255) NOT NULL UNIQUE,
    card_last4        CHAR(4) NOT NULL CHECK (card_last4 ~ '^[0-9]{4}$'),
    card_type         VARCHAR(20) NOT NULL CHECK (card_type IN ('DEBIT', 'CREDIT')),
    status            VARCHAR(20) NOT NULL DEFAULT 'ACTIVE' CHECK (status IN ('ACTIVE', 'BLOCKED', 'EXPIRED', 'CLOSED')),
    expiration_date   DATE NOT NULL CHECK (expiration_date > created_at::DATE),
    created_at        TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE transactions (
    transaction_id    BIGSERIAL PRIMARY KEY,
    account_id        BIGINT NOT NULL REFERENCES accounts(account_id) ON UPDATE CASCADE ON DELETE RESTRICT,
    card_id           BIGINT REFERENCES cards(card_id) ON UPDATE CASCADE ON DELETE SET NULL,
    amount            NUMERIC(14, 2) NOT NULL CHECK (amount > 0),
    currency          CHAR(3) NOT NULL CHECK (currency IN ('UAH', 'USD', 'EUR')),
    transaction_type  VARCHAR(20) NOT NULL CHECK (transaction_type IN ('PURCHASE', 'WITHDRAWAL', 'DEPOSIT', 'TRANSFER')),
    merchant_name     VARCHAR(255),
    merchant_category VARCHAR(100),
    merchant_country  CHAR(2) NOT NULL CHECK (merchant_country = UPPER(merchant_country)),
    status            VARCHAR(20) NOT NULL DEFAULT 'PENDING' CHECK (status IN ('PENDING', 'APPROVED', 'DECLINED', 'FLAGGED')),
    risk_score        NUMERIC(5, 2) CHECK (risk_score IS NULL OR risk_score BETWEEN 0 AND 100),
    transaction_time  TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    created_at        TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at        TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE transaction_status_history (
    history_id      BIGSERIAL PRIMARY KEY,
    transaction_id  BIGINT NOT NULL REFERENCES transactions(transaction_id) ON UPDATE CASCADE ON DELETE CASCADE,
    old_status      VARCHAR(20) CHECK (old_status IS NULL OR old_status IN ('PENDING', 'APPROVED', 'DECLINED', 'FLAGGED')),
    new_status      VARCHAR(20) NOT NULL CHECK (new_status IN ('PENDING', 'APPROVED', 'DECLINED', 'FLAGGED')),
    changed_at      TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    changed_by      VARCHAR(100) NOT NULL DEFAULT CURRENT_USER
);

CREATE TABLE fraud_rules (
    rule_id          BIGSERIAL PRIMARY KEY,
    rule_name        VARCHAR(100) NOT NULL UNIQUE,
    description      TEXT,
    rule_type        VARCHAR(50) NOT NULL UNIQUE
                         CHECK (rule_type IN (
                                              'HIGH_AMOUNT',
                                              'HIGH_RISK_COUNTRY',
                                              'MULTIPLE_DAILY_TRANSACTIONS'
                                             )),
    threshold_value  NUMERIC(14, 2),
    risk_points      NUMERIC(5, 2) NOT NULL CHECK (risk_points BETWEEN 0 AND 100),
    is_active        BOOLEAN NOT NULL DEFAULT TRUE,
    created_at       TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE fraud_alerts (
    alert_id        BIGSERIAL PRIMARY KEY,
    transaction_id  BIGINT NOT NULL REFERENCES transactions(transaction_id) ON UPDATE CASCADE ON DELETE CASCADE,
    customer_id     BIGINT NOT NULL REFERENCES customers(customer_id) ON UPDATE CASCADE ON DELETE RESTRICT,
    rule_id         BIGINT REFERENCES fraud_rules(rule_id) ON UPDATE CASCADE ON DELETE SET NULL,
    reason          TEXT NOT NULL,
    risk_score      NUMERIC(5, 2) NOT NULL CHECK (risk_score BETWEEN 0 AND 100),
    status          VARCHAR(20) NOT NULL DEFAULT 'OPEN' CHECK (status IN ('OPEN', 'INVESTIGATING', 'RESOLVED', 'DISMISSED')),
    created_at      TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    resolved_at     TIMESTAMP
                          CHECK ((status IN ('RESOLVED', 'DISMISSED') AND resolved_at IS NOT NULL) OR
                                 (status IN ('OPEN', 'INVESTIGATING') AND resolved_at IS NULL))
);

CREATE TABLE audit_log (
    audit_id     BIGSERIAL PRIMARY KEY,
    table_name   VARCHAR(100) NOT NULL,
    operation    VARCHAR(20) NOT NULL CHECK (operation IN ('INSERT', 'UPDATE', 'DELETE')),
    record_id    BIGINT,
    customer_id  BIGINT REFERENCES customers(customer_id) ON UPDATE CASCADE ON DELETE SET NULL,
    old_data     JSONB,
    new_data     JSONB,
    changed_at   TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    changed_by   VARCHAR(100) NOT NULL DEFAULT CURRENT_USER
);
