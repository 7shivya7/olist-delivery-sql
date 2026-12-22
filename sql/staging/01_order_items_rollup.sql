-- Grain: one row per order.
-- Items are rolled up before any join, so an order with three items is still
-- one order further down the line.
CREATE SCHEMA staging;

CREATE VIEW staging.order_items_rollup AS
SELECT order_id,
       count(DISTINCT seller_id)  AS sellers,
       min(seller_id)             AS first_seller_id,  -- the only one when sellers = 1
       sum(price)                 AS item_value,
       max(ship_by)               AS ship_by
FROM raw.order_items
GROUP BY order_id;
