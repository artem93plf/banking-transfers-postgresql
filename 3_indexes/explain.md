# Блок 3: индексы и EXPLAIN

Ответьте своими словами на каждый вопрос.

Планы вставляйте блоками кода (```), можно сокращать до значимых строк.

**1. Для каждого из запросов i01, i02, i03: план до и после создания индекса (кусок вывода EXPLAIN ANALYZE), какой индекс вы создали и почему колонки в нём именно в таком порядке.**

### i01

До индекса

```text
 Gather Merge  (cost=9674.37..9674.83 rows=4 width=41) (actual time=20.404..25.278 rows=18 loops=1)
   ->  Sort  (cost=8674.34..8674.35 rows=2 width=41) (actual time=17.027..17.028 rows=6 loops=3)
         Sort Key: created_at
         ->  Parallel Seq Scan on operation  (cost=0.00..8674.33 rows=2 width=41) (actual time=5.020..16.944 rows=6 loops=3)
 Execution Time: 25.310 ms
```

После индекса

```text
 Sort  (cost=27.73..27.74 rows=6 width=41) (actual time=0.068..0.070 rows=18 loops=1)
   Sort Key: created_at
   ->  Bitmap Heap Scan on operation  (cost=4.17..27.65 rows=6 width=41) (actual time=0.035..0.059 rows=18 loops=1)
         ->  Bitmap Index Scan on idx_operation_from_account_id_created_at  (cost=0.00..4.17 rows=6 width=0) (actual time=0.027..0.027 rows=18 loops=1)
 Execution Time: 0.084 ms
```

Я сделал частичный индекс `idx_operation_from_account_id_created_at` для операций счёта 26573 за апрель–сентябрь. Первым идёт `from_account_id` потому что запрос ищет конкретный счёт. Вторым идёт `created_at` потому что нужен диапазон дат. После создания индекса PostgreSQL нашёл нужные строки через Bitmap Index Scan. Отдельная сортировка по времени осталась.

### i02

Замеры на PostgreSQL 18 после `VACUUM ANALYZE operation`.

До индекса

```text
Aggregate  (cost=9674.44..9674.45 rows=1 width=32) (actual time=14.896..18.218 rows=1.00 loops=1)
  ->  Gather  (cost=1000.00..9674.43 rows=1 width=7) (actual time=13.868..18.206 rows=2.00 loops=1)
        ->  Parallel Seq Scan on operation  (cost=0.00..8674.33 rows=1 width=7) (actual time=11.706..12.173 rows=0.67 loops=3)
              Rows Removed by Filter: 169386
Execution Time: 18.287 ms
```

После индекса

```text
Aggregate  (cost=4.15..4.16 rows=1 width=32) (actual time=0.031..0.031 rows=1.00 loops=1)
  ->  Index Only Scan using idx_operation_from_account_id_created_at_november on operation  (cost=0.13..4.14 rows=1 width=7) (actual time=0.025..0.026 rows=2.00 loops=1)
        Heap Fetches: 0
Execution Time: 0.069 ms
```

В частичный индекс попадают только исходящие операции счёта 26573 за ноябрь 2026 года. Первым идёт `from_account_id`, по которому задано равенство, затем `created_at`, по которому задан диапазон. Через `INCLUDE (amount)` я добавил в индекс сумму каждой операции. PostgreSQL прочитал обе суммы из индекса через `Index Only Scan` и вычислил `SUM(amount)`. В этом замере обращений к строкам таблицы не было (`Heap Fetches: 0`).

### i03

До индекса

```text
 Gather Merge  (cost=8658.06..8860.60 rows=1736 width=40) (actual time=20.274..26.041 rows=2119 loops=1)
   ->  Sort  (cost=7658.03..7660.20 rows=868 width=40) (actual time=17.528..17.558 rows=706 loops=3)
         Sort Key: created_at
         ->  Parallel Seq Scan on operation  (cost=0.00..7615.67 rows=868 width=40) (actual time=0.187..17.260 rows=706 loops=3)
               Filter: (status = 'pending'::text)
 Execution Time: 26.148 ms
```

После индекса

```text
 Index Scan using idx_operation_status on operation  (cost=0.28..92.33 rows=2270 width=40) (actual time=0.054..1.685 rows=2119 loops=1)
 Execution Time: 1.781 ms
```

Я сделал частичный индекс `idx_operation_status`. В него попадают только операции со статусом `pending`. В ключе одна колонка `created_at` потому что запросу нужны операции от старых к новым. После создания индекса PostgreSQL прочитал их в нужном порядке и отдельный Sort исчез.

**2. i04: нужен ли этому запросу индекс? Если да — какой, если нет — почему; подтвердите планом.**

До индекса

```text
 Finalize GroupAggregate  (cost=10725.53..15294.85 rows=35006 width=44) (actual time=25.334..30.037 rows=30 loops=1)
   ->  Gather Merge  (cost=10725.53..14476.54 rows=29322 width=44) (actual time=25.218..29.983 rows=90 loops=1)
         ->  Partial GroupAggregate  (cost=9725.50..10092.03 rows=14661 width=44) (actual time=19.924..22.260 rows=30 loops=3)
               ->  Sort  (cost=9725.50..9762.16 rows=14661 width=11) (actual time=19.828..20.425 rows=13670 loops=3)
                     Sort Key: ((created_at)::date)
                     ->  Parallel Seq Scan on operation  (cost=0.00..8710.99 rows=14661 width=11) (actual time=14.664..17.824 rows=13670 loops=3)
 Execution Time: 30.067 ms
```

После индекса

```text
 GroupAggregate  (cost=3975.40..4871.55 rows=35765 width=44) (actual time=13.895..20.847 rows=30 loops=1)
   ->  Sort  (cost=3975.40..4065.32 rows=35967 width=11) (actual time=13.646..15.437 rows=41010 loops=1)
         Sort Key: ((created_at)::date)
         ->  Index Only Scan using idx_operation_created_at on operation  (cost=0.29..1253.71 rows=35967 width=11) (actual time=0.054..7.782 rows=41010 loops=1)
               Heap Fetches: 0
 Execution Time: 21.285 ms
```

Для i04 я оставил частичный индекс `idx_operation_created_at`. В него попадают только переводы за ноябрь. Ключ `created_at` нужен для вычисления дня. Через `INCLUDE (amount)` в индексе хранится сумма для подсчёта оборота. PostgreSQL выбрал Index Only Scan и прочитал 41010 переводов без обращений к строкам таблицы. Это видно по Heap Fetches: 0. Сортировка по дням осталась. По этому замеру индекс для i04 нужен. С ним запрос выполнился за 21.285 мс вместо 30.067 мс.

**3. Почему на большой рабочей базе индексы создают с CONCURRENTLY и чем лишний индекс вредит записи?**

CONCURRENTLY нужен чтобы вставки и изменения данных могли продолжаться пока строится индекс. Так приложение может работать во время его создания. Лишний индекс замедляет запись потому что PostgreSQL приходится обновлять записи в нём при изменении данных.
