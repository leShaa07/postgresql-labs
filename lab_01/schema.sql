DROP SCHEMA IF EXISTS marketplace CASCADE;
CREATE SCHEMA marketplace;
SET search_path TO marketplace;



CREATE TABLE users (
    user_id      BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    email        VARCHAR(255) NOT NULL,
    phone        VARCHAR(20),
    full_name    VARCHAR(200) NOT NULL,
    role         VARCHAR(20)  NOT NULL DEFAULT 'customer',
    is_active    BOOLEAN      NOT NULL DEFAULT TRUE,
    created_at   TIMESTAMPTZ  NOT NULL DEFAULT now(),

    CONSTRAINT uq_users_email UNIQUE (email),
    CONSTRAINT uq_users_phone UNIQUE (phone),
    CONSTRAINT ck_users_role  CHECK (role IN ('customer', 'seller', 'admin')),
    CONSTRAINT ck_users_email CHECK (email ~* '^[^@\s]+@[^@\s]+\.[^@\s]+$')
);



CREATE TABLE addresses (
    address_id   BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    user_id      BIGINT       NOT NULL,
    country      VARCHAR(100) NOT NULL,
    city         VARCHAR(100) NOT NULL,
    street       VARCHAR(200) NOT NULL,
    building     VARCHAR(20)  NOT NULL,
    apartment    VARCHAR(20),
    postal_code  VARCHAR(20),
    is_default   BOOLEAN      NOT NULL DEFAULT FALSE,
    created_at   TIMESTAMPTZ  NOT NULL DEFAULT now(),

    CONSTRAINT fk_addresses_user
        FOREIGN KEY (user_id) REFERENCES users(user_id)
        ON DELETE CASCADE ON UPDATE CASCADE
);

CREATE INDEX ix_addresses_user ON addresses(user_id);



CREATE TABLE sellers (
    seller_id     BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    user_id       BIGINT       NOT NULL,
    display_name  VARCHAR(200) NOT NULL,
    inn           VARCHAR(12),
    status        VARCHAR(20)  NOT NULL DEFAULT 'active',
    created_at    TIMESTAMPTZ  NOT NULL DEFAULT now(),

    CONSTRAINT uq_sellers_user UNIQUE (user_id),
    CONSTRAINT uq_sellers_inn  UNIQUE (inn),
    CONSTRAINT ck_sellers_status CHECK (status IN ('active', 'suspended', 'closed')),
    CONSTRAINT ck_sellers_inn    CHECK (inn IS NULL OR inn ~ '^[0-9]{10,12}$'),

    CONSTRAINT fk_sellers_user
        FOREIGN KEY (user_id) REFERENCES users(user_id)
        ON DELETE RESTRICT ON UPDATE CASCADE
);



CREATE TABLE categories (
    category_id  BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    parent_id    BIGINT,
    name         VARCHAR(150) NOT NULL,
    slug         VARCHAR(150) NOT NULL,
    created_at   TIMESTAMPTZ  NOT NULL DEFAULT now(),

    CONSTRAINT uq_categories_parent_slug UNIQUE (parent_id, slug),
    CONSTRAINT ck_categories_no_self     CHECK (parent_id IS NULL OR parent_id <> category_id),

    CONSTRAINT fk_categories_parent
        FOREIGN KEY (parent_id) REFERENCES categories(category_id)
        ON DELETE SET NULL ON UPDATE CASCADE
);

CREATE INDEX ix_categories_parent ON categories(parent_id);



CREATE TABLE products (
    product_id   BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    seller_id    BIGINT       NOT NULL,
    sku          VARCHAR(64)  NOT NULL,
    name         VARCHAR(300) NOT NULL,
    description  TEXT,
    price        NUMERIC(12,2) NOT NULL,
    stock        INTEGER      NOT NULL DEFAULT 0,
    status       VARCHAR(20)  NOT NULL DEFAULT 'draft',
    created_at   TIMESTAMPTZ  NOT NULL DEFAULT now(),
    updated_at   TIMESTAMPTZ  NOT NULL DEFAULT now(),

    CONSTRAINT uq_products_seller_sku UNIQUE (seller_id, sku),
    CONSTRAINT ck_products_price      CHECK (price >= 0),
    CONSTRAINT ck_products_stock      CHECK (stock >= 0),
    CONSTRAINT ck_products_status     CHECK (status IN ('draft', 'active', 'archived')),

    CONSTRAINT fk_products_seller
        FOREIGN KEY (seller_id) REFERENCES sellers(seller_id)
        ON DELETE RESTRICT ON UPDATE CASCADE
);

CREATE INDEX ix_products_seller ON products(seller_id);
CREATE INDEX ix_products_status ON products(status);




CREATE TABLE product_category (
    product_id   BIGINT NOT NULL,
    category_id  BIGINT NOT NULL,

    CONSTRAINT pk_product_category PRIMARY KEY (product_id, category_id),

    CONSTRAINT fk_pc_product
        FOREIGN KEY (product_id) REFERENCES products(product_id)
        ON DELETE CASCADE ON UPDATE CASCADE,

    CONSTRAINT fk_pc_category
        FOREIGN KEY (category_id) REFERENCES categories(category_id)
        ON DELETE CASCADE ON UPDATE CASCADE
);

CREATE INDEX ix_pc_category ON product_category(category_id);




