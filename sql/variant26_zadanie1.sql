-- Вариант 26: Пункт выдачи заказов (ПВЗ)
-- Задание 1: Нормализация до 3НФ / BCNF (PostgreSQL 15+)

CREATE SCHEMA IF NOT EXISTS pvz_norm_v26;
SET search_path TO pvz_norm_v26;

-- Справочник клиентов (устранение дублирования ФИО и телефона клиента)
CREATE TABLE clients (
    client_id BIGSERIAL PRIMARY KEY,
    full_name VARCHAR(150) NOT NULL,
    phone VARCHAR(30) NOT NULL UNIQUE
);

-- Справочник маркетплейсов
CREATE TABLE marketplaces (
    marketplace_id BIGSERIAL PRIMARY KEY,
    name VARCHAR(120) NOT NULL UNIQUE
);

-- Справочник ячеек хранения
CREATE TABLE storage_cells (
    cell_id BIGSERIAL PRIMARY KEY,
    cell_code VARCHAR(30) NOT NULL UNIQUE,
    size_category VARCHAR(30) NOT NULL
);

-- Справочник статусов заказа
CREATE TABLE order_statuses (
    status_id SMALLSERIAL PRIMARY KEY,
    code VARCHAR(30) NOT NULL UNIQUE,
    title VARCHAR(100) NOT NULL UNIQUE
);

-- Нормализованная таблица заказов (3НФ / BCNF)
CREATE TABLE orders_3nf (
    order_id BIGSERIAL PRIMARY KEY,
    order_code VARCHAR(64) NOT NULL UNIQUE,
    client_id BIGINT NOT NULL REFERENCES clients(client_id),
    marketplace_id BIGINT NOT NULL REFERENCES marketplaces(marketplace_id),
    cell_id BIGINT REFERENCES storage_cells(cell_id),
    status_id SMALLINT NOT NULL REFERENCES order_statuses(status_id),
    item_summary TEXT NOT NULL,
    dimensions_cm VARCHAR(50) NOT NULL,
    arrived_at TIMESTAMP NOT NULL,
    picked_up_at TIMESTAMP,
    CONSTRAINT chk_orders_3nf_dates CHECK (
        picked_up_at IS NULL OR picked_up_at >= arrived_at
    )
);

-- Тестовые данные для проверки схемы
INSERT INTO marketplaces (name) VALUES
    ('Wildberries'),
    ('Ozon');

INSERT INTO storage_cells (cell_code, size_category) VALUES
    ('A-01', 'S'),
    ('B-12', 'M');

INSERT INTO order_statuses (code, title) VALUES
    ('arrived', 'Принят в ПВЗ'),
    ('picked_up', 'Выдан клиенту'),
    ('overdue', 'Просрочен');

INSERT INTO clients (full_name, phone) VALUES
    ('Иванов Иван Иванович', '+79001112233');

INSERT INTO orders_3nf (
    order_code, client_id, marketplace_id, cell_id, status_id,
    item_summary, dimensions_cm, arrived_at, picked_up_at
) VALUES (
    'PVZ-2026-0001',
    1,
    1,
    1,
    1,
    'Беспроводные наушники',
    '15x12x8',
    TIMESTAMP '2026-12-01 10:00:00',
    NULL
);
