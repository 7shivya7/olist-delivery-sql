-- Q1. Is delivery getting better or worse?
-- 2016 is left out: it has a few hundred orders and gaps between months.
\o results/01_monthly_trend.csv
WITH monthly AS (
    SELECT purchase_month,
           count(*)                                 AS orders,
           count(*) FILTER (WHERE is_late)          AS late_orders,
           avg(days_to_deliver)                     AS avg_days_to_deliver,
           avg(days_promised)                       AS avg_days_promised,
           avg(score)                               AS avg_score
    FROM marts.fct_delivered_orders
    WHERE purchased_at >= DATE '2017-01-01'
    GROUP BY purchase_month
)
SELECT purchase_month,
       orders,
       late_orders,
       round(100.0 * late_orders / orders, 1)       AS late_pct,
       round(100.0 * late_orders / orders
             - lag(100.0 * late_orders / orders) OVER w, 1) AS late_pct_change,
       round(100.0 * sum(late_orders) OVER last3
                   / sum(orders)      OVER last3, 1) AS late_pct_3_month,
       round(avg_days_to_deliver, 1)                AS avg_days_to_deliver,
       round(avg_days_promised, 1)                  AS avg_days_promised,
       round(avg_score, 2)                          AS avg_score
FROM monthly
WINDOW w     AS (ORDER BY purchase_month),
       last3 AS (ORDER BY purchase_month ROWS BETWEEN 2 PRECEDING AND CURRENT ROW)
ORDER BY purchase_month;
\o
