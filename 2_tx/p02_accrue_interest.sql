-- p02. Процедура accrue_interest(p_date DATE)
--
-- Начисление дневных процентов за дату p_date по всем активным вкладам
-- (kind = 'deposit', status = 'active').
--
-- Требования:
--   - сумма начисления: ROUND(balance * rate / 100 / 365, 2); если она 0 —
--     вклад пропускается;
--   - начисление увеличивает остаток вклада и добавляет в operation строку
--     kind = 'interest', status = 'done', to_account_id = вклад, interest_date = p_date;
--   - всё или ничего: при любой ошибке не меняется ни один счёт;
--   - повторный вызов на ту же дату ничего не начисляет и не падает с ошибкой;
--   - перед изменением вклады блокируются SELECT … ORDER BY id FOR UPDATE
--     (тот же порядок по id, что в transfer): процедура работает параллельно
--     с переводами без потери обновлений и без взаимных блокировок;
--   - без COMMIT и ROLLBACK внутри: транзакцией управляет вызывающий.
--
-- Пример вызова: CALL accrue_interest(DATE '2026-11-30')
--
-- Каркас (раскомментируйте и допишите):
--
CREATE PROCEDURE accrue_interest(p_date DATE)
LANGUAGE plpgsql
AS $$
DECLARE
    v_rec RECORD;
    v_interest NUMERIC;
BEGIN
    IF p_date IS NULL THEN 
        RAISE EXCEPTION 'дата не установлена'
            USING ERRCODE = 'BA002';
    END IF;

    FOR v_rec IN 
        SELECT id, balance, rate
        FROM account
        WHERE kind = 'deposit' AND status = 'active'
        ORDER BY id ASC 
        FOR UPDATE
    LOOP
        IF EXISTS (
            SELECT 1
            FROM operation
            WHERE to_account_id = v_rec.id AND 
                kind = 'interest' AND 
                interest_date = p_date 
        ) THEN 
            CONTINUE;
        END IF;
    
    v_interest := ROUND(v_rec.balance * v_rec.rate / 100 / 365, 2);

    IF v_interest IS NULL OR v_interest <= 0 THEN 
        CONTINUE;
    END IF;

    UPDATE account
    SET balance = balance + v_interest
    WHERE id = v_rec.id;

    INSERT INTO operation (kind, status, to_account_id, interest_date, amount)
    VALUES ('interest', 'done', v_rec.id, p_date, v_interest);
    END LOOP;
END;
$$;

