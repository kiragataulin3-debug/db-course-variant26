-- Вариант 26: Пункт выдачи заказов (ПВЗ)
-- Задание 4: Миграция схемы под QR-выдачу (PostgreSQL 15+)

SET search_path TO pvz_core_v26;

-- Флаг поддержки QR-выдачи для заказа
ALTER TABLE orders
    ADD COLUMN IF NOT EXISTS qr_pickup_enabled BOOLEAN NOT NULL DEFAULT TRUE;

-- Таблица одноразовых/временных QR-кодов для выдачи заказов
CREATE TABLE IF NOT EXISTS pickup_qr_codes (
    qr_code_id BIGSERIAL PRIMARY KEY,
    order_id BIGINT NOT NULL REFERENCES orders(order_id),
    qr_token_hash VARCHAR(128) NOT NULL UNIQUE,
    status VARCHAR(20) NOT NULL DEFAULT 'active'
        CHECK (status IN ('active', 'used', 'expired', 'revoked')),
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    expires_at TIMESTAMP NOT NULL,
    scanned_at TIMESTAMP,
    verified_by_employee_id BIGINT REFERENCES employees(employee_id),
    CONSTRAINT chk_qr_expiration CHECK (expires_at > created_at),
    CONSTRAINT chk_qr_scan_time CHECK (scanned_at IS NULL OR scanned_at >= created_at)
);

CREATE INDEX IF NOT EXISTS idx_pickup_qr_codes_order_id ON pickup_qr_codes(order_id);
CREATE INDEX IF NOT EXISTS idx_pickup_qr_codes_status_expires ON pickup_qr_codes(status, expires_at);
