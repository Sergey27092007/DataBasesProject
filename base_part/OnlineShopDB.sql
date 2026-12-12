DROP SCHEMA IF EXISTS shop CASCADE;
CREATE SCHEMA shop;

CREATE TABLE shop.users (
    user_id     BIGSERIAL     NOT NULL,
    email       VARCHAR(255)  NOT NULL,
    full_name   VARCHAR(200)  NOT NULL,
    phone       VARCHAR(20),
    created_at  TIMESTAMP     NOT NULL DEFAULT now(),

    CONSTRAINT pk_users          PRIMARY KEY (user_id),
    CONSTRAINT uq_users_email    UNIQUE (email),
    CONSTRAINT ck_users_email    CHECK (email LIKE '%@%.%')
);

CREATE TABLE shop.addresses (
    address_id   BIGSERIAL     NOT NULL,
    user_id      BIGINT        NOT NULL,
    city         VARCHAR(100)  NOT NULL,
    street       VARCHAR(200)  NOT NULL,
    building     VARCHAR(20)   NOT NULL,
    apartment    VARCHAR(20),
    postal_code  VARCHAR(10)   NOT NULL,
    is_default   BOOLEAN       NOT NULL DEFAULT FALSE,
    created_at   TIMESTAMP     NOT NULL DEFAULT now(),

    CONSTRAINT pk_addresses     PRIMARY KEY (address_id),
    CONSTRAINT fk_addresses_user
        FOREIGN KEY (user_id) REFERENCES shop.users(user_id)
        ON DELETE CASCADE ON UPDATE CASCADE
);

CREATE TABLE shop.categories (
    category_id BIGSERIAL    NOT NULL,
    name        VARCHAR(100) NOT NULL,
    parent_id   BIGINT,

    CONSTRAINT pk_categories   PRIMARY KEY (category_id),
    CONSTRAINT fk_categories_parent
        FOREIGN KEY (parent_id) REFERENCES shop.categories(category_id)
        ON DELETE SET NULL ON UPDATE CASCADE,
    CONSTRAINT ck_categories_not_self
        CHECK (parent_id IS NULL OR parent_id <> category_id)
);

CREATE TABLE shop.products (
    product_id  BIGSERIAL      NOT NULL,
    category_id BIGINT         NOT NULL,
    name        VARCHAR(200)   NOT NULL,
    description TEXT,
    price       NUMERIC(12,2)  NOT NULL,
    created_at  TIMESTAMP      NOT NULL DEFAULT now(),

    CONSTRAINT pk_products          PRIMARY KEY (product_id),
    CONSTRAINT fk_products_category
        FOREIGN KEY (category_id) REFERENCES shop.categories(category_id)
        ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT ck_products_price    CHECK (price >= 0)
);

CREATE TABLE shop.orders (
    order_id     BIGSERIAL     NOT NULL,
    user_id      BIGINT        NOT NULL,
    created_at   TIMESTAMP     NOT NULL DEFAULT now(),
    status       VARCHAR(20)   NOT NULL DEFAULT 'Новый',
    total_amount NUMERIC(14,2) NOT NULL DEFAULT 0,

    CONSTRAINT pk_orders            PRIMARY KEY (order_id),
    CONSTRAINT fk_orders_user
        FOREIGN KEY (user_id) REFERENCES shop.users(user_id)
        ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT ck_orders_status
        CHECK (status IN ('Новый','Оплачен','Отгружен','Доставлен','Отменён')),
    CONSTRAINT ck_orders_total      CHECK (total_amount >= 0)
);

CREATE TABLE shop.order_items (
    order_item_id BIGSERIAL     NOT NULL,
    order_id      BIGINT        NOT NULL,
    product_id    BIGINT        NOT NULL,
    quantity      INT           NOT NULL,
    unit_price    NUMERIC(12,2) NOT NULL,

    CONSTRAINT pk_order_items          PRIMARY KEY (order_item_id),
    CONSTRAINT uq_order_items          UNIQUE (order_id, product_id),
    CONSTRAINT fk_order_items_order
        FOREIGN KEY (order_id) REFERENCES shop.orders(order_id)
        ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT fk_order_items_product
        FOREIGN KEY (product_id) REFERENCES shop.products(product_id)
        ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT ck_order_items_qty      CHECK (quantity > 0),
    CONSTRAINT ck_order_items_price    CHECK (unit_price >= 0)
);

