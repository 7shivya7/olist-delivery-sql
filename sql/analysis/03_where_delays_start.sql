-- Q3. Where does the delay come from: the seller or the carrier?
\o results/05_seller_or_carrier.csv
SELECT CASE WHEN seller_missed_deadline
            THEN 'Seller handed over after the deadline'
            ELSE 'Seller handed over on time' END            AS handover,
       count(*)                                              AS orders,
       count(*) FILTER (WHERE is_late)                       AS late_orders,
       round(100.0 * count(*) FILTER (WHERE is_late) / count(*), 1) AS late_pct,
       round(100.0 * count(*) FILTER (WHERE is_late)
             / sum(count(*) FILTER (WHERE is_late)) OVER (), 1)     AS share_of_late_pct
FROM marts.fct_delivered_orders
WHERE shipped_at IS NOT NULL
GROUP BY seller_missed_deadline
ORDER BY late_orders DESC;

-- States with at least 300 orders. "extra_late_orders" is how many late orders
-- a state has beyond what it would have at the national late rate.
\o results/06_states.csv
WITH by_state AS (
    SELECT customer_state,
           count(*)                                             AS orders,
           count(*) FILTER (WHERE is_late)                      AS late_orders,
           avg(days_to_ship)                                    AS days_to_ship,
           avg(days_in_transit)                                 AS days_in_transit,
           avg(days_promised)                                   AS days_promised,
           avg(score)                                           AS avg_score,
           sum(count(*) FILTER (WHERE is_late)) OVER ()
               / sum(count(*)) OVER ()                          AS national_rate
    FROM marts.fct_delivered_orders
    GROUP BY customer_state
)
SELECT customer_state,
       orders,
       late_orders,
       round(100.0 * late_orders / orders, 1)        AS late_pct,
       round(late_orders - orders * national_rate)   AS extra_late_orders,
       round(days_to_ship, 1)                        AS days_to_ship,
       round(days_in_transit, 1)                     AS days_in_transit,
       round(days_promised, 1)                       AS days_promised,
       round(avg_score, 2)                           AS avg_score
FROM by_state
WHERE orders >= 300
ORDER BY extra_late_orders DESC, customer_state;
\o
