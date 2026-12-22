-- Tables for the Olist data. Types are strict on purpose so a bad file fails
-- at load time and not halfway through the analysis.

DROP SCHEMA IF EXISTS raw, staging, marts, tests CASCADE;
CREATE SCHEMA raw;
SET search_path = raw;

CREATE TABLE customers (
    customer_id         text PRIMARY KEY,   -- new value for every order
    customer_unique_id  text NOT NULL,      -- the actual person
    zip_prefix          text,
    city                text,
    state               char(2) NOT NULL
);

CREATE TABLE sellers (
    seller_id   text PRIMARY KEY,
    zip_prefix  text,
    city        text,
    state       char(2) NOT NULL
);

CREATE TABLE orders (
    order_id       text PRIMARY KEY,
    customer_id    text NOT NULL REFERENCES customers,
    status         text NOT NULL,
    purchased_at   timestamp NOT NULL,
    approved_at    timestamp,
    shipped_at     timestamp,               -- handed to the carrier
    delivered_at   timestamp,
    promised_date  timestamp NOT NULL       -- date shown to the customer
);

CREATE TABLE order_items (
    order_id     text NOT NULL REFERENCES orders,
    item_no      int  NOT NULL,
    product_id   text NOT NULL,
    seller_id    text NOT NULL REFERENCES sellers,
    ship_by      timestamp NOT NULL,        -- seller's deadline to hand over
    price        numeric(10,2) NOT NULL,
    freight      numeric(10,2) NOT NULL,
    PRIMARY KEY (order_id, item_no)
);

-- One review can cover several orders, and one order can have several reviews,
-- so the key needs both columns.
CREATE TABLE order_reviews (
    review_id    text NOT NULL,
    order_id     text NOT NULL REFERENCES orders,
    score        int  NOT NULL CHECK (score BETWEEN 1 AND 5),
    created_at   timestamp NOT NULL,
    answered_at  timestamp NOT NULL,
    PRIMARY KEY (review_id, order_id)
);
