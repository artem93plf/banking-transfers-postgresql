-- q02. Отделения со средним переводом выше среднего по банку
--
-- Отделения, в которых средняя сумма перевода выше средней суммы перевода по
-- всему банку. Отделение перевода — отделение клиента-отправителя (владельца
-- счёта from_account_id). Учитываются только переводы (kind = 'transfer') со
-- статусом done за весь период данных. avg_transfer — средняя сумма перевода
-- отделения, округлённая до 2 знаков; turnover_share — доля отделения в общей
-- сумме таких переводов банка в процентах (0–100), округлённая до 2 знаков.
--
-- Колонки (строго в этом порядке): branch_code, avg_transfer, turnover_share
-- Сортировка: avg_transfer по убыванию, branch_code
--
-- Один оператор SELECT (или WITH … SELECT), без точки с запятой внутри.
-- Колонки — ровно с этими именами и в этом порядке, сортировка — как указано.
-- «Сегодня» — 2026-12-01. CURRENT_DATE, NOW() и CURRENT_TIMESTAMP запрещены:
-- даты пишите явно.
--
-- Ваш SQL код здесь

SELECT b.code AS branch_code,
ROUND(AVG(o.amount), 2) AS avg_transfer,
(ROUND(SUM(o.amount) / 
    (SELECT SUM(amount) FROM operation 
    WHERE kind = 'transfer' AND 
    status = 'done') * 100, 2)) AS turnover_share 
FROM branch AS b 
JOIN client AS c ON c.branch_id = b.id
JOIN account AS a ON a.client_id = c.id 
JOIN operation AS o ON a.id = o.from_account_id  
WHERE o.kind = 'transfer' AND 
o.status = 'done'
GROUP BY b.id
HAVING AVG(o.amount) > (SELECT SUM(amount) / COUNT(*)
    FROM operation
    WHERE kind = 'transfer' AND status = 'done') 
ORDER BY avg_transfer DESC, branch_code