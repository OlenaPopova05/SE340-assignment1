CREATE OR REPLACE FUNCTION is_high_risk_country(p_country_code CHAR(2))
RETURNS BOOLEAN
LANGUAGE plpgsql
AS $$
BEGIN
    RETURN p_country_code IN ('IR', 'KP', 'SY', 'RU', 'BY'); -- iran, north korea, syria, russia, belarus
END;
$$;

CREATE OR REPLACE FUNCTION calculate_transaction_risk_score(p_transaction_id BIGINT)
RETURNS NUMERIC(5,2)
LANGUAGE plpgsql
AS $$
DECLARE
    v_score NUMERIC(5,2) := 0;

    v_amount NUMERIC(14,2);
    v_merchant_country CHAR(2);
    v_transaction_time TIMESTAMP;
    v_account_id BIGINT;

    v_threshold NUMERIC(14,2);
    v_points NUMERIC(5,2);
    v_daily_count INTEGER;
BEGIN
    SELECT
        t.amount,
        t.merchant_country,
        t.transaction_time,
        t.account_id
    INTO
        v_amount,
        v_merchant_country,
        v_transaction_time,
        v_account_id
    FROM transactions t
    WHERE t.transaction_id = p_transaction_id;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Transaction with id % not found', p_transaction_id;
    END IF;

    SELECT threshold_value, risk_points
    INTO v_threshold, v_points
    FROM fraud_rules
    WHERE rule_type = 'HIGH_AMOUNT'
      AND is_active = TRUE;

    IF FOUND AND v_amount > v_threshold THEN
        v_score := v_score + v_points;
    END IF;

    SELECT risk_points
    INTO v_points
    FROM fraud_rules
    WHERE rule_type = 'HIGH_RISK_COUNTRY'
      AND is_active = TRUE;

    IF FOUND AND is_high_risk_country(v_merchant_country) THEN
        v_score := v_score + v_points;
    END IF;

    SELECT threshold_value, risk_points
    INTO v_threshold, v_points
    FROM fraud_rules
    WHERE rule_type = 'MULTIPLE_DAILY_TRANSACTIONS'
      AND is_active = TRUE;

    IF FOUND THEN
        SELECT COUNT(*)
        INTO v_daily_count
        FROM transactions
        WHERE account_id = v_account_id
          AND transaction_time::DATE = v_transaction_time::DATE;

        IF v_daily_count > v_threshold THEN
            v_score := v_score + v_points;
        END IF;
    END IF;

    RETURN LEAST(v_score, 100);
END;
$$;