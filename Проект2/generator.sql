BEGIN;

CREATE EXTENSION IF NOT EXISTS btree_gist;

CREATE TYPE purpose_type AS ENUM ('game', 'work', 'mixed');
CREATE TYPE windows_edition AS ENUM ('Home', 'Pro');
CREATE TYPE request_status AS ENUM ('new', 'in_progress', 'done', 'cancelled');
CREATE TYPE order_status AS ENUM ('new', 'confirmed', 'shipped', 'delivered', 'cancelled');

-- 1. Роли и пользователи
CREATE TABLE roles (
  id   SERIAL PRIMARY KEY,
  code VARCHAR(30) NOT NULL UNIQUE,
  name VARCHAR(50) NOT NULL
);

CREATE TABLE users (
  id            BIGSERIAL PRIMARY KEY,
  role_id       INT          NOT NULL REFERENCES roles(id),
  full_name     VARCHAR(100) NOT NULL,
  email         VARCHAR(120) NOT NULL UNIQUE,
  phone         VARCHAR(12)  NOT NULL UNIQUE CHECK (phone ~ '^\+7[0-9]{10}$'),
  password_hash TEXT         NOT NULL,
  created_at    TIMESTAMPTZ  NOT NULL DEFAULT now()
);

-- 2. Каталог товаров
CREATE TABLE categories (
  id         SERIAL PRIMARY KEY,
  slug       VARCHAR(50)  NOT NULL UNIQUE,
  name       VARCHAR(100) NOT NULL,
  sort_order SMALLINT     NOT NULL DEFAULT 0
);

CREATE TABLE products (
  id          BIGSERIAL PRIMARY KEY,
  category_id INT           NOT NULL REFERENCES categories(id),
  sku         VARCHAR(30)   NOT NULL UNIQUE,
  name        VARCHAR(150)  NOT NULL,
  tag         VARCHAR(40),
  description TEXT,
  price       NUMERIC(10,2) NOT NULL CHECK (price >= 0),
  image_path  VARCHAR(255),
  is_active   BOOLEAN       NOT NULL DEFAULT TRUE,
  created_at  TIMESTAMPTZ   NOT NULL DEFAULT now()
);
CREATE INDEX idx_products_category ON products (category_id) WHERE is_active;

CREATE TABLE pc_specs (
  product_id BIGINT PRIMARY KEY REFERENCES products(id) ON DELETE CASCADE,
  purpose    purpose_type NOT NULL,
  cpu        VARCHAR(100) NOT NULL,
  gpu        VARCHAR(100) NOT NULL,
  ram_gb     SMALLINT     NOT NULL CHECK (ram_gb > 0),
  storage_gb INT          NOT NULL CHECK (storage_gb > 0),
  psu_watt   SMALLINT     CHECK (psu_watt > 0)
);

CREATE TABLE windows_licenses (
  product_id       BIGINT PRIMARY KEY REFERENCES products(id) ON DELETE CASCADE,
  edition          windows_edition NOT NULL,
  install_included BOOLEAN NOT NULL DEFAULT TRUE
);

-- Мастер подбора конфигурации (бесшовные диапазоны без "дыр")
CREATE TABLE recommended_builds (
  id         SERIAL PRIMARY KEY,
  purpose    purpose_type  NOT NULL,
  budget_min NUMERIC(10,2) NOT NULL CHECK (budget_min >= 0),
  budget_max NUMERIC(10,2) NOT NULL,
  product_id BIGINT        NOT NULL REFERENCES products(id),
  CHECK (budget_max > budget_min),
  EXCLUDE USING gist (
    purpose WITH =,
    numrange(budget_min, budget_max, '[)') WITH &&
  )
);

-- 3. Сервисный центр и заявки
CREATE TABLE service_types (
  id         SERIAL PRIMARY KEY,
  code       VARCHAR(30)   NOT NULL UNIQUE,
  name       VARCHAR(100)  NOT NULL,
  price_from NUMERIC(10,2) NOT NULL CHECK (price_from >= 0)
);

CREATE TABLE callback_requests (
  id              BIGSERIAL PRIMARY KEY,
  user_id         BIGINT REFERENCES users(id) ON DELETE SET NULL,
  customer_name   VARCHAR(100) NOT NULL,
  customer_phone  VARCHAR(12)  NOT NULL CHECK (customer_phone ~ '^\+7[0-9]{10}$'),
  service_type_id INT REFERENCES service_types(id) ON DELETE SET NULL,
  comment         TEXT CHECK (char_length(comment) <= 1000),
  status          request_status NOT NULL DEFAULT 'new',
  created_at      TIMESTAMPTZ    NOT NULL DEFAULT now()
);
CREATE INDEX idx_callback_status ON callback_requests (status, created_at DESC);

-- 4. Заказы (оплата при получении)
CREATE TABLE orders (
  id             BIGSERIAL PRIMARY KEY,
  user_id        BIGINT REFERENCES users(id) ON DELETE SET NULL,
  customer_name  VARCHAR(100)  NOT NULL,
  customer_phone VARCHAR(12)   NOT NULL CHECK (customer_phone ~ '^\+7[0-9]{10}$'),
  total          NUMERIC(12,2) NOT NULL CHECK (total >= 0),
  status         order_status  NOT NULL DEFAULT 'new',
  created_at     TIMESTAMPTZ   NOT NULL DEFAULT now()
);

CREATE TABLE order_items (
  order_id   BIGINT        NOT NULL REFERENCES orders(id) ON DELETE CASCADE,
  product_id BIGINT        NOT NULL REFERENCES products(id),
  quantity   SMALLINT      NOT NULL CHECK (quantity BETWEEN 1 AND 10),
  unit_price NUMERIC(10,2) NOT NULL CHECK (unit_price >= 0),
  PRIMARY KEY (order_id, product_id)
);

