-- Grain: one row per delivered order.
-- Every analysis file reads from here, so "late" is defined once.
CREATE SCHEMA marts;

CREATE TABLE marts.fct_delivered_orders AS
SELECT o.order_id,
       c.state                                       AS customer_state,
       CASE WHEN i.sellers = 1 THEN i.first_seller_id END AS seller_id,
       o.purchased_at,
       date_trunc('month', o.purchased_at)::date     AS purchase_month,
       o.shipped_at,
       o.delivered_at,
       i.sellers,
       i.item_value,
       r.score,
       r.answered_at < o.delivered_at                AS reviewed_before_arrival,

       -- whole calendar days, because the customer is promised a day
       o.shipped_at::date    - o.purchased_at::date  AS days_to_ship,
       o.delivered_at::date  - o.shipped_at::date    AS days_in_transit,
       o.delivered_at::date  - o.purchased_at::date  AS days_to_deliver,
       o.promised_date::date - o.purchased_at::date  AS days_promised,
       o.delivered_at::date  - o.promised_date::date AS days_late,       -- negative is early

       -- 0: 8+ days early, 1: 1-7 early, 2: on the day, 3: 1-3 late, 4: 4-7 late, 5: 8+ late
       width_bucket(o.delivered_at::date - o.promised_date::date,
                    ARRAY[-7, 0, 1, 4, 8])           AS lateness_band,

       o.delivered_at::date  > o.promised_date::date AS is_late,
       o.shipped_at > i.ship_by                      AS seller_missed_deadline
FROM raw.orders o
JOIN raw.customers c              USING (customer_id)
JOIN staging.order_items_rollup i USING (order_id)
LEFT JOIN staging.latest_review r USING (order_id)
WHERE o.status = 'delivered'
  AND o.delivered_at IS NOT NULL;

ALTER TABLE marts.fct_delivered_orders ADD PRIMARY KEY (order_id);
ANALYZE marts.fct_delivered_orders;
