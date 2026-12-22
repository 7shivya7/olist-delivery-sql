-- Data tests. Each one counts rows that break a rule, so 0 is a pass.
-- The run stops here if anything fails, before any results are written.
CREATE SCHEMA IF NOT EXISTS tests;

CREATE TABLE tests.results AS
SELECT 'orders file has the expected 99,441 rows' AS test,
       abs(count(*) - 99441)                      AS bad_rows
FROM raw.orders

UNION ALL
SELECT 'every delivered order is in the mart exactly once', count(*)
FROM (SELECT order_id FROM raw.orders WHERE status = 'delivered' AND delivered_at IS NOT NULL) o
FULL JOIN marts.fct_delivered_orders f USING (order_id)
WHERE o.order_id IS NULL OR f.order_id IS NULL

UNION ALL
SELECT 'order value matches the raw items', count(*)
FROM marts.fct_delivered_orders f
JOIN (SELECT order_id, sum(price) AS value FROM raw.order_items GROUP BY order_id) i USING (order_id)
WHERE f.item_value <> i.value

UNION ALL
SELECT 'no order is delivered before it was bought', count(*)
FROM marts.fct_delivered_orders
WHERE delivered_at < purchased_at

UNION ALL
SELECT 'every delivered order has a review score', count(*)
FROM marts.fct_delivered_orders
WHERE score IS NULL

UNION ALL
SELECT 'the seller scorecard adds up to the single-seller orders',
       abs((SELECT sum(orders) FROM marts.seller_scorecard)
         - (SELECT count(*) FROM marts.fct_delivered_orders WHERE sellers = 1))

UNION ALL
-- by construction, all sellers together are exactly as late as expected,
-- apart from the orders with several sellers that the scorecard leaves out
SELECT 'expected late orders are close to actual ones overall',
       CASE WHEN abs(sum(extra_late)) < 0.02 * sum(late_orders) THEN 0 ELSE 1 END
FROM marts.seller_scorecard;

SELECT CASE WHEN bad_rows = 0 THEN 'pass' ELSE 'FAIL' END AS result, test, bad_rows
FROM tests.results
ORDER BY bad_rows DESC, test;

DO $$
DECLARE failed int;
BEGIN
    SELECT count(*) INTO failed FROM tests.results WHERE bad_rows > 0;
    IF failed > 0 THEN
        RAISE EXCEPTION '% data test(s) failed', failed;
    END IF;
END $$;
