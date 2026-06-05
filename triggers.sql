CREATE OR REPLACE FUNCTION trg_process_transaction_after_insert()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
    CALL process_transaction(NEW.transaction_id);
    RETURN NEW;
END;
$$;

CREATE TRIGGER after_transaction_insert_process
AFTER INSERT ON transactions
FOR EACH ROW
WHEN (NEW.status = 'PENDING')
EXECUTE FUNCTION trg_process_transaction_after_insert();



CREATE OR REPLACE FUNCTION trg_transaction_status_history()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
    INSERT INTO transaction_status_history (
        transaction_id,
        old_status,
        new_status
    )
    VALUES (
        NEW.transaction_id,
        OLD.status,
        NEW.status
    );

    RETURN NEW;
END;
$$;

CREATE TRIGGER after_transaction_status_update
AFTER UPDATE OF status ON transactions
FOR EACH ROW
WHEN (OLD.status IS DISTINCT FROM NEW.status)
EXECUTE FUNCTION trg_transaction_status_history();



CREATE OR REPLACE FUNCTION trg_audit_transactions()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
DECLARE
    v_customer_id BIGINT;
BEGIN
    SELECT a.customer_id
    INTO v_customer_id
    FROM accounts a
    WHERE a.account_id = COALESCE(NEW.account_id, OLD.account_id); -- returns first not null value

    INSERT INTO audit_log (
        table_name,
        operation,
        record_id,
        customer_id,
        old_data,
        new_data
    )
    VALUES (
        'transactions',
        TG_OP, -- variable in Postgres that contains the type of transaction
        COALESCE(NEW.transaction_id, OLD.transaction_id),
        v_customer_id,
        CASE WHEN TG_OP IN ('UPDATE', 'DELETE') THEN to_jsonb(OLD) ELSE NULL END,
        CASE WHEN TG_OP IN ('INSERT', 'UPDATE') THEN to_jsonb(NEW) ELSE NULL END
    );

    RETURN COALESCE(NEW, OLD);
END;
$$;

CREATE TRIGGER audit_transactions
AFTER INSERT OR UPDATE OR DELETE ON transactions
FOR EACH ROW
EXECUTE FUNCTION trg_audit_transactions();
