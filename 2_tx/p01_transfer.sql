-- p01. Процедура transfer(p_from_number TEXT, p_to_number TEXT, p_amount NUMERIC)
--
-- Перевод суммы p_amount со счёта с номером p_from_number на счёт с номером p_to_number.
--
-- Ошибки — RAISE EXCEPTION … USING ERRCODE = '<код>':
--   BA001 — сумма <= 0 или перевод на тот же счёт;
--   BA002 — счёт не найден или закрыт;
--   BA003 — недостаточно средств.
--
-- Требования:
--   - обе строки account блокируются SELECT … FOR UPDATE в порядке возрастания id
--     (сначала счёт с меньшим id, потом с большим — независимо от того, откуда
--     и куда перевод);
--   - статус и остаток проверяются уже после блокировки;
--   - успешный перевод уменьшает остаток отправителя, увеличивает остаток
--     получателя и добавляет в operation строку kind = 'transfer', status = 'done'
--     (created_at не передавайте — его ставит DEFAULT);
--   - при любой ошибке ничего не меняется;
--   - без COMMIT и ROLLBACK внутри: транзакцией управляет вызывающий.
--
-- Пример вызова: CALL transfer('40817810000000000001', '40817810000000000002', 100.00)
--
-- Каркас (раскомментируйте и допишите):
--
CREATE PROCEDURE transfer(p_from_number TEXT, p_to_number TEXT, p_amount NUMERIC)
LANGUAGE plpgsql
AS $$
DECLARE
    v_from_id INT;
    v_from_status TEXT;
    v_from_balance NUMERIC;

    v_to_id INT;
    v_to_status TEXT;

    v_rec RECORD;
BEGIN
    IF p_from_number IS NULL OR p_to_number IS NULL THEN 
        RAISE EXCEPTION 'счёт не найден или закрыт'
            USING ERRCODE = 'BA002';
    END IF;

    IF p_amount <= 0 OR p_from_number = p_to_number THEN
        RAISE EXCEPTION 'сумма <= 0 или перевод на тот же счёт'
            USING ERRCODE = 'BA001';
    END IF;

    FOR v_rec IN 
        SELECT id, number, status, balance 
        FROM account 
        WHERE number IN (p_from_number, p_to_number)
        ORDER BY id ASC 
        FOR UPDATE 
    LOOP 
        IF v_rec.number = p_from_number THEN 
            v_from_id := v_rec.id;
            v_from_status := v_rec.status;
            v_from_balance := v_rec.balance;
        ELSIF v_rec.number = p_to_number THEN 
            v_to_id := v_rec.id;
            v_to_status := v_rec.status;
        END IF;
    END LOOP;

    IF v_from_id IS NULL OR v_to_id IS NULL OR 
    v_from_status = 'closed' OR v_to_status = 'closed' THEN 
        RAISE EXCEPTION 'счёт не найден или закрыт' 
            USING ERRCODE = 'BA002';
    END IF;

    IF v_from_balance < p_amount THEN 
        RAISE EXCEPTION 'недостаточно средств'
            USING ERRCODE = 'BA003';
    END IF;

    UPDATE account
    SET balance = balance - p_amount
    WHERE id = v_from_id;

    UPDATE account
    SET balance = balance + p_amount
    WHERE id = v_to_id;

    INSERT INTO operation (from_account_id, to_account_id, amount, kind, status)
    VALUES (v_from_id, v_to_id, p_amount, 'transfer', 'done');
END;
$$;




