-- Loads the compressed CSVs. Run from the project folder.
SET search_path = raw;

\copy customers            FROM PROGRAM 'gzip -dc data/customers.csv.gz'      CSV HEADER
\copy sellers              FROM PROGRAM 'gzip -dc data/sellers.csv.gz'        CSV HEADER
\copy products             FROM PROGRAM 'gzip -dc data/products.csv.gz'       CSV HEADER
\copy category_translation FROM 'data/category_translation.csv'               CSV HEADER
\copy orders               FROM PROGRAM 'gzip -dc data/orders.csv.gz'         CSV HEADER
\copy order_items          FROM PROGRAM 'gzip -dc data/order_items.csv.gz'    CSV HEADER
\copy order_payments       FROM PROGRAM 'gzip -dc data/order_payments.csv.gz' CSV HEADER
\copy order_reviews        FROM PROGRAM 'gzip -dc data/order_reviews.csv.gz'  CSV HEADER

CREATE INDEX ON order_items (seller_id);
CREATE INDEX ON order_items (product_id);
CREATE INDEX ON order_reviews (order_id);
CREATE INDEX ON orders (customer_id);
ANALYZE;