CREATE TABLE shop.payments (
    payment_id BIGSERIAL     NOT NULL,
    order_id   BIGINT        NOT NULL,
    paid_at    TIMESTAMP     NOT NULL DEFAULT now(),
    amount     NUMERIC(14,2) NOT NULL,
    method     VARCHAR(20)   NOT NULL,
    status     VARCHAR(20)   NOT NULL DEFAULT 'Ожидание',

    CONSTRAINT pk_payments          PRIMARY KEY (payment_id),
    CONSTRAINT fk_payments_order
        FOREIGN KEY (order_id) REFERENCES shop.orders(order_id)
        ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT ck_payments_amount   CHECK (amount > 0),
    CONSTRAINT ck_payments_method
        CHECK (method IN ('Карта','Наличные','Перевод')),
    CONSTRAINT ck_payments_status
        CHECK (status IN ('Ожидание','Выполнен','Ошибка','Возврат'))
);

CREATE TABLE shop.shipments (
    shipment_id  BIGSERIAL   NOT NULL,
    order_id     BIGINT      NOT NULL,
    address_id   BIGINT      NOT NULL,
    shipped_at   TIMESTAMP,
    delivered_at TIMESTAMP,
    status       VARCHAR(20) NOT NULL DEFAULT 'Ожидание',

    CONSTRAINT pk_shipments         PRIMARY KEY (shipment_id),
    CONSTRAINT fk_shipments_order
        FOREIGN KEY (order_id) REFERENCES shop.orders(order_id)
        ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT fk_shipments_address
        FOREIGN KEY (address_id) REFERENCES shop.addresses(address_id)
        ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT ck_shipments_status
        CHECK (status IN ('Ожидание','В пути','Доставлено','Возврат')),
    CONSTRAINT ck_shipments_dates
        CHECK (delivered_at IS NULL OR shipped_at IS NULL
               OR delivered_at >= shipped_at)
);

CREATE TABLE shop.suppliers (
    supplier_id    BIGSERIAL    NOT NULL,
    name           VARCHAR(200) NOT NULL,
    contact_person VARCHAR(200),
    phone          VARCHAR(20),
    email          VARCHAR(255),

    CONSTRAINT pk_suppliers       PRIMARY KEY (supplier_id),
    CONSTRAINT ck_suppliers_email CHECK (email IS NULL OR email LIKE '%@%.%')
);

CREATE TABLE shop.supplies (
    supply_id      BIGSERIAL     NOT NULL,
    supplier_id    BIGINT        NOT NULL,
    product_id     BIGINT        NOT NULL,
    supplied_at    DATE          NOT NULL,
    quantity       INT           NOT NULL,
    purchase_price NUMERIC(12,2) NOT NULL,

    CONSTRAINT pk_supplies           PRIMARY KEY (supply_id),
    CONSTRAINT fk_supplies_supplier
        FOREIGN KEY (supplier_id) REFERENCES shop.suppliers(supplier_id)
        ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT fk_supplies_product
        FOREIGN KEY (product_id) REFERENCES shop.products(product_id)
        ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT ck_supplies_qty       CHECK (quantity > 0),
    CONSTRAINT ck_supplies_price     CHECK (purchase_price >= 0)
);

CREATE TABLE shop.reviews (
    review_id  BIGSERIAL   NOT NULL,
    user_id    BIGINT      NOT NULL,
    product_id BIGINT      NOT NULL,
    rating     SMALLINT    NOT NULL,
    comment    TEXT,
    created_at TIMESTAMP   NOT NULL DEFAULT now(),

    CONSTRAINT pk_reviews          PRIMARY KEY (review_id),
    CONSTRAINT uq_reviews          UNIQUE (user_id, product_id),
    CONSTRAINT fk_reviews_user
        FOREIGN KEY (user_id) REFERENCES shop.users(user_id)
        ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT fk_reviews_product
        FOREIGN KEY (product_id) REFERENCES shop.products(product_id)
        ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT ck_reviews_rating   CHECK (rating BETWEEN 1 AND 5)
);

CREATE TABLE shop.warehouses (
    warehouse_id BIGSERIAL    NOT NULL,
    name         VARCHAR(100) NOT NULL,
    address      VARCHAR(300) NOT NULL,

    CONSTRAINT pk_warehouses PRIMARY KEY (warehouse_id)
);
