-- Rebuilds everything. From the project folder:  psql -d olist -f run_all.sql
\set ON_ERROR_STOP on
\set QUIET on
SET client_min_messages = warning;

\echo Loading raw tables
\i sql/raw/01_tables.sql
\i sql/raw/02_load.sql

\echo Building staging and marts
\i sql/staging/01_order_items_rollup.sql
\i sql/staging/02_latest_review.sql
\i sql/marts/01_fct_delivered_orders.sql
\i sql/marts/02_seller_scorecard.sql

\echo Testing
\i sql/tests/run_tests.sql

\echo Writing results
\pset format csv
\i sql/analysis/01_trend.sql
\i sql/analysis/02_reviews.sql
\i sql/analysis/03_where_delays_start.sql
\i sql/analysis/04_sellers.sql
\i sql/analysis/05_what_if.sql
\i sql/analysis/06_business_impact.sql
\i sql/analysis/07_headline_numbers.sql
\i sql/dashboard_data.sql
