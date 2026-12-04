BEGIN;

CREATE EXTENSION IF NOT EXISTS btree_gist;

CREATE TYPE purpose_type AS ENUM ('game', 'work', 'mixed');
CREATE TYPE windows_edition AS ENUM ('Home', 'Pro');
CREATE TYPE request_status AS ENUM ('new', 'in_progress', 'done', 'cancelled');
CREATE TYPE order_status AS ENUM ('new', 'paid', 'shipped', 'cancelled');

CREATE TABLE categories (
  id SERIAL PRIMARY KEY,
  slug VARCHAR(50)  NOT NULL UNIQUE,
  name VARCHAR(100) NOT NULL,
  sort_order SMALLINT NOT NULL DEFAULT 0
);

CREATE TABLE products (
  id          BIGSERIAL PRIMARY KEY,
  category_id INT           NOT NULL REFERENCES categories(id),
  sku         VARCHAR(30)   NOT NULL UNIQUE,
  name        VARCHAR(150)  NOT NULL,
  description TEXT,
  price       NUMERIC(10,2) NOT NULL CHECK (price >= 0),
  image_path  VARCHAR(255),
  is_active   BOOLEAN       NOT NULL DEFAULT TRUE,
  created_at  TIMESTAMPTZ   NOT NULL DEFAULT now()
);
CREATE INDEX idx_products_category ON products (category_id) WHERE is_active;

CREATE TABLE pc_specs (
  product_id  BIGINT PRIMARY KEY REFERENCES products(id) ON DELETE CASCADE,
  purpose     purpose_type NOT NULL,
  cpu         VARCHAR(100) NOT NULL,
  gpu         VARCHAR(100),
  ram_gb      SMALLINT     NOT NULL CHECK (ram_gb > 0),
  storage_gb  INT          NOT NULL CHECK (storage_gb > 0),
  psu_watt    SMALLINT     CHECK (psu_watt > 0)
);

CREATE TABLE windows_licenses (
  product_id       BIGINT PRIMARY KEY REFERENCES products(id) ON DELETE CASCADE,
  edition          windows_edition NOT NULL,
  install_included BOOLEAN NOT NULL DEFAULT FALSE
);

CREATE TABLE recommended_builds (
  id          SERIAL PRIMARY KEY,
  purpose     purpose_type  NOT NULL,
  budget_min  NUMERIC(10,2) NOT NULL CHECK (budget_min >= 0),
  budget_max  NUMERIC(10,2) NOT NULL,
  product_id  BIGINT        NOT NULL REFERENCES products(id),
  CHECK (budget_max >= budget_min),
  EXCLUDE USING gist (
    purpose WITH =,
    numrange(budget_min, budget_max, '[]') WITH &&
  )
);

CREATE TABLE service_types (
  id          SERIAL PRIMARY KEY,
  code        VARCHAR(30)   NOT NULL UNIQUE,
  name        VARCHAR(100)  NOT NULL,
  price_from  NUMERIC(10,2) CHECK (price_from >= 0)
);

CREATE TABLE callback_requests (
  id              BIGSERIAL PRIMARY KEY,
  name            VARCHAR(100) NOT NULL,
  phone           VARCHAR(12)  NOT NULL CHECK (phone ~ '^\+7[0-9]{10}$'),
  service_type_id INT REFERENCES service_types(id) ON DELETE SET NULL,
  comment         TEXT CHECK (char_length(comment) <= 1000),
  status          request_status NOT NULL DEFAULT 'new',
  created_at      TIMESTAMPTZ    NOT NULL DEFAULT now()
);
CREATE INDEX idx_callback_status ON callback_requests (status, created_at DESC);

CREATE TABLE orders (
  id              BIGSERIAL PRIMARY KEY,
  customer_name   VARCHAR(100) NOT NULL,
  customer_phone  VARCHAR(12)  NOT NULL CHECK (customer_phone ~ '^\+7[0-9]{10}$'),
  total           NUMERIC(12,2) NOT NULL CHECK (total >= 0),
  status          order_status NOT NULL DEFAULT 'new',
  created_at      TIMESTAMPTZ  NOT NULL DEFAULT now()
);

