BEGIN;

INSERT INTO roles (code, name)
SELECT 'role_' || lpad(i::text, 3, '0'), 'Роль ' || i
FROM generate_series(1, 200) AS i;

INSERT INTO users (role_id, full_name, email, phone, password_hash)
SELECT r.id, 'Пользователь ' || i,
       'user' || i || '@vector-pc.ru',
       '+791' || lpad((100000000 + i)::text, 9, '0'),
       '$2b$12$genhash' || lpad(i::text, 4, '0')
FROM generate_series(1, 200) AS i
JOIN roles r ON r.code = 'role_' || lpad(i::text, 3, '0');

INSERT INTO categories (slug, name, sort_order)
SELECT 'cat-' || lpad(i::text, 3, '0'), 'Категория ' || i, (i % 100)::smallint
FROM generate_series(1, 200) AS i;

INSERT INTO service_types (code, name, price_from)
SELECT 'srv_' || lpad(i::text, 3, '0'),
       (ARRAY['Диагностика', 'Ремонт', 'Апгрейд', 'Чистка'])[1 + (i % 4)] || ' #' || i,
       ((i % 50) * 100)::numeric(10,2)
FROM generate_series(1, 200) AS i;

INSERT INTO products (category_id, sku, name, tag, description, price)
SELECT (SELECT id FROM categories WHERE slug = 'pc'),
       'GEN-PC-' || lpad(i::text, 3, '0'),
       'VECTOR / TEST-' || i,
       (ARRAY['ИГРОВОЙ', 'ДЛЯ РАБОТЫ', 'УНИВЕРСАЛЬНЫЙ'])[1 + (i % 3)],
       'Тестовая сборка №' || i,
       (30000 + (i % 40) * 5000)::numeric(10,2)
FROM generate_series(1, 200) AS i;

INSERT INTO pc_specs (product_id, purpose, cpu, gpu, ram_gb, storage_gb, psu_watt)
SELECT p.id,
       (ARRAY['game', 'work', 'mixed']::purpose_type[])[1 + (i % 3)],
       (ARRAY['Ryzen 5 5600', 'Ryzen 5 7500F', 'Ryzen 7 7700', 'Core i5-13400F'])[1 + (i % 4)],
       (ARRAY['RTX 4060', 'RTX 4060 Ti', 'RTX 4070', 'RTX 4070 SUPER'])[1 + (i % 4)],
       (ARRAY[16, 32])[1 + (i % 2)]::smallint,
       (ARRAY[512, 1000, 2000])[1 + (i % 3)]::int,
       (ARRAY[550, 650, 750])[1 + (i % 3)]::smallint
FROM generate_series(1, 200) AS i
JOIN products p ON p.sku = 'GEN-PC-' || lpad(i::text, 3, '0');

INSERT INTO windows_licenses (product_id, edition, install_included)
SELECT p.id,
       (ARRAY['Home', 'Pro']::windows_edition[])[1 + (i % 2)],
       (i % 2 = 0)
FROM generate_series(1, 200) AS i
JOIN products p ON p.sku = 'GEN-PC-' || lpad(i::text, 3, '0');

INSERT INTO recommended_builds (purpose, budget_min, budget_max, product_id)
SELECT (ARRAY['game', 'mixed', 'work']::purpose_type[])[1 + (i % 3)],
       (1000000 + ((i - 1) / 3) * 15000)::numeric(10,2),
       (1000000 + ((i - 1) / 3) * 15000 + 15000)::numeric(10,2),
       p.id
FROM generate_series(1, 200) AS i
JOIN products p ON p.sku = 'GEN-PC-' || lpad(i::text, 3, '0');

INSERT INTO callback_requests (user_id, customer_name, customer_phone, service_type_id, comment, status, created_at)
SELECT u.id, 'Клиент ' || i,
       '+793' || lpad((100000000 + i)::text, 9, '0'),
       st.id,
       'Автотестовая заявка №' || i,
       (ARRAY['new', 'in_progress', 'done', 'cancelled']::request_status[])[1 + (i % 4)],
       now() - (i * interval '1 hour')
FROM generate_series(1, 200) AS i
JOIN users u ON u.email = 'user' || i || '@vector-pc.ru'
JOIN service_types st ON st.code = 'srv_' || lpad(i::text, 3, '0');

INSERT INTO orders (user_id, customer_name, customer_phone, total, status, created_at)
SELECT u.id, 'Покупатель ' || i,
       '+792' || lpad((100000000 + i)::text, 9, '0'),
       p.price * (1 + (i % 5)),
       (ARRAY['new', 'confirmed', 'shipped', 'delivered', 'cancelled']::order_status[])[1 + (i % 5)],
       now() - (i * interval '1 day')
FROM generate_series(1, 200) AS i
JOIN users u ON u.email = 'user' || i || '@vector-pc.ru'
JOIN products p ON p.sku = 'GEN-PC-' || lpad(i::text, 3, '0');

INSERT INTO order_items (order_id, product_id, quantity, unit_price)
SELECT o.id, p.id,
       (1 + (i % 5))::smallint,
       p.price
FROM generate_series(1, 200) AS i
JOIN orders o ON o.customer_phone = '+792' || lpad((100000000 + i)::text, 9, '0')
JOIN products p ON p.sku = 'GEN-PC-' || lpad(i::text, 3, '0');

COMMIT;
