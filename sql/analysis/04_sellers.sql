-- Q4. Which sellers should someone call first?

-- How concentrated are the missed handover deadlines?
\o results/07_seller_concentration.csv
WITH ranked AS (
    SELECT row_number() OVER w                AS top_sellers,
           sum(missed_deadlines) OVER w       AS running_missed,
           sum(orders) OVER w                 AS running_orders,
           sum(missed_deadlines) OVER ()      AS all_missed,
           sum(orders) OVER ()                AS all_orders,
           count(*) OVER ()                   AS all_sellers
    FROM marts.seller_scorecard
    WINDOW w AS (ORDER BY missed_deadlines DESC, orders, seller_id)
)
SELECT top_sellers,
       round(100.0 * top_sellers    / all_sellers, 1)  AS pct_of_sellers,
       round(100.0 * running_missed / all_missed, 1)   AS pct_of_missed_deadlines,
       round(100.0 * running_orders / all_orders, 1)   AS pct_of_orders
FROM ranked
WHERE top_sellers IN (10, 25, 50, 100, 250, 500)
ORDER BY top_sellers;

-- The call list: sellers with at least 100 orders, ranked by how many more late
-- orders they have than their delivery states would explain.
\o results/08_seller_call_list.csv
SELECT rank() OVER (ORDER BY extra_late DESC)            AS priority,
       left(seller_id, 8)                                AS seller,
       seller_state,
       orders,
       late_orders,
       round(expected_late, 1)                           AS expected_late,
       round(extra_late, 1)                              AS extra_late,
       round(100.0 * missed_deadlines / orders, 1)       AS missed_deadline_pct,
       round(revenue)                                    AS revenue_brl,
       round(avg_score, 2)                               AS avg_score
FROM marts.seller_scorecard
WHERE orders >= 100
ORDER BY priority
LIMIT 15;
\o