-- Наполнение данными
INSERT INTO roles (code, name) VALUES
  ('customer', 'Покупатель'),
  ('manager',  'Менеджер'),
  ('admin',    'Администратор');

INSERT INTO users (role_id, full_name, email, phone, password_hash) VALUES
  ((SELECT id FROM roles WHERE code = 'admin'),    'Администратор VECTOR', 'admin@vector-pc.ru',   '+79000000001', '$2b$12$examplehashadmin'),
  ((SELECT id FROM roles WHERE code = 'manager'),  'Менеджер Алексей',     'manager@vector-pc.ru', '+79000000002', '$2b$12$examplehashmanager'),
  ((SELECT id FROM roles WHERE code = 'customer'), 'Иван Петров',          'ivan@example.ru',      '+79001234567', '$2b$12$examplehashuser');

INSERT INTO categories (slug, name, sort_order) VALUES
  ('pc',      'Компьютеры', 1),
  ('windows', 'Windows',    2),
  ('gear',    'Аксессуары', 3);

INSERT INTO service_types (code, name, price_from) VALUES
  ('diagnostics', 'Диагностика',           0),
  ('repair',      'Ремонт комплектующих',  1500),
  ('upgrade',     'Апгрейд ПК',            2000),
  ('maintenance', 'Чистка и термопаста',   2490);

INSERT INTO products (category_id, sku, name, tag, description, price) VALUES
  ((SELECT id FROM categories WHERE slug = 'pc'),      'PC-WORK-01',  'VECTOR / OFFICE', 'ДЛЯ РАБОТЫ',  'Core i3-12100 · Встроенная графика · 16 ГБ', 49900),
  ((SELECT id FROM categories WHERE slug = 'pc'),      'PC-GAME-01',  'VECTOR / MINI',   'КОМПАКТНЫЙ',  'Ryzen 5 5600 · RTX 4060 · 16 ГБ',            89900),
  ((SELECT id FROM categories WHERE slug = 'pc'),      'PC-GAME-02',  'VECTOR / 01',     'ХИТ ПРОДАЖ',  'Ryzen 5 7500F · RTX 4060 · 32 ГБ',          119900),
  ((SELECT id FROM categories WHERE slug = 'pc'),      'PC-MIX-01',   'VECTOR / 02',     '4K READY',    'Ryzen 7 7700 · RTX 4070 SUPER · 32 ГБ',     189900),
  ((SELECT id FROM categories WHERE slug = 'windows'), 'WIN-HOME',    'Windows 11 Home', 'HOME',        'Лицензия · установка и настройка',           12990),
  ((SELECT id FROM categories WHERE slug = 'windows'), 'WIN-PRO',     'Windows 11 Pro',  'PRO',         'Лицензия · для работы и игр',                18990),
  ((SELECT id FROM categories WHERE slug = 'gear'),    'GEAR-HS-01',  'KRAKEN PRO',      'ГАРНИТУРА',   'Игровая гарнитура · 7.1 · USB-C',            12990),
  ((SELECT id FROM categories WHERE slug = 'gear'),    'GEAR-KB-01',  'AERO 75',         'КЛАВИАТУРА',  'Механическая клавиатура · hot-swap',         10990),
  ((SELECT id FROM categories WHERE slug = 'gear'),    'GEAR-MS-01',  'PULSE X',         'МЫШЬ',        'Беспроводная мышь · 26 000 DPI',              7490);

INSERT INTO pc_specs (product_id, purpose, cpu, gpu, ram_gb, storage_gb, psu_watt) VALUES
  ((SELECT id FROM products WHERE sku = 'PC-WORK-01'), 'work',  'Core i3-12100', 'Intel UHD 730',   16,  512, 450),
  ((SELECT id FROM products WHERE sku = 'PC-GAME-01'), 'game',  'Ryzen 5 5600',  'RTX 4060',        16, 1000, 550),
  ((SELECT id FROM products WHERE sku = 'PC-GAME-02'), 'game',  'Ryzen 5 7500F', 'RTX 4060',        32, 1000, 600),
  ((SELECT id FROM products WHERE sku = 'PC-MIX-01'),  'mixed', 'Ryzen 7 7700',  'RTX 4070 SUPER',  32, 2000, 750);

INSERT INTO windows_licenses (product_id, edition, install_included) VALUES
  ((SELECT id FROM products WHERE sku = 'WIN-HOME'), 'Home', TRUE),
  ((SELECT id FROM products WHERE sku = 'WIN-PRO'),  'Pro',  TRUE);

INSERT INTO recommended_builds (purpose, budget_min, budget_max, product_id) VALUES
  ('work',  0,      100000,  (SELECT id FROM products WHERE sku = 'PC-WORK-01')),
  ('work',  100000, 1000000, (SELECT id FROM products WHERE sku = 'PC-MIX-01')),
  ('game',  0,      105000,  (SELECT id FROM products WHERE sku = 'PC-GAME-01')),
  ('game',  105000, 160000,  (SELECT id FROM products WHERE sku = 'PC-GAME-02')),
  ('game',  160000, 1000000, (SELECT id FROM products WHERE sku = 'PC-MIX-01')),
  ('mixed', 0,      105000,  (SELECT id FROM products WHERE sku = 'PC-GAME-01')),
  ('mixed', 105000, 160000,  (SELECT id FROM products WHERE sku = 'PC-GAME-02')),
  ('mixed', 160000, 1000000, (SELECT id FROM products WHERE sku = 'PC-MIX-01'));

COMMIT;
