-- Grain: one row per order.
-- Items are rolled up before any join, so an order with three items is still
-- one order further down the line.
CREATE SCHEMA IF NOT EXISTS staging;

CREATE VIEW staging.order_items_rollup AS
SELECT order_id,
       count(*)                   AS items,
       count(DISTINCT seller_id)  AS sellers,
       min(seller_id)             AS first_seller_id,  -- the only one when sellers = 1
       sum(price)                 AS item_value,
       sum(freight)               AS freight,
       max(ship_by)               AS ship_by
FROM raw.order_items
GROUP BY order_id;
