-- The numbers in the README and the dashboard text that no other file in
-- results/ shows directly, so that each one can be looked up.
\o results/12_headline_numbers.csv
WITH totals AS (
    SELECT count(*)                                      AS orders,
           count(*) FILTER (WHERE is_late)               AS late,
           count(*) FILTER (WHERE days_late > 3)         AS late_3_days_later,
           avg(score) FILTER (WHERE is_late)             AS score_late,
           avg(score) FILTER (WHERE NOT is_late)         AS score_on_time
    FROM marts.fct_delivered_orders
),
call_list AS (
    -- same rule as results/08_seller_call_list.csv
    SELECT extra_late
    FROM marts.seller_scorecard
    WHERE orders >= 100
    ORDER BY extra_late DESC
    LIMIT 15
)
SELECT n.what, n.value
FROM totals t
CROSS JOIN LATERAL (VALUES
    (1, 'Delivered orders',                                       t.orders::numeric),
    (2, 'Late orders',                                            t.late),
    (3, 'Late orders, percent',                                   round(100.0 * t.late / t.orders, 1)),
    (4, 'Average stars, late orders',                             round(t.score_late, 2)),
    (5, 'Average stars, on-time orders',                          round(t.score_on_time, 2)),
    (6, 'Late orders avoided if every promise were 3 days later', t.late - t.late_3_days_later),
    (7, 'Late orders left in that case, percent',                 round(100.0 * t.late_3_days_later / t.orders, 1)),
    (8, 'Extra late orders of the 15 sellers on the call list',   (SELECT round(sum(extra_late)) FROM call_list))
) AS n (position, what, value)
ORDER BY n.position;
\o
