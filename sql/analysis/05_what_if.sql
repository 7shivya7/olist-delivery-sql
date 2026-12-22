-- Q5. What if the promised date were a few days later in the worst states?
-- This only moves the promise. It says nothing about shoppers who might not buy
-- when they see a later date, because the data has no abandoned carts.
\o results/09_what_if_promise.csv
WITH worst_states AS (
    SELECT customer_state
    FROM marts.fct_delivered_orders
    GROUP BY customer_state
    HAVING count(*) >= 300 AND avg(is_late::int) > 0.10
),
scenario AS (
    SELECT extra_days,
           count(*)                                                    AS orders,
           count(*) FILTER (WHERE d.days_late > 0)               AS late_now,
           count(*) FILTER (WHERE d.days_late > e.extra_days)    AS late_then
    FROM marts.fct_delivered_orders d
    JOIN worst_states USING (customer_state)
    CROSS JOIN generate_series(0, 7) AS e(extra_days)
    GROUP BY extra_days
)
SELECT extra_days,
       orders,
       late_then                                          AS late_orders,
       round(100.0 * late_then / orders, 1)               AS late_pct,
       late_now - late_then                               AS late_orders_avoided,
       round(100.0 * (late_now - late_then) / late_now, 1) AS avoided_pct
FROM scenario
ORDER BY extra_days;
\o
