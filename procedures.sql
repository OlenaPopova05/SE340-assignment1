CREATE OR REPLACE PROCEDURE create_fraud_alert(
    p_transaction_id BIGINT,
    p_reason TEXT,
    p_risk_score NUMERIC(5,2)
)
LANGUAGE plpgsql
AS $$
DECLARE
    v_customer_id BIGINT;
BEGIN
    SELECT a.customer_id
    INTO v_customer_id
    FROM transactions t
    JOIN accounts a USING (account_id)
    WHERE t.transaction_id = p_transaction_id;

    INSERT INTO fraud_alerts (
        transaction_id,
        customer_id,
        reason,
        risk_score
    )
    VALUES (
        p_transaction_id,
        v_customer_id,
        p_reason,
        p_risk_score
    );
END;
$$;

CREATE OR REPLACE PROCEDURE process_transaction(p_transaction_id BIGINT)
LANGUAGE plpgsql
AS $$
DECLARE
    v_risk_score NUMERIC(5,2);
BEGIN
    v_risk_score := calculate_transaction_risk_score(p_transaction_id);

    IF v_risk_score >= 50 THEN
        UPDATE transactions
        SET risk_score = v_risk_score,
            status = 'FLAGGED',
            updated_at = CURRENT_TIMESTAMP
        WHERE transaction_id = p_transaction_id;

        CALL create_fraud_alert(
            p_transaction_id,
            'High transaction risk score',
            v_risk_score
        );
    ELSE
        UPDATE transactions
        SET risk_score = v_risk_score,
            status = 'APPROVED',
            updated_at = CURRENT_TIMESTAMP
        WHERE transaction_id = p_transaction_id;
    END IF;
END;
$$;
