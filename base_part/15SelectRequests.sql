-- 1. Топ-5 самых продаваемых товаров (по количеству проданных единиц)
SELECT 
    p.name AS product_name,
    SUM(oi.quantity) AS total_sold,
    SUM(oi.quantity * oi.unit_price) AS total_revenue
FROM shop.order_items oi
JOIN shop.products p ON oi.product_id = p.product_id
JOIN shop.orders o ON oi.order_id = o.order_id
WHERE o.status != 'Отменён'
GROUP BY p.product_id, p.name
ORDER BY total_sold DESC
LIMIT 5;

-- 2. Выручка по категориям товаров (с учетом вложенности)
WITH category_revenue AS (
    SELECT 
        c.name AS category_name,
        SUM(oi.quantity * oi.unit_price) AS revenue
    FROM shop.categories c
    JOIN shop.products p ON p.category_id = c.category_id
    JOIN shop.order_items oi ON oi.product_id = p.product_id
    JOIN shop.orders o ON o.order_id = oi.order_id
    WHERE o.status != 'Отменён'
    GROUP BY c.name
)
SELECT 
    category_name,
    revenue,
    ROUND((revenue / SUM(revenue) OVER ()) * 100, 2) AS percent_of_total
FROM category_revenue
ORDER BY revenue DESC;

-- 3. Поиск клиентов, которые покупали товары из категории "Электроника", но еще не оставили ни одного отзыва
SELECT 
    u.user_id,
    u.full_name,
    u.email
FROM shop.users u
WHERE u.user_id IN (
    SELECT o.user_id 
    FROM shop.orders o
    JOIN shop.order_items oi ON o.order_id = oi.order_id
    JOIN shop.products p ON oi.product_id = p.product_id
    JOIN shop.categories c ON p.category_id = c.category_id
    WHERE c.name = 'Электроника'
)
AND u.user_id NOT IN (
    SELECT user_id FROM shop.reviews
);

-- 4. Ранжирование пользователей по сумме их покупок (LTV - Lifetime Value)
SELECT 
    u.full_name,
    COUNT(o.order_id) AS orders_count,
    SUM(o.total_amount) AS total_spent,
    RANK() OVER (ORDER BY SUM(o.total_amount) DESC) AS spending_rank
FROM shop.users u
JOIN shop.orders o ON u.user_id = o.user_id
WHERE o.status IN ('Оплачен', 'Отгружен', 'Доставлен')
GROUP BY u.user_id, u.full_name;

-- 5. Среднее время доставки заказов (в днях)
SELECT 
    ROUND(AVG(EXTRACT(EPOCH FROM (s.delivered_at - s.shipped_at)) / 86400), 1) AS avg_delivery_days
FROM shop.shipments s
JOIN shop.orders o ON s.order_id = o.order_id
WHERE s.status = 'Доставлено' AND s.delivered_at IS NOT NULL AND s.shipped_at IS NOT NULL;

-- 6. Товары, чья цена выше средней цены по их собственной категории
SELECT 
    p.name AS product_name,
    p.price,
    c.name AS category_name,
    (SELECT ROUND(AVG(p2.price), 2) FROM shop.products p2 WHERE p2.category_id = c.category_id) AS avg_category_price
FROM shop.products p
JOIN shop.categories c ON p.category_id = c.category_id
WHERE p.price > (
    SELECT AVG(p2.price) 
    FROM shop.products p2 
    WHERE p2.category_id = p.category_id
);

-- 7. Накопительная сумма продаж по дням (Running Total)
WITH daily_sales AS (
    SELECT 
        DATE(created_at) AS sale_date,
        SUM(total_amount) AS daily_revenue
    FROM shop.orders
    WHERE status != 'Отменён'
    GROUP BY DATE(created_at)
)
SELECT 
    sale_date,
    daily_revenue,
    SUM(daily_revenue) OVER (ORDER BY sale_date) AS running_total
FROM daily_sales
ORDER BY sale_date;

