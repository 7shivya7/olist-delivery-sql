-- Q2. How much does a late delivery hurt the review?
\o results/02_score_by_lateness.csv
WITH banded AS (
    SELECT score,
           CASE
               WHEN days_late <= -8 THEN 1
               WHEN days_late <= -1 THEN 2
               WHEN days_late =   0 THEN 3
               WHEN days_late <=  3 THEN 4
               WHEN days_late <=  7 THEN 5
               ELSE 6
           END AS band
    FROM marts.fct_delivered_orders
    WHERE score IS NOT NULL
)
SELECT CASE band
           WHEN 1 THEN '8+ days early'
           WHEN 2 THEN '1-7 days early'
           WHEN 3 THEN 'On the promised day'
           WHEN 4 THEN '1-3 days late'
           WHEN 5 THEN '4-7 days late'
           ELSE '8+ days late'
       END                                                      AS delivered,
       count(*)                                                 AS orders,
       round(avg(score), 2)                                     AS avg_score,
       round(100.0 * count(*) FILTER (WHERE score <= 2) / count(*), 1) AS low_score_pct
FROM banded
GROUP BY band
ORDER BY band;

-- Is it the wait or the broken promise? Compare late and on-time orders that
-- took the same number of days to arrive.
\o results/03_same_wait_late_vs_on_time.csv
WITH grouped AS (
    SELECT width_bucket(days_to_deliver, ARRAY[0, 11, 16, 21, 26, 31]) AS bucket,
           is_late, score
    FROM marts.fct_delivered_orders
    WHERE score IS NOT NULL
)
SELECT (ARRAY['0-10', '11-15', '16-20', '21-25', '26-30', '31+'])[bucket] AS days_to_deliver,
       count(*) FILTER (WHERE NOT is_late)                 AS on_time_orders,
       count(*) FILTER (WHERE is_late)                     AS late_orders,
       round(avg(score) FILTER (WHERE NOT is_late), 2)     AS on_time_score,
       round(avg(score) FILTER (WHERE is_late), 2)         AS late_score,
       round(avg(score) FILTER (WHERE NOT is_late)
           - avg(score) FILTER (WHERE is_late), 2)         AS gap
FROM grouped
GROUP BY bucket
ORDER BY bucket;

-- Some surveys went out before the parcel arrived, so check how many.
\o results/04_review_timing.csv
SELECT CASE WHEN is_late THEN 'Late' ELSE 'On time' END              AS delivery,
       CASE WHEN reviewed_before_arrival
            THEN 'Before it arrived' ELSE 'After it arrived' END     AS reviewed,
       count(*)                                                      AS orders,
       round(100.0 * count(*) / sum(count(*)) OVER (PARTITION BY is_late), 1) AS pct_of_group,
       round(avg(score), 2)                                          AS avg_score
FROM marts.fct_delivered_orders
GROUP BY is_late, reviewed_before_arrival
ORDER BY is_late, reviewed_before_arrival DESC;
\o
