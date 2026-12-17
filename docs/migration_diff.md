# Сравнение схемы «было → стало» — Задание 4 (QR-выдача)

## Было
* В таблице `orders` не было явного признака поддержки QR-выдачи.
* Выдача фиксировалась только в таблице `pickups` (`pickup_id`, `order_id`, `client_id`, `shift_id`, `issued_at`) без хранения одноразового/временного QR-токена, срока жизни кода, статуса его использования и отметки о сканировании сотрудником.

## Стало
* В таблицу `orders` добавлено поле `qr_pickup_enabled BOOLEAN NOT NULL DEFAULT TRUE`.
* Добавлена таблица `pickup_qr_codes` для хранения хеша QR-токена (`qr_token_hash`), статуса (`active`, `used`, `expired`, `revoked`), времени создания (`created_at`), срока действия (`expires_at`), времени сканирования (`scanned_at`) и сотрудника, подтвердившего выдачу (`verified_by_employee_id`).
* Добавлены индексы `idx_pickup_qr_codes_order_id` и `idx_pickup_qr_codes_status_expires` для быстрой проверки кода на выдаче.
