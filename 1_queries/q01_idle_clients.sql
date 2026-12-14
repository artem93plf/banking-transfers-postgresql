-- q01. Клиенты без исходящих операций за ноябрь
--
-- Клиенты отделения с кодом MSK-01, у которых за ноябрь 2026 года (с
-- 2026-11-01 включительно до 2026-12-01 не включительно) нет ни одной
-- исходящей операции. Исходящая операция — любая операция (любого вида и
-- статуса), у которой from_account_id — один из счетов клиента. Для каждого
-- клиента выведите число всех его счетов (любого вида и статуса).
--
-- Колонки (строго в этом порядке): client_id, full_name, accounts_count
-- Сортировка: client_id
--
-- Один оператор SELECT (или WITH … SELECT), без точки с запятой внутри.
-- Колонки — ровно с этими именами и в этом порядке, сортировка — как указано.
-- «Сегодня» — 2026-12-01. CURRENT_DATE, NOW() и CURRENT_TIMESTAMP запрещены:
-- даты пишите явно.
--
-- Ваш SQL код здесь


SELECT c.id AS client_id, c.full_name, COUNT(a.id) AS accounts_count
FROM client AS c 
LEFT JOIN account AS a ON a.client_id = c.id 
LEFT JOIN branch AS b ON b.id = c.branch_id
WHERE b.code = 'MSK-01' AND NOT EXISTS (
    SELECT 1
    FROM operation AS o
    JOIN account AS ac ON ac.id = o.from_account_id
    WHERE ac.client_id = c.id AND 
    o.created_at >= '2026-11-01' AND
    o.created_at < '2026-12-01'
)
GROUP BY (c.id, full_name)
ORDER BY client_id