-- Loads the compressed CSVs. Run from the project folder.
SET search_path = raw;

\copy customers     FROM PROGRAM 'gzip -dc data/customers.csv.gz'     CSV HEADER
\copy sellers       FROM PROGRAM 'gzip -dc data/sellers.csv.gz'       CSV HEADER
\copy orders        FROM PROGRAM 'gzip -dc data/orders.csv.gz'        CSV HEADER
\copy order_items   FROM PROGRAM 'gzip -dc data/order_items.csv.gz'   CSV HEADER
\copy order_reviews FROM PROGRAM 'gzip -dc data/order_reviews.csv.gz' CSV HEADER

ANALYZE;