CREATE TABLE order_items (
  order_id    BIGINT        NOT NULL REFERENCES orders(id) ON DELETE CASCADE,
  product_id  BIGINT        NOT NULL REFERENCES products(id),
  quantity    SMALLINT      NOT NULL CHECK (quantity BETWEEN 1 AND 10),
  unit_price  NUMERIC(10,2) NOT NULL CHECK (unit_price >= 0),  -- цена на момент покупки
  PRIMARY KEY (order_id, product_id)
);

INSERT INTO categories (slug, name, sort_order) VALUES
  ('pc',          'Готовые ПК',         1),
  ('windows',     'Windows',            2),
  ('accessories', 'Аксессуары',         3),
  ('peripherals', 'Игровая периферия',  4);

INSERT INTO service_types (code, name, price_from) VALUES
  ('diagnostics', 'Диагностика',  0),
  ('repair',      'Ремонт',       1500),
  ('upgrade',     'Апгрейд',      2000),
  ('maintenance', 'Обслуживание', 1000);

INSERT INTO products (category_id, sku, name, description, price) VALUES
  ((SELECT id FROM categories WHERE slug = 'pc'),          'PC-GAME-01', 'VECTOR Game Start',  'Готовая сборка для игр в Full HD', 85000),
  ((SELECT id FROM categories WHERE slug = 'pc'),          'PC-WORK-01', 'VECTOR Office',      'Сборка для работы и учебы',        45000),
  ((SELECT id FROM categories WHERE slug = 'pc'),          'PC-MIX-01',  'VECTOR Universal',   'Игры и работа в одном системном блоке', 120000),
  ((SELECT id FROM categories WHERE slug = 'windows'),     'WIN-HOME',   'Windows 11 Home',    'Лицензия для домашнего использования', 8500),
  ((SELECT id FROM categories WHERE slug = 'windows'),     'WIN-PRO',    'Windows 11 Pro',     'Расширенные функции для работы',       12500),
  ((SELECT id FROM categories WHERE slug = 'peripherals'), 'PER-KB-01',  'Игровая клавиатура', 'Механическая, подсветка',              6500),
  ((SELECT id FROM categories WHERE slug = 'accessories'), 'ACC-MS-01',  'Игровая мышь',       'Оптический сенсор, 8 кнопок',          3200);

INSERT INTO pc_specs (product_id, purpose, cpu, gpu, ram_gb, storage_gb, psu_watt) VALUES
  ((SELECT id FROM products WHERE sku = 'PC-GAME-01'), 'game',  'Ryzen 5 7600',  'RTX 4060',    16, 1000, 550),
  ((SELECT id FROM products WHERE sku = 'PC-WORK-01'), 'work',  'Core i3-12100', 'Встроенная',   16,  512, 450),
  ((SELECT id FROM products WHERE sku = 'PC-MIX-01'),  'mixed', 'Ryzen 7 7700',  'RTX 4070',    32, 2000, 650);

INSERT INTO windows_licenses (product_id, edition, install_included) VALUES
  ((SELECT id FROM products WHERE sku = 'WIN-HOME'), 'Home', FALSE),
  ((SELECT id FROM products WHERE sku = 'WIN-PRO'),  'Pro',  TRUE);

INSERT INTO recommended_builds (purpose, budget_min, budget_max, product_id) VALUES
  ('game',  0,      90000,  (SELECT id FROM products WHERE sku = 'PC-GAME-01')),
  ('work',  0,      50000,  (SELECT id FROM products WHERE sku = 'PC-WORK-01')),
  ('mixed', 90000,  200000, (SELECT id FROM products WHERE sku = 'PC-MIX-01'));

INSERT INTO callback_requests (name, phone, service_type_id, comment, status, created_at)
SELECT
  'Клиент ' || g,
  '+79' || lpad((floor(random() * 300))::bigint::text, 9, '0'),
  (g % 4) + 1,
  CASE WHEN g % 5 = 0 THEN 'Нужна консультация по апгрейду' END,
  (ARRAY['new', 'in_progress', 'done']::request_status[])[(g % 3) + 1],
  now() - (g || ' hours')::interval
FROM generate_series(1, 100) AS g;

COMMIT;