CREATE TABLE orders (
    order_id             BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    order_number         VARCHAR(32)  NOT NULL,
    user_id              BIGINT       NOT NULL,
    delivery_address_id  BIGINT       NOT NULL,
    status               VARCHAR(20)  NOT NULL DEFAULT 'created',
    total_amount         NUMERIC(14,2) NOT NULL DEFAULT 0,
    created_at           TIMESTAMPTZ  NOT NULL DEFAULT now(),
    updated_at           TIMESTAMPTZ  NOT NULL DEFAULT now(),

    CONSTRAINT uq_orders_number UNIQUE (order_number),
    CONSTRAINT ck_orders_status CHECK (status IN ('created', 'paid', 'shipped', 'delivered', 'cancelled')),
    CONSTRAINT ck_orders_total  CHECK (total_amount >= 0),

    CONSTRAINT fk_orders_user
        FOREIGN KEY (user_id) REFERENCES users(user_id)
        ON DELETE RESTRICT ON UPDATE CASCADE,

    CONSTRAINT fk_orders_address
        FOREIGN KEY (delivery_address_id) REFERENCES addresses(address_id)
        ON DELETE RESTRICT ON UPDATE CASCADE
);

CREATE INDEX ix_orders_user    ON orders(user_id);
CREATE INDEX ix_orders_status  ON orders(status);
CREATE INDEX ix_orders_created ON orders(created_at);




CREATE TABLE order_item (
    order_item_id  BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    order_id       BIGINT       NOT NULL,
    line_no        INTEGER      NOT NULL,
    product_id     BIGINT       NOT NULL,
    quantity       INTEGER      NOT NULL,
    unit_price     NUMERIC(12,2) NOT NULL,

    CONSTRAINT uq_order_item_order_line UNIQUE (order_id, line_no),
    CONSTRAINT ck_order_item_qty   CHECK (quantity > 0),
    CONSTRAINT ck_order_item_price CHECK (unit_price >= 0),
    CONSTRAINT ck_order_item_line  CHECK (line_no > 0),

    CONSTRAINT fk_order_item_order
        FOREIGN KEY (order_id) REFERENCES orders(order_id)
        ON DELETE CASCADE ON UPDATE CASCADE,

    CONSTRAINT fk_order_item_product
        FOREIGN KEY (product_id) REFERENCES products(product_id)
        ON DELETE RESTRICT ON UPDATE CASCADE
);

CREATE INDEX ix_order_item_order   ON order_item(order_id);
CREATE INDEX ix_order_item_product ON order_item(product_id);




CREATE TABLE payments (
    payment_id      BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    order_id        BIGINT       NOT NULL,
    provider        VARCHAR(50)  NOT NULL,
    transaction_id  VARCHAR(100),
    amount          NUMERIC(14,2) NOT NULL,
    status          VARCHAR(20)  NOT NULL DEFAULT 'pending',
    paid_at         TIMESTAMPTZ,
    created_at      TIMESTAMPTZ  NOT NULL DEFAULT now(),

    CONSTRAINT uq_payments_tx UNIQUE (provider, transaction_id),
    CONSTRAINT ck_payments_amount CHECK (amount > 0),
    CONSTRAINT ck_payments_status CHECK (status IN ('pending', 'succeeded', 'failed', 'refunded')),

    CONSTRAINT fk_payments_order
        FOREIGN KEY (order_id) REFERENCES orders(order_id)
        ON DELETE CASCADE ON UPDATE CASCADE
);

CREATE INDEX ix_payments_order ON payments(order_id);




CREATE TABLE deliveries (
    delivery_id      BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    order_id         BIGINT       NOT NULL,
    address_id       BIGINT       NOT NULL,
    tracking_number  VARCHAR(100),
    status           VARCHAR(20)  NOT NULL DEFAULT 'pending',
    shipped_at       TIMESTAMPTZ,
    delivered_at     TIMESTAMPTZ,
    created_at       TIMESTAMPTZ  NOT NULL DEFAULT now(),

    CONSTRAINT uq_deliveries_tracking UNIQUE (tracking_number),
    CONSTRAINT ck_deliveries_status CHECK (status IN ('pending', 'shipped', 'in_transit', 'delivered', 'returned')),

    CONSTRAINT fk_deliveries_order
        FOREIGN KEY (order_id) REFERENCES orders(order_id)
        ON DELETE CASCADE ON UPDATE CASCADE,

    CONSTRAINT fk_deliveries_address
        FOREIGN KEY (address_id) REFERENCES addresses(address_id)
        ON DELETE RESTRICT ON UPDATE CASCADE
);

CREATE INDEX ix_deliveries_order ON deliveries(order_id);




CREATE TABLE reviews (
    review_id    BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    user_id      BIGINT       NOT NULL,
    product_id   BIGINT       NOT NULL,
    rating       SMALLINT     NOT NULL,
    comment      TEXT,
    created_at   TIMESTAMPTZ  NOT NULL DEFAULT now(),
    updated_at   TIMESTAMPTZ  NOT NULL DEFAULT now(),

    CONSTRAINT uq_reviews_user_product UNIQUE (user_id, product_id),
    CONSTRAINT ck_reviews_rating CHECK (rating BETWEEN 1 AND 5),

    CONSTRAINT fk_reviews_user
        FOREIGN KEY (user_id) REFERENCES users(user_id)
        ON DELETE CASCADE ON UPDATE CASCADE,

    CONSTRAINT fk_reviews_product
        FOREIGN KEY (product_id) REFERENCES products(product_id)
        ON DELETE CASCADE ON UPDATE CASCADE
);

CREATE INDEX ix_reviews_product ON reviews(product_id);




CREATE OR REPLACE FUNCTION trg_set_updated_at()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at := now();
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_products_updated
    BEFORE UPDATE ON products
    FOR EACH ROW EXECUTE FUNCTION trg_set_updated_at();

CREATE TRIGGER trg_orders_updated
    BEFORE UPDATE ON orders
    FOR EACH ROW EXECUTE FUNCTION trg_set_updated_at();

CREATE TRIGGER trg_reviews_updated
    BEFORE UPDATE ON reviews
    FOR EACH ROW EXECUTE FUNCTION trg_set_updated_at();