-- 8. Полная информация по заказу (Клиент, сумма, статус оплаты, статус доставки)
SELECT 
    o.order_id,
    u.full_name AS customer,
    o.total_amount,
    o.status AS order_status,
    p.status AS payment_status,
    s.status AS shipment_status
FROM shop.orders o
JOIN shop.users u ON o.user_id = u.user_id
LEFT JOIN shop.payments p ON o.order_id = p.order_id
LEFT JOIN shop.shipments s ON o.order_id = s.order_id
ORDER BY o.created_at DESC
LIMIT 20;

-- 9. Иерархия категорий (Родитель -> Дочерняя)
SELECT 
    child.category_id AS child_id,
    child.name AS child_category,
    parent.category_id AS parent_id,
    COALESCE(parent.name, 'Без родителя (Корневая)') AS parent_category
FROM shop.categories child
LEFT JOIN shop.categories parent ON child.parent_id = parent.category_id;

-- 10. Постоянные клиенты (сделали более 2 успешных заказов)
SELECT 
    u.full_name,
    COUNT(o.order_id) AS successful_orders
FROM shop.users u
JOIN shop.orders o ON u.user_id = o.user_id
WHERE o.status IN ('Оплачен', 'Доставлен')
GROUP BY u.user_id, u.full_name
HAVING COUNT(o.order_id) > 2;

-- 11. Динамика продаж: сравнение выручки текущего месяца с предыдущим
WITH monthly_revenue AS (
    SELECT 
        TO_CHAR(created_at, 'YYYY-MM') AS month,
        SUM(total_amount) AS revenue
    FROM shop.orders
    WHERE status != 'Отменён'
    GROUP BY TO_CHAR(created_at, 'YYYY-MM')
)
SELECT 
    month,
    revenue,
    LAG(revenue) OVER (ORDER BY month) AS prev_month_revenue,
    revenue - LAG(revenue) OVER (ORDER BY month) AS revenue_diff
FROM monthly_revenue
ORDER BY month;

-- 12. Самый высокорейтинговый товар в каждой категории
WITH ranked_products AS (
    SELECT 
        c.name AS category,
        p.name AS product,
        ROUND(AVG(r.rating), 2) AS avg_rating,
        COUNT(r.review_id) AS review_count,
        ROW_NUMBER() OVER (PARTITION BY c.category_id ORDER BY AVG(r.rating) DESC) as rn
    FROM shop.products p
    JOIN shop.categories c ON p.category_id = c.category_id
    JOIN shop.reviews r ON p.product_id = r.product_id
    GROUP BY c.category_id, c.name, p.product_id, p.name
)
SELECT category, product, avg_rating, review_count
FROM ranked_products
WHERE rn = 1;

-- 13. Клиенты, которые зарегистрировались, но не сделали ни одного заказа
SELECT 
    u.user_id,
    u.full_name,
    u.email,
    u.created_at AS registration_date
FROM shop.users u
LEFT JOIN shop.orders o ON u.user_id = o.user_id
WHERE o.order_id IS NULL;

-- 14. Самый дорогой и самый дешевый товар от каждого поставщика
SELECT 
    s.name AS supplier_name,
    (SELECT p.name FROM shop.supplies su JOIN shop.products p ON su.product_id = p.product_id WHERE su.supplier_id = s.supplier_id ORDER BY su.purchase_price DESC LIMIT 1) AS most_expensive_supply,
    (SELECT p.name FROM shop.supplies su JOIN shop.products p ON su.product_id = p.product_id WHERE su.supplier_id = s.supplier_id ORDER BY su.purchase_price ASC LIMIT 1) AS cheapest_supply
FROM shop.suppliers s;

-- 15. Анализ способов оплаты: сколько раз использовался каждый способ и на какую сумму
SELECT 
    method,
    COUNT(*) AS usage_count,
    SUM(amount) AS total_amount,
    ROUND(COUNT(*) * 100.0 / SUM(COUNT(*)) OVER(), 2) AS usage_percent
FROM shop.payments
WHERE status = 'Выполнен'
GROUP BY method
ORDER BY usage_count DESC;