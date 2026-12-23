-- Блок 3. Индексы
--
-- Индексы для медленных запросов i01–i04 из 3_indexes/slow_queries.sql.
--
-- Правила:
--   - только операторы CREATE INDEX (можно UNIQUE, CONCURRENTLY, INCLUDE, WHERE),
--     не больше 4 штук; DROP, ALTER, SET и другие операторы запрещены;
--   - каждый оператор выполняется отдельно, на базе со схемой и данными 0_db;
--   - создавайте только те индексы, которые нужны: лишний индекс замедляет запись;
--   - CURRENT_DATE, NOW() и CURRENT_TIMESTAMP запрещены.
--
-- Планы до и после и объяснение — в 3_indexes/explain.md.
--
-- Ваш SQL код здесь

CREATE INDEX idx_operation_from_account_id_created_at ON operation (from_account_id, created_at)
WHERE from_account_id = 26573 
    AND created_at BETWEEN TIMESTAMP '2026-04-01 00:00:00' AND TIMESTAMP '2026-09-30 23:59:59';
 
CREATE INDEX idx_operation_from_account_id_created_at_november ON operation (from_account_id, created_at) INCLUDE (amount)
WHERE from_account_id = 26573 
    AND created_at >= TIMESTAMP '2026-11-01 00:00:00'
    AND created_at <  TIMESTAMP '2026-12-01 00:00:00';

CREATE INDEX idx_operation_status ON operation (created_at)
WHERE status = 'pending';

CREATE INDEX idx_operation_created_at ON operation (created_at) INCLUDE (amount)
WHERE kind = 'transfer'
  AND created_at >= TIMESTAMP '2026-11-01 00:00:00'
  AND created_at <  TIMESTAMP '2026-12-01 00:00:00';