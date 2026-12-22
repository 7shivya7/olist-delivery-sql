-- Q6. What do late orders cost the business?

-- Late orders are a small share of orders and a large share of bad reviews.
-- "avoidable" is how many fewer bad reviews there would be if late orders were
-- rated like on-time ones. It assumes lateness is the only difference.
\o results/10_bad_reviews_from_late_orders.csv
WITH totals AS (
    SELECT count(*)                                             AS orders,
           count(*) FILTER (WHERE is_late)                      AS late_orders,
           count(*) FILTER (WHERE score = 1)                    AS one_star,
           count(*) FILTER (WHERE score = 1 AND is_late)        AS one_star_late,
           avg((score = 1)::int) FILTER (WHERE NOT is_late)     AS one_star_rate_on_time
    FROM marts.fct_delivered_orders
)
SELECT round(100.0 * late_orders / orders, 1)                   AS late_pct_of_orders,
       one_star                                                 AS one_star_reviews,
       one_star_late                                            AS one_star_from_late_orders,
       round(100.0 * one_star_late / one_star, 1)               AS late_pct_of_one_star,
       round(one_star_late - late_orders * one_star_rate_on_time) AS avoidable_one_star
FROM totals;

-- Do people come back after a late first order? Each customer's first order,
-- followed for 180 days after delivery. Only first orders delivered before
-- March 2018 count, so that everyone has the full 180 days in the data.
\o results/11_repeat_purchase.csv
WITH purchases AS (
    SELECT c.customer_unique_id, o.order_id, o.purchased_at
    FROM raw.orders o
    JOIN raw.customers c USING (customer_id)
),
first_purchases AS (
    SELECT DISTINCT ON (customer_unique_id) customer_unique_id, order_id
    FROM purchases
    ORDER BY customer_unique_id, purchased_at, order_id
),
first_orders AS (
    SELECT f.order_id, f.is_late,
           bool_or(p.purchased_at > f.delivered_at
                   AND p.purchased_at <= f.delivered_at + INTERVAL '180 days') AS came_back
    FROM first_purchases
    JOIN marts.fct_delivered_orders f USING (order_id)
    JOIN purchases p USING (customer_unique_id)
    WHERE f.delivered_at < DATE '2018-03-01'
    GROUP BY f.order_id, f.is_late
),
rates AS (
    SELECT is_late, count(*) AS customers, count(*) FILTER (WHERE came_back) AS came_back,
           avg(came_back::int) AS rate
    FROM first_orders
    GROUP BY is_late
)
SELECT CASE WHEN is_late THEN 'Late' ELSE 'On time' END         AS first_order,
       customers,
       came_back,
       round(100 * rate, 2)                                     AS came_back_pct,
       -- 95% margin of error for a share, in percentage points
       round((196 * sqrt(rate * (1 - rate) / customers))::numeric, 2) AS margin_pct
FROM rates
ORDER BY is_late;
\o
