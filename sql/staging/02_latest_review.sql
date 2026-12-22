-- Grain: one row per reviewed order.
-- A few hundred orders have more than one review. The last answer wins, and
-- review_id breaks ties so that every run picks the same row.
CREATE VIEW staging.latest_review AS
SELECT DISTINCT ON (order_id)
       order_id, score, answered_at
FROM raw.order_reviews
ORDER BY order_id, answered_at DESC, review_id;
