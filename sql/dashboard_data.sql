-- Writes docs/data.js, the only file the dashboard reads. Counts and sums are
-- exported, not averages, so the page can add states and months together and
-- still get the right rate.
\pset format unaligned
\pset tuples_only on
\o docs/data.js
SELECT 'const DATA = ' || json_build_object(
    'months', (
        SELECT json_agg(json_build_array(customer_state, to_char(purchase_month, 'YYYY-MM'),
                                         orders, late, late_seller_on_time, score_sum,
                                         one_star, one_star_late)
                        ORDER BY customer_state, purchase_month)
        FROM (
            SELECT customer_state, purchase_month,
                   count(*)                                                       AS orders,
                   count(*) FILTER (WHERE is_late)                                AS late,
                   count(*) FILTER (WHERE is_late AND NOT seller_missed_deadline) AS late_seller_on_time,
                   sum(score)                                                     AS score_sum,
                   count(*) FILTER (WHERE score = 1)                              AS one_star,
                   count(*) FILTER (WHERE score = 1 AND is_late)                  AS one_star_late
            FROM marts.fct_delivered_orders
            GROUP BY customer_state, purchase_month
        ) m),
    'lateness', (
        SELECT json_agg(json_build_array(customer_state, band, orders, score_sum) ORDER BY customer_state, band)
        FROM (
            SELECT customer_state,
                   CASE WHEN days_late <= -8 THEN 0 WHEN days_late < 0 THEN 1 WHEN days_late = 0 THEN 2
                        WHEN days_late <= 3  THEN 3 WHEN days_late <= 7 THEN 4 ELSE 5 END AS band,
                   count(*) AS orders, sum(score) AS score_sum
            FROM marts.fct_delivered_orders
            GROUP BY 1, 2
        ) b),
    'timing', (
        SELECT json_agg(json_build_array(customer_state, reviewed_before_arrival, orders, score_sum))
        FROM (
            SELECT customer_state, reviewed_before_arrival, count(*) AS orders, sum(score) AS score_sum
            FROM marts.fct_delivered_orders
            WHERE is_late
            GROUP BY 1, 2
        ) t),
    -- late orders by how many days late, for the slider that moves the promised date
    'days_late', (
        SELECT json_agg(json_build_array(customer_state, days, orders) ORDER BY customer_state, days)
        FROM (
            SELECT customer_state, least(days_late, 15) AS days, count(*) AS orders
            FROM marts.fct_delivered_orders
            WHERE is_late
            GROUP BY 1, 2
        ) l),
    'sellers', (
        SELECT json_agg(json_build_array(left(seller_id, 8), seller_state, orders, late_orders,
                                         round(expected_late, 1), round(100.0 * missed_deadlines / orders, 1),
                                         round(avg_score, 2))
                        ORDER BY extra_late DESC)
        FROM marts.seller_scorecard
        WHERE orders >= 100)
) || ';';
\o
\pset tuples_only off
