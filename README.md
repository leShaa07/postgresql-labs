# База данных маркетплейса на PostgreSQL

В первой лабораторной работе я спроектировал схему для каталога товаров, заказов, оплаты, доставки и отзывов. Один товар может входить в несколько категорий. Связь между товарами и категориями хранится в таблице `product_category`.

- [Отчёт](report.md) — бизнес-правила, нормализация до 3НФ и словарь данных.
- [ER-диаграмма](marketplace.vuerd.json) — исходный файл для Vuerd.
- [SQL-скрипт](lab_01/schema.sql) — 11 таблиц, ограничения, индексы и триггеры.

## Запуск

Проверено на PostgreSQL 18.6. Выполните команды из корня репозитория в терминале с доступом к PostgreSQL.

> **Важно.** Скрипт удаляет схему `marketplace` вместе с её содержимым. Используйте отдельную пустую базу.

```sh
createdb marketplace_lab
psql -d marketplace_lab -v ON_ERROR_STOP=1 --single-transaction -f lab_01/schema.sql
psql -d marketplace_lab -c "SELECT table_name FROM information_schema.tables WHERE table_schema = 'marketplace' ORDER BY table_name;"
```

Последняя команда должна вывести 11 таблиц.
