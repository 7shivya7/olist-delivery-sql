-- Grain: one row per seller, counting only orders with a single seller so that
-- a late order has one clear owner.
--
-- expected_late is the number of late orders a seller would have if each order
-- were late as often as orders to that state usually are. Without it, sellers
-- who ship to far-away states look bad for something they don't control.
CREATE TABLE marts.seller_scorecard AS
WITH state_rate AS (
    SELECT customer_state, avg(is_late::int) AS late_rate
    FROM marts.fct_delivered_orders
    GROUP BY customer_state
)
SELECT f.seller_id,
       s.state                                              AS seller_state,
       count(*)                                             AS orders,
       count(*) FILTER (WHERE f.is_late)                    AS late_orders,
       sum(r.late_rate)                                     AS expected_late,
       count(*) FILTER (WHERE f.is_late) - sum(r.late_rate) AS extra_late,
       count(*) FILTER (WHERE f.seller_missed_deadline)     AS missed_deadlines,
       sum(f.item_value)                                    AS revenue,
       avg(f.score)                                         AS avg_score
FROM marts.fct_delivered_orders f
JOIN state_rate r  USING (customer_state)
JOIN raw.sellers s USING (seller_id)
GROUP BY f.seller_id, s.state;

ALTER TABLE marts.seller_scorecard ADD PRIMARY KEY (seller_id);
