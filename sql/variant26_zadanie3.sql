-- Вариант 26: Пункт выдачи заказов (ПВЗ)
-- Задание 3: Бизнес-логика (триггер просрочки > 14 дней, отчёт, приватность)

SET search_path TO pvz_core_v26;

-- 1. Триггер: если заказ не выдан и лежит > 14 дней, выставляем статус 'overdue'
CREATE OR REPLACE FUNCTION fn_check_order_overdue()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
DECLARE
    v_overdue_status_id SMALLINT;
    v_picked_status_id SMALLINT;
BEGIN
    SELECT status_id INTO v_overdue_status_id
    FROM order_statuses
    WHERE code = 'overdue';

    SELECT status_id INTO v_picked_status_id
    FROM order_statuses
    WHERE code = 'picked_up';

    IF NEW.picked_up_at IS NULL
       AND v_overdue_status_id IS NOT NULL
       AND NEW.status_id IS DISTINCT FROM v_picked_status_id
       AND (CURRENT_TIMESTAMP - NEW.arrived_at) > INTERVAL '14 days'
    THEN
        NEW.status_id := v_overdue_status_id;
    END IF;

    RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_orders_check_overdue ON orders;

CREATE TRIGGER trg_orders_check_overdue
BEFORE INSERT OR UPDATE ON orders
FOR EACH ROW
EXECUTE FUNCTION fn_check_order_overdue();

-- 2. Отчёт: среднее время хранения по маркетплейсам
CREATE OR REPLACE VIEW v_avg_storage_by_marketplace AS
SELECT
    m.marketplace_id,
    m.name AS marketplace_name,
    COUNT(o.order_id) AS completed_orders_count,
    ROUND(
        AVG(EXTRACT(EPOCH FROM (o.picked_up_at - o.arrived_at)) / 86400.0)::NUMERIC,
        2
    ) AS avg_storage_days,
    ROUND(
        AVG(EXTRACT(EPOCH FROM (o.picked_up_at - o.arrived_at)) / 3600.0)::NUMERIC,
        2
    ) AS avg_storage_hours
FROM marketplaces m
LEFT JOIN orders o
    ON o.marketplace_id = m.marketplace_id
   AND o.picked_up_at IS NOT NULL
GROUP BY m.marketplace_id, m.name;

-- 3. Представление для сотрудника ПВЗ: скрываем содержимое заказа, оставляем габариты
CREATE OR REPLACE VIEW v_employee_orders_view AS
SELECT
    o.order_id,
    o.tracking_number,
    m.name AS marketplace_name,
    sc.cell_code,
    os.name AS status_name,
    o.dimensions_cm,
    o.weight_kg,
    o.arrived_at,
    o.picked_up_at,
    'СКРЫТО ДЛЯ СОТРУДНИКА'::TEXT AS item_content_masked
FROM orders o
JOIN marketplaces m ON m.marketplace_id = o.marketplace_id
LEFT JOIN storage_cells sc ON sc.cell_id = o.cell_id
JOIN order_statuses os ON os.status_id = o.status_id;
