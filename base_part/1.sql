TRUNCATE TABLE 
    shop.reviews, 
    shop.supplies, 
    shop.shipments, 
    shop.payments, 
    shop.order_items, 
    shop.orders, 
    shop.products, 
    shop.categories, 
    shop.addresses, 
    shop.suppliers, 
    shop.warehouses, 
    shop.users 
CASCADE;


\copy shop.users FROM 'users.csv' WITH (FORMAT csv, HEADER true, DELIMITER ',', NULL '', ENCODING 'UTF8');
\copy shop.addresses FROM 'addresses.csv' WITH (FORMAT csv, HEADER true, DELIMITER ',', NULL '', ENCODING 'UTF8');
\copy shop.categories FROM 'categories.csv' WITH (FORMAT csv, HEADER true, DELIMITER ',', NULL '', ENCODING 'UTF8');
\copy shop.suppliers FROM 'suppliers.csv' WITH (FORMAT csv, HEADER true, DELIMITER ',', NULL '', ENCODING 'UTF8');
\copy shop.warehouses FROM 'warehouses.csv' WITH (FORMAT csv, HEADER true, DELIMITER ',', NULL '', ENCODING 'UTF8');

\copy shop.products FROM 'products.csv' WITH (FORMAT csv, HEADER true, DELIMITER ',', NULL '', ENCODING 'UTF8');

\copy shop.orders FROM 'orders.csv' WITH (FORMAT csv, HEADER true, DELIMITER ',', NULL '', ENCODING 'UTF8');
\copy shop.supplies FROM 'supplies.csv' WITH (FORMAT csv, HEADER true, DELIMITER ',', NULL '', ENCODING 'UTF8');

\copy shop.order_items FROM 'order_items.csv' WITH (FORMAT csv, HEADER true, DELIMITER ',', NULL '', ENCODING 'UTF8');
\copy shop.payments FROM 'payments.csv' WITH (FORMAT csv, HEADER true, DELIMITER ',', NULL '', ENCODING 'UTF8');
\copy shop.shipments FROM 'shipments.csv' WITH (FORMAT csv, HEADER true, DELIMITER ',', NULL '', ENCODING 'UTF8');
\copy shop.reviews FROM 'reviews.csv' WITH (FORMAT csv, HEADER true, DELIMITER ',', NULL '', ENCODING 'UTF8');