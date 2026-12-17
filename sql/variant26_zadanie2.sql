-- Вариант 26: Пункт выдачи заказов (ПВЗ)
-- Задание 2: Основная схема базы данных (13 таблиц, PostgreSQL 15+)

CREATE SCHEMA IF NOT EXISTS pvz_core_v26;
SET search_path TO pvz_core_v26;

-- 1. Маркетплейсы-партнёры
CREATE TABLE marketplaces (
    marketplace_id BIGSERIAL PRIMARY KEY,
    name VARCHAR(120) NOT NULL UNIQUE,
    commission_rate NUMERIC(5,2) NOT NULL DEFAULT 0.00 CHECK (commission_rate >= 0),
    free_storage_days INT NOT NULL DEFAULT 14 CHECK (free_storage_days >= 0)
);

-- 2. Клиенты
CREATE TABLE clients (
    client_id BIGSERIAL PRIMARY KEY,
    full_name VARCHAR(150) NOT NULL,
    phone VARCHAR(30) NOT NULL UNIQUE,
    email VARCHAR(150),
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- 3. Сотрудники ПВЗ
CREATE TABLE employees (
    employee_id BIGSERIAL PRIMARY KEY,
    full_name VARCHAR(150) NOT NULL,
    role_name VARCHAR(50) NOT NULL CHECK (role_name IN ('operator', 'senior_operator', 'manager')),
    phone VARCHAR(30) NOT NULL UNIQUE,
    is_active BOOLEAN NOT NULL DEFAULT TRUE
);

-- 4. Смены сотрудников
CREATE TABLE shifts (
    shift_id BIGSERIAL PRIMARY KEY,
    employee_id BIGINT NOT NULL REFERENCES employees(employee_id),
    opened_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    closed_at TIMESTAMP,
    CONSTRAINT chk_shifts_dates CHECK (closed_at IS NULL OR closed_at >= opened_at)
);

-- 5. Ячейки / места хранения
CREATE TABLE storage_cells (
    cell_id BIGSERIAL PRIMARY KEY,
    cell_code VARCHAR(30) NOT NULL UNIQUE,
    zone_name VARCHAR(50) NOT NULL,
    max_weight_kg NUMERIC(6,2) NOT NULL CHECK (max_weight_kg > 0),
    is_occupied BOOLEAN NOT NULL DEFAULT FALSE
);

-- 6. Статусы заказов
CREATE TABLE order_statuses (
    status_id SMALLSERIAL PRIMARY KEY,
    code VARCHAR(30) NOT NULL UNIQUE,
    name VARCHAR(100) NOT NULL UNIQUE
);

-- 7. Заказы
CREATE TABLE orders (
    order_id BIGSERIAL PRIMARY KEY,
    tracking_number VARCHAR(64) NOT NULL UNIQUE,
    marketplace_id BIGINT NOT NULL REFERENCES marketplaces(marketplace_id),
    client_id BIGINT NOT NULL REFERENCES clients(client_id),
    cell_id BIGINT REFERENCES storage_cells(cell_id),
    status_id SMALLINT NOT NULL REFERENCES order_statuses(status_id),
    item_content TEXT NOT NULL,
    dimensions_cm VARCHAR(50) NOT NULL,
    weight_kg NUMERIC(6,2) NOT NULL CHECK (weight_kg > 0),
    declared_value NUMERIC(12,2) NOT NULL DEFAULT 0.00 CHECK (declared_value >= 0),
    arrived_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    picked_up_at TIMESTAMP,
    CONSTRAINT chk_orders_dates CHECK (picked_up_at IS NULL OR picked_up_at >= arrived_at)
);

-- 8. Приёмки заказов от курьеров
CREATE TABLE courier_receipts (
    receipt_id BIGSERIAL PRIMARY KEY,
    order_id BIGINT NOT NULL UNIQUE REFERENCES orders(order_id),
    shift_id BIGINT NOT NULL REFERENCES shifts(shift_id),
    courier_name VARCHAR(150) NOT NULL,
    received_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    notes TEXT
);

-- 9. Выдачи заказов клиентам
CREATE TABLE pickups (
    pickup_id BIGSERIAL PRIMARY KEY,
    order_id BIGINT NOT NULL UNIQUE REFERENCES orders(order_id),
    client_id BIGINT NOT NULL REFERENCES clients(client_id),
    shift_id BIGINT NOT NULL REFERENCES shifts(shift_id),
    issued_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- 10. Возвраты заказов
CREATE TABLE returns (
    return_id BIGSERIAL PRIMARY KEY,
    order_id BIGINT NOT NULL REFERENCES orders(order_id),
    shift_id BIGINT NOT NULL REFERENCES shifts(shift_id),
    reason VARCHAR(255) NOT NULL,
    returned_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- 11. Претензии по заказам
CREATE TABLE claims (
    claim_id BIGSERIAL PRIMARY KEY,
    order_id BIGINT NOT NULL REFERENCES orders(order_id),
    client_id BIGINT NOT NULL REFERENCES clients(client_id),
    description TEXT NOT NULL,
    status VARCHAR(30) NOT NULL DEFAULT 'open'
        CHECK (status IN ('open', 'in_review', 'resolved', 'rejected')),
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- 12. Штрафы за просрочку хранения
CREATE TABLE storage_penalties (
    penalty_id BIGSERIAL PRIMARY KEY,
    order_id BIGINT NOT NULL REFERENCES orders(order_id),
    overdue_days INT NOT NULL CHECK (overdue_days > 0),
    amount NUMERIC(10,2) NOT NULL CHECK (amount >= 0),
    calculated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- 13. Оплаты
CREATE TABLE payments (
    payment_id BIGSERIAL PRIMARY KEY,
    order_id BIGINT NOT NULL REFERENCES orders(order_id),
    client_id BIGINT NOT NULL REFERENCES clients(client_id),
    penalty_id BIGINT REFERENCES storage_penalties(penalty_id),
    amount NUMERIC(10,2) NOT NULL CHECK (amount > 0),
    method VARCHAR(30) NOT NULL CHECK (method IN ('card', 'sbp', 'cash')),
    paid_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- Индексы для ускорения выборок и соединений
CREATE INDEX idx_shifts_employee_id ON shifts(employee_id);
CREATE INDEX idx_orders_marketplace_id ON orders(marketplace_id);
CREATE INDEX idx_orders_client_id ON orders(client_id);
CREATE INDEX idx_orders_cell_id ON orders(cell_id);
CREATE INDEX idx_orders_status_id ON orders(status_id);
CREATE INDEX idx_orders_arrived_at ON orders(arrived_at);
CREATE INDEX idx_pickups_issued_at ON pickups(issued_at);
CREATE INDEX idx_returns_order_id ON returns(order_id);
CREATE INDEX idx_claims_order_id ON claims(order_id);
CREATE INDEX idx_penalties_order_id ON storage_penalties(order_id);
CREATE INDEX idx_payments_order_id ON payments(order_id);
