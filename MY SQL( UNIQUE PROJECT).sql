
CREATE DATABASE zomato_food_delivery;


USE zomato_food_delivery;



-- customers

CREATE TABLE customers (
    customer_id INT PRIMARY KEY AUTO_INCREMENT,
    name VARCHAR(255) NOT NULL,
    email VARCHAR(255) UNIQUE,
    phone VARCHAR(15) UNIQUE,
    location TEXT,
    signup_date DATE,
    is_premium BOOLEAN DEFAULT FALSE,
    preferred_cuisine VARCHAR(100) DEFAULT 'Indian',
    total_orders INT DEFAULT 0,
    average_rating DECIMAL(3,2),

    CHECK (total_orders >= 0),
    CHECK (average_rating BETWEEN 0 AND 5)
);

select * from customers;

-- delivery person

CREATE TABLE delivery_persons (
    delivery_person_id INT PRIMARY KEY AUTO_INCREMENT,
    name VARCHAR(255) NOT NULL,
    contact_number VARCHAR(15) UNIQUE,
    vehicle_type VARCHAR(50),
    total_deliveries INT DEFAULT 0,
    average_rating DECIMAL(3,2),
    location TEXT,

    CHECK (total_deliveries >= 0),
    CHECK (average_rating BETWEEN 0 AND 5)
);

select * from delivery_persons;
-- Restaurnt

CREATE TABLE restaurant (
    restaurant_id INT PRIMARY KEY AUTO_INCREMENT,
    name VARCHAR(255) NOT NULL,
    cuisine_type VARCHAR(100),
    location TEXT,
    owner_name VARCHAR(255),
    average_delivery_time INT,
    contact_number VARCHAR(15),
    rating DECIMAL(2,1),
    total_orders INT DEFAULT 0,
    is_active BOOLEAN DEFAULT TRUE,

    CHECK (average_delivery_time >= 0),
    CHECK (rating BETWEEN 0 AND 5),
    CHECK (total_orders >= 0)
);

select * from restaurant;

-- order_details

CREATE TABLE order_details (
    order_id INT PRIMARY KEY AUTO_INCREMENT,
    customer_id INT NOT NULL,
    restaurant_id INT NOT NULL,
    order_date DATETIME NOT NULL,
    delivery_time DATETIME,
    status VARCHAR(30) DEFAULT 'Pending',
    total_amount DECIMAL(10,2),
    payment_mode VARCHAR(30),
    discount_applied DECIMAL(8,2) DEFAULT 0,
    feedback_rating DECIMAL(3,2),

    FOREIGN KEY (customer_id)
        REFERENCES customers(customer_id)
        ON DELETE CASCADE,

    FOREIGN KEY (restaurant_id)
        REFERENCES restaurant(restaurant_id)
        ON DELETE CASCADE,

    CHECK (total_amount >= 0),
    CHECK (discount_applied >= 0),
    CHECK (feedback_rating BETWEEN 0 AND 5)
);

select * from order_details;
-- deliveries

CREATE TABLE deliveries (
    delivery_id INT PRIMARY KEY AUTO_INCREMENT,
    order_id INT NOT NULL,
    delivery_person_id INT,
    delivery_status VARCHAR(30),
    distance DECIMAL(7,2),
    delivery_time INT,
    estimated_time INT,
    delivery_fee DECIMAL(10,2),
    vehicle_type VARCHAR(50),

    FOREIGN KEY (order_id)
        REFERENCES order_details(order_id)
        ON DELETE CASCADE,

    FOREIGN KEY (delivery_person_id)
        REFERENCES delivery_persons(delivery_person_id)
        ON DELETE SET NULL,

    CHECK (distance >= 0),
    CHECK (delivery_time >= 0),
    CHECK (estimated_time >= 0),
    CHECK (delivery_fee >= 0)
);

select * from deliveries;



-- ============================================================================
-- QUESTION 1: What are the total orders, gross revenue, net spend, and average feedback rating for customers?
-- Problem: Identify customer spending metrics (total orders, gross spend, net spend after discount, and average feedback rating) across customers and order_details.
-- ============================================================================

-- 1. Using Basic Functions
SELECT 
    COUNT(order_id) AS total_orders,
    SUM(total_amount) AS gross_revenue,
    SUM(total_amount - discount_applied) AS net_revenue,
    AVG(feedback_rating) AS avg_feedback
FROM order_details
WHERE status = 'Delivered';

-- 2. Using Clauses (GROUP BY, LIMIT)
SELECT 
    c.customer_id,
    c.name AS customer_name,
    COUNT(o.order_id) AS delivered_orders,
    SUM(o.total_amount - o.discount_applied) AS net_spent
FROM customers c
JOIN order_details o ON c.customer_id = o.customer_id
WHERE o.status = 'Delivered'
GROUP BY c.customer_id, c.name
ORDER BY net_spent DESC
LIMIT 5;

-- 3. Using View, Derived Table, and Subqueries
CREATE OR REPLACE VIEW vw_customer_spending AS
SELECT 
    c.customer_id,
    c.name,
    COUNT(o.order_id) AS total_orders,
    SUM(o.total_amount) AS total_spent
FROM customers c
JOIN order_details o ON c.customer_id = o.customer_id
WHERE o.status = 'Delivered'
GROUP BY c.customer_id, c.name;

SELECT * FROM vw_customer_spending;

SELECT customer_id, name, total_spent
FROM (
    SELECT * FROM vw_customer_spending
) AS temp_table
WHERE total_spent > (SELECT AVG(total_spent) FROM vw_customer_spending)
ORDER BY total_spent DESC;

-- 4. Using Stored Procedure and CTE
DELIMITER //
CREATE PROCEDURE sp_get_top_customers(IN p_limit INT)
BEGIN
    WITH customer_cte AS (
        SELECT 
            c.customer_id,
            c.name,
            COUNT(o.order_id) AS total_orders,
            SUM(o.total_amount) AS total_spent
        FROM customers c
        JOIN order_details o ON c.customer_id = o.customer_id
        WHERE o.status = 'Delivered'
        GROUP BY c.customer_id, c.name
    )
    SELECT *
    FROM customer_cte
    ORDER BY total_spent DESC
    LIMIT p_limit;
END //
DELIMITER ;

CALL sp_get_top_customers(5);


-- ============================================================================
-- QUESTION 2: What is the total sales revenue, order volume, and average rating for each cuisine type and restaurant?
-- Problem: Evaluate restaurant revenue, discount impact, and ratings across different cuisine_type categories using restaurant and order_details.
-- ============================================================================

-- 1. Using Basic Functions
SELECT 
    COUNT(restaurant_id) AS total_active_restaurants,
    AVG(rating) AS avg_rating,
    MAX(average_delivery_time) AS slowest_delivery_time,
    MIN(average_delivery_time) AS fastest_delivery_time
FROM restaurant
WHERE is_active = 1;

-- 2. Using Clauses (GROUP BY, LIMIT)
SELECT 
    r.cuisine_type,
    COUNT(o.order_id) AS total_orders,
    SUM(o.total_amount) AS total_sales,
    AVG(r.rating) AS avg_rating
FROM restaurant r
JOIN order_details o ON r.restaurant_id = o.restaurant_id
GROUP BY r.cuisine_type
ORDER BY total_sales DESC
LIMIT 5;

-- 3. Using View, Derived Table, and Subqueries
CREATE OR REPLACE VIEW vw_restaurant_sales AS
SELECT 
    r.restaurant_id,
    r.name,
    r.cuisine_type,
    SUM(o.total_amount) AS total_sales
FROM restaurant r
JOIN order_details o ON r.restaurant_id = o.restaurant_id
WHERE o.status = 'Delivered'
GROUP BY r.restaurant_id, r.name, r.cuisine_type;

SELECT * FROM vw_restaurant_sales;

SELECT restaurant_id, name, cuisine_type, total_sales
FROM (
    SELECT * FROM vw_restaurant_sales
) AS temp_rest
WHERE total_sales > (SELECT AVG(total_sales) FROM vw_restaurant_sales)
ORDER BY total_sales DESC;

-- 4. Using Stored Procedure and CTE
DELIMITER //
CREATE PROCEDURE sp_get_cuisine_sales(IN p_cuisine VARCHAR(100))
BEGIN
    WITH rest_cte AS (
        SELECT 
            r.restaurant_id,
            r.name,
            r.rating,
            COUNT(o.order_id) AS total_orders,
            SUM(o.total_amount) AS total_sales
        FROM restaurant r
        JOIN order_details o ON r.restaurant_id = o.restaurant_id
        WHERE r.cuisine_type = p_cuisine AND o.status = 'Delivered'
        GROUP BY r.restaurant_id, r.name, r.rating
    )
    SELECT *
    FROM rest_cte
    ORDER BY total_sales DESC;
END //
DELIMITER ;

CALL sp_get_cuisine_sales('North Indian');


-- ============================================================================
-- QUESTION 3: How does actual delivery time compare against estimated delivery time across different vehicle types?
-- Problem: Compare actual delivery_time against estimated_time in the deliveries table to measure on-time vs. delayed deliveries.
-- ============================================================================

-- 1. Using Basic Functions
SELECT 
    COUNT(delivery_id) AS total_deliveries,
    AVG(delivery_time) AS avg_actual_time,
    AVG(estimated_time) AS avg_estimated_time,
    MAX(delivery_time) AS max_delivery_time
FROM deliveries
WHERE delivery_status = 'Delivered';

-- 2. Using Clauses (GROUP BY, LIMIT)
SELECT 
    vehicle_type,
    COUNT(delivery_id) AS total_trips,
    AVG(distance) AS avg_distance,
    AVG(delivery_time) AS avg_time_mins
FROM deliveries
WHERE delivery_status = 'Delivered'
GROUP BY vehicle_type
ORDER BY avg_time_mins ASC
LIMIT 4;

-- 3. Using View, Derived Table, and Subqueries
CREATE OR REPLACE VIEW vw_delivery_times AS
SELECT 
    delivery_id,
    order_id,
    vehicle_type,
    delivery_time,
    estimated_time
FROM deliveries
WHERE delivery_status = 'Delivered';

SELECT * FROM vw_delivery_times;

SELECT delivery_id, vehicle_type, delivery_time, estimated_time
FROM (
    SELECT * FROM vw_delivery_times
) AS temp_del
WHERE delivery_time > (SELECT AVG(delivery_time) FROM vw_delivery_times)
ORDER BY delivery_time DESC;

-- 4. Using Stored Procedure and CTE
DELIMITER //
CREATE PROCEDURE sp_check_vehicle_speed(IN p_vehicle VARCHAR(50))
BEGIN
    WITH speed_cte AS (
        SELECT 
            delivery_id,
            distance,
            delivery_time,
            estimated_time
        FROM deliveries
        WHERE delivery_status = 'Delivered' AND vehicle_type = p_vehicle
    )
    SELECT 
        COUNT(delivery_id) AS total_trips,
        AVG(distance) AS avg_distance,
        AVG(delivery_time) AS avg_actual_time,
        AVG(estimated_time) AS avg_estimated_time
    FROM speed_cte;
END //
DELIMITER ;

CALL sp_check_vehicle_speed('Electric Bike');


-- ============================================================================
-- QUESTION 4: Who are the top delivery partners ranked by total delivery fees earned, distance covered, and ratings?
-- Problem: Analyze delivery partners' completed deliveries, total delivery fees earned, distance covered, and ratings across delivery_persons and deliveries.
-- ============================================================================

-- 1. Using Basic Functions
SELECT 
    COUNT(delivery_person_id) AS total_partners,
    AVG(average_rating) AS avg_partner_rating,
    MAX(total_deliveries) AS max_deliveries,
    MIN(total_deliveries) AS min_deliveries
FROM delivery_persons;

-- 2. Using Clauses (GROUP BY, LIMIT)
SELECT 
    dp.delivery_person_id,
    dp.name,
    COUNT(d.delivery_id) AS completed_trips,
    SUM(d.delivery_fee) AS total_fees_earned,
    SUM(d.distance) AS total_distance_km
FROM delivery_persons dp
JOIN deliveries d ON dp.delivery_person_id = d.delivery_person_id
WHERE d.delivery_status = 'Delivered'
GROUP BY dp.delivery_person_id, dp.name
ORDER BY total_fees_earned DESC
LIMIT 10;

-- 3. Using View, Derived Table, and Subqueries
CREATE OR REPLACE VIEW vw_partner_fees AS
SELECT 
    dp.delivery_person_id,
    dp.name,
    dp.average_rating,
    SUM(d.delivery_fee) AS total_fees
FROM delivery_persons dp
JOIN deliveries d ON dp.delivery_person_id = d.delivery_person_id
WHERE d.delivery_status = 'Delivered'
GROUP BY dp.delivery_person_id, dp.name, dp.average_rating;

SELECT * FROM vw_partner_fees;

SELECT delivery_person_id, name, average_rating, total_fees
FROM (
    SELECT * FROM vw_partner_fees
) AS temp_partner
WHERE total_fees > (SELECT AVG(total_fees) FROM vw_partner_fees)
ORDER BY total_fees DESC;

-- 4. Using Stored Procedure and CTE
DELIMITER //
CREATE PROCEDURE sp_top_partners(IN p_limit INT)
BEGIN
    WITH partner_cte AS (
        SELECT 
            dp.delivery_person_id,
            dp.name,
            dp.average_rating,
            COUNT(d.delivery_id) AS trips,
            SUM(d.delivery_fee) AS total_fees
        FROM delivery_persons dp
        JOIN deliveries d ON dp.delivery_person_id = d.delivery_person_id
        WHERE d.delivery_status = 'Delivered'
        GROUP BY dp.delivery_person_id, dp.name, dp.average_rating
    )
    SELECT *
    FROM partner_cte
    ORDER BY total_fees DESC
    LIMIT p_limit;
END //
DELIMITER ;

CALL sp_top_partners(5);


-- ============================================================================
-- QUESTION 5: What is the order share, net revenue, and discount utilization across each payment mode?
-- Problem: Break down order volume, gross amount, and discounts across payment_mode (Cash, Credit Card, UPI) in order_details.
-- ============================================================================

-- 1. Using Basic Functions
SELECT 
    COUNT(order_id) AS total_orders,
    SUM(total_amount) AS total_revenue,
    AVG(discount_applied) AS avg_discount,
    MAX(discount_applied) AS highest_discount
FROM order_details;

-- 2. Using Clauses (GROUP BY, LIMIT)
SELECT 
    payment_mode,
    COUNT(order_id) AS total_orders,
    SUM(total_amount) AS gross_revenue,
    AVG(discount_applied) AS avg_discount
FROM order_details
GROUP BY payment_mode
ORDER BY total_orders DESC
LIMIT 5;

-- 3. Using View, Derived Table, and Subqueries
CREATE OR REPLACE VIEW vw_payment_totals AS
SELECT 
    payment_mode,
    COUNT(order_id) AS order_count,
    SUM(total_amount) AS total_sales
FROM order_details
WHERE status = 'Delivered'
GROUP BY payment_mode;

SELECT * FROM vw_payment_totals;

SELECT payment_mode, order_count, total_sales
FROM (
    SELECT * FROM vw_payment_totals
) AS temp_pay
WHERE total_sales > (SELECT AVG(total_sales) FROM vw_payment_totals);

-- 4. Using Stored Procedure and CTE
DELIMITER //
CREATE PROCEDURE sp_orders_by_status(IN p_status VARCHAR(30))
BEGIN
    WITH pay_cte AS (
        SELECT 
            payment_mode,
            COUNT(order_id) AS total_orders,
            SUM(total_amount) AS gross_sales,
            SUM(discount_applied) AS total_discount
        FROM order_details
        WHERE status = p_status
        GROUP BY payment_mode
    )
    SELECT *
    FROM pay_cte
    ORDER BY gross_sales DESC;
END //
DELIMITER ;

CALL sp_orders_by_status('Delivered');


-- ============================================================================
-- QUESTION 6: How do order frequency, average bill value, and feedback ratings compare between Premium and Standard customers?
-- Problem: Compare ordering frequency, average order value, and discount usage between is_premium = TRUE and is_premium = FALSE customers across customers and order_details.
-- ============================================================================

-- 1. Using Basic Functions
SELECT 
    COUNT(customer_id) AS total_customers,
    AVG(total_orders) AS avg_orders_per_customer,
    AVG(average_rating) AS avg_customer_rating
FROM customers;

-- 2. Using Clauses (GROUP BY, LIMIT)
SELECT 
    c.is_premium,
    COUNT(o.order_id) AS total_orders,
    AVG(o.total_amount) AS avg_bill,
    AVG(o.feedback_rating) AS avg_feedback
FROM customers c
JOIN order_details o ON c.customer_id = o.customer_id
GROUP BY c.is_premium
ORDER BY total_orders DESC
LIMIT 5;

-- 3. Using View, Derived Table, and Subqueries
CREATE OR REPLACE VIEW vw_customer_bill_avg AS
SELECT 
    c.customer_id,
    c.name,
    c.is_premium,
    AVG(o.total_amount) AS avg_bill
FROM customers c
JOIN order_details o ON c.customer_id = o.customer_id
WHERE o.status = 'Delivered'
GROUP BY c.customer_id, c.name, c.is_premium;

SELECT * FROM vw_customer_bill_avg;

SELECT customer_id, name, avg_bill
FROM (
    SELECT * FROM vw_customer_bill_avg WHERE is_premium = 1
) AS temp_prem
WHERE avg_bill > (SELECT AVG(avg_bill) FROM vw_customer_bill_avg)
ORDER BY avg_bill DESC;

-- 4. Using Stored Procedure and CTE
DELIMITER //
CREATE PROCEDURE sp_tier_summary(IN p_premium_flag BOOLEAN)
BEGIN
    WITH tier_cte AS (
        SELECT 
            c.is_premium,
            COUNT(o.order_id) AS total_orders,
            AVG(o.total_amount) AS avg_bill,
            AVG(o.discount_applied) AS avg_discount
        FROM customers c
        JOIN order_details o ON c.customer_id = o.customer_id
        WHERE c.is_premium = p_premium_flag AND o.status = 'Delivered'
        GROUP BY c.is_premium
    )
    SELECT * FROM tier_cte;
END //
DELIMITER ;

CALL sp_tier_summary(TRUE);


-- ============================================================================
-- QUESTION 7: What are the monthly trends for delivered orders, cancellations, and net revenue over time?
-- Problem: Track monthly order volume, cancellations, and net revenue over time using order_date in order_details.
-- ============================================================================

-- 1. Using Basic Functions
SELECT 
    MIN(order_date) AS first_order_date,
    MAX(order_date) AS last_order_date,
    COUNT(order_id) AS total_orders,
    SUM(total_amount) AS total_sales
FROM order_details;

-- 2. Using Clauses (GROUP BY, LIMIT)
SELECT 
    YEAR(order_date) AS order_year,
    MONTH(order_date) AS order_month,
    COUNT(order_id) AS total_orders,
    SUM(total_amount) AS monthly_sales
FROM order_details
WHERE status = 'Delivered'
GROUP BY YEAR(order_date), MONTH(order_date)
ORDER BY monthly_sales DESC
LIMIT 6;

-- 3. Using View, Derived Table, and Subqueries
CREATE OR REPLACE VIEW vw_monthly_sales AS
SELECT 
    YEAR(order_date) AS order_year,
    MONTH(order_date) AS order_month,
    COUNT(order_id) AS total_orders,
    SUM(total_amount) AS monthly_sales
FROM order_details
WHERE status = 'Delivered'
GROUP BY YEAR(order_date), MONTH(order_date);

SELECT * FROM vw_monthly_sales;

SELECT order_year, order_month, total_orders, monthly_sales
FROM (
    SELECT * FROM vw_monthly_sales
) AS temp_month
WHERE monthly_sales > (SELECT AVG(monthly_sales) FROM vw_monthly_sales)
ORDER BY monthly_sales DESC;

-- 4. Using Stored Procedure and CTE
DELIMITER //
CREATE PROCEDURE sp_sales_by_year(IN p_year INT)
BEGIN
    WITH year_cte AS (
        SELECT 
            MONTH(order_date) AS month_number,
            COUNT(order_id) AS total_orders,
            SUM(total_amount) AS total_sales
        FROM order_details
        WHERE YEAR(order_date) = p_year AND status = 'Delivered'
        GROUP BY MONTH(order_date)
    )
    SELECT *
    FROM year_cte
    ORDER BY month_number ASC;
END //
DELIMITER ;

CALL sp_sales_by_year(2024);


-- ============================================================================
-- QUESTION 8: Which orders show lifecycle status mismatches across customers, restaurants, order details, deliveries, and delivery partners?
-- Problem: Combine order_details, customers, restaurant, deliveries, and delivery_persons to inspect end-to-end order lifecycle mismatches (e.g., orders marked Delivered whose delivery record is Cancelled or delayed).
-- ============================================================================

-- 1. Using Basic Functions
SELECT 
    COUNT(o.order_id) AS total_matched_orders
FROM order_details o
JOIN deliveries d ON o.order_id = d.order_id
WHERE o.status <> d.delivery_status;

-- 2. Using Clauses (GROUP BY, LIMIT)
SELECT 
    o.status AS order_status,
    d.delivery_status,
    COUNT(o.order_id) AS total_count,
    AVG(o.total_amount) AS avg_amount
FROM order_details o
JOIN deliveries d ON o.order_id = d.order_id
GROUP BY o.status, d.delivery_status
ORDER BY total_count DESC
LIMIT 10;

-- 3. Using View, Derived Table, and Subqueries
CREATE OR REPLACE VIEW vw_all_order_details AS
SELECT 
    o.order_id,
    c.name AS customer_name,
    r.name AS restaurant_name,
    dp.name AS delivery_partner,
    o.status AS order_status,
    d.delivery_status,
    o.total_amount
FROM order_details o
JOIN customers c ON o.customer_id = c.customer_id
JOIN restaurant r ON o.restaurant_id = r.restaurant_id
JOIN deliveries d ON o.order_id = d.order_id
JOIN delivery_persons dp ON d.delivery_person_id = dp.delivery_person_id;

SELECT * FROM vw_all_order_details;

SELECT *
FROM (
    SELECT * FROM vw_all_order_details WHERE order_status <> delivery_status
) AS temp_audit
WHERE total_amount > (SELECT AVG(total_amount) FROM order_details)
ORDER BY total_amount DESC;

-- 4. Using Stored Procedure and CTE
DELIMITER //
CREATE PROCEDURE sp_check_orders_by_status(IN p_order_status VARCHAR(30))
BEGIN
    WITH audit_cte AS (
        SELECT 
            o.order_id,
            c.name AS customer_name,
            r.name AS restaurant_name,
            dp.name AS delivery_partner,
            o.status AS order_status,
            d.delivery_status,
            o.total_amount
        FROM order_details o
        JOIN customers c ON o.customer_id = c.customer_id
        JOIN restaurant r ON o.restaurant_id = r.restaurant_id
        JOIN deliveries d ON o.order_id = d.order_id
        JOIN delivery_persons dp ON d.delivery_person_id = dp.delivery_person_id
        WHERE o.status = p_order_status
    )
    SELECT *
    FROM audit_cte
    ORDER BY total_amount DESC
    LIMIT 10;
END //
DELIMITER ;

CALL sp_check_orders_by_status('Delivered');

-- ============================================================================
-- QUESTION 9: What are the peak ordering hours and busiest days of the week by order volume and revenue?
-- Problem: Identify peak ordering hours and busiest days of the week using order_date in order_details to optimize staffing and kitchen prep.
-- ============================================================================

-- 1. Using Basic Functions
SELECT 
    COUNT(order_id) AS total_orders,
    SUM(CASE WHEN HOUR(order_date) BETWEEN 12 AND 15 THEN 1 ELSE 0 END) AS lunch_peak_orders,
    SUM(CASE WHEN HOUR(order_date) BETWEEN 19 AND 23 THEN 1 ELSE 0 END) AS dinner_peak_orders,
    ROUND(AVG(TIMESTAMPDIFF(MINUTE, order_date, delivery_time)), 2) AS avg_fulfillment_mins,
    ROUND(SUM(CASE WHEN DAYOFWEEK(order_date) IN (1, 7) THEN total_amount - discount_applied ELSE 0 END), 2) AS weekend_net_revenue,
    ROUND(SUM(CASE WHEN DAYOFWEEK(order_date) NOT IN (1, 7) THEN total_amount - discount_applied ELSE 0 END), 2) AS weekday_net_revenue
FROM order_details
WHERE status = 'Delivered' AND delivery_time IS NOT NULL;

-- 2. Using Clauses (GROUP BY, LIMIT)
SELECT 
    DAYNAME(order_date) AS day_of_week,
    HOUR(order_date) AS order_hour,
    COUNT(order_id) AS total_orders,
    SUM(CASE WHEN status = 'Delivered' THEN 1 ELSE 0 END) AS delivered_orders,
    ROUND(SUM(total_amount - discount_applied), 2) AS net_revenue,
    ROUND(AVG(TIMESTAMPDIFF(MINUTE, order_date, delivery_time)), 2) AS avg_cycle_mins
FROM order_details
WHERE delivery_time IS NOT NULL
GROUP BY DAYNAME(order_date), HOUR(order_date)
HAVING COUNT(order_id) >= 3
ORDER BY net_revenue DESC, total_orders DESC
LIMIT 10;

-- 3. Using View, Derived Table, and Subqueries
CREATE OR REPLACE VIEW vw_day_hour_matrix AS
SELECT 
    DAYNAME(order_date) AS day_name,
    HOUR(order_date) AS order_hour,
    COUNT(order_id) AS total_orders,
    ROUND(SUM(total_amount - discount_applied), 2) AS net_revenue,
    ROUND(AVG(feedback_rating), 2) AS avg_rating
FROM order_details
WHERE status = 'Delivered'
GROUP BY DAYNAME(order_date), HOUR(order_date);

SELECT * FROM vw_day_hour_matrix;

SELECT 
    dt.day_name,
    dt.order_hour,
    dt.total_orders,
    dt.net_revenue,
    dt.avg_rating
FROM (
    SELECT * FROM vw_day_hour_matrix
) AS dt
WHERE dt.net_revenue > (
    SELECT AVG(sub.net_revenue)
    FROM vw_day_hour_matrix sub
    WHERE sub.day_name = dt.day_name
)
ORDER BY dt.day_name ASC, dt.net_revenue DESC;

-- 4. Using Stored Procedure and CTE
DELIMITER //
CREATE PROCEDURE sp_peak_shift_analysis(IN p_day_name VARCHAR(20), IN p_min_orders INT)
BEGIN
    WITH hourly_shift_cte AS (
        SELECT 
            HOUR(order_date) AS order_hour,
            CASE 
                WHEN HOUR(order_date) BETWEEN 6 AND 11 THEN 'Morning'
                WHEN HOUR(order_date) BETWEEN 12 AND 16 THEN 'Afternoon Peak'
                WHEN HOUR(order_date) BETWEEN 17 AND 22 THEN 'Evening Peak'
                ELSE 'Late Night'
            END AS shift_window,
            COUNT(order_id) AS total_orders,
            ROUND(SUM(total_amount - discount_applied), 2) AS net_revenue,
            ROUND(AVG(TIMESTAMPDIFF(MINUTE, order_date, delivery_time)), 2) AS avg_turnaround_mins
        FROM order_details
        WHERE DAYNAME(order_date) = p_day_name AND status = 'Delivered'
        GROUP BY HOUR(order_date), shift_window
    ),
    ranked_shift_cte AS (
        SELECT 
            *,
            DENSE_RANK() OVER (PARTITION BY shift_window ORDER BY net_revenue DESC) AS shift_rank,
            ROUND((net_revenue * 100.0) / SUM(net_revenue) OVER (), 2) AS day_revenue_share_pct
        FROM hourly_shift_cte
        WHERE total_orders >= p_min_orders
    )
    SELECT *
    FROM ranked_shift_cte
    ORDER BY net_revenue DESC;
END //
DELIMITER ;

CALL sp_peak_shift_analysis('Sunday', 2);


-- ============================================================================
-- QUESTION 10: How often do customers order from their preferred cuisine compared to exploring other cuisines?
-- Problem: Check how often customers order from restaurants matching their preferred_cuisine versus trying other cuisines across customers, order_details, and restaurant.
-- ============================================================================

-- 1. Using Basic Functions
SELECT 
    COUNT(o.order_id) AS total_completed_orders,
    SUM(CASE WHEN c.preferred_cuisine = r.cuisine_type THEN 1 ELSE 0 END) AS loyal_cuisine_orders,
    SUM(CASE WHEN c.preferred_cuisine <> r.cuisine_type THEN 1 ELSE 0 END) AS cross_cuisine_orders,
    ROUND((SUM(CASE WHEN c.preferred_cuisine = r.cuisine_type THEN 1 ELSE 0 END) * 100.0) / COUNT(o.order_id), 2) AS loyalty_rate_pct,
    ROUND(AVG(CASE WHEN c.preferred_cuisine = r.cuisine_type THEN o.feedback_rating END), 2) AS loyal_avg_feedback,
    ROUND(AVG(CASE WHEN c.preferred_cuisine <> r.cuisine_type THEN o.feedback_rating END), 2) AS cross_avg_feedback
FROM order_details o
JOIN customers c ON o.customer_id = c.customer_id
JOIN restaurant r ON o.restaurant_id = r.restaurant_id
WHERE o.status = 'Delivered';

-- 2. Using Clauses (GROUP BY, LIMIT)
SELECT 
    c.preferred_cuisine,
    r.cuisine_type AS ordered_cuisine,
    CASE WHEN c.preferred_cuisine = r.cuisine_type THEN 'Matched Preference' ELSE 'Explored Other' END AS behavior_type,
    COUNT(o.order_id) AS order_count,
    ROUND(SUM(o.total_amount - o.discount_applied), 2) AS net_revenue,
    ROUND(AVG(o.feedback_rating), 2) AS avg_rating
FROM order_details o
JOIN customers c ON o.customer_id = c.customer_id
JOIN restaurant r ON o.restaurant_id = r.restaurant_id
WHERE o.status = 'Delivered'
GROUP BY c.preferred_cuisine, r.cuisine_type, behavior_type
ORDER BY order_count DESC, net_revenue DESC
LIMIT 12;

-- 3. Using View, Derived Table, and Subqueries
CREATE OR REPLACE VIEW vw_customer_cuisine_affinity AS
SELECT 
    c.customer_id,
    c.name,
    c.is_premium,
    c.preferred_cuisine,
    COUNT(o.order_id) AS total_orders,
    SUM(CASE WHEN c.preferred_cuisine = r.cuisine_type THEN 1 ELSE 0 END) AS matched_orders,
    ROUND((SUM(CASE WHEN c.preferred_cuisine = r.cuisine_type THEN 1 ELSE 0 END) * 100.0) / NULLIF(COUNT(o.order_id), 0), 2) AS loyalty_pct,
    ROUND(SUM(o.total_amount - o.discount_applied), 2) AS total_net_spend
FROM customers c
JOIN order_details o ON c.customer_id = o.customer_id
JOIN restaurant r ON o.restaurant_id = r.restaurant_id
WHERE o.status = 'Delivered'
GROUP BY c.customer_id, c.name, c.is_premium, c.preferred_cuisine;

SELECT * FROM vw_customer_cuisine_affinity;

SELECT 
    ca.customer_id,
    ca.name,
    ca.preferred_cuisine,
    ca.matched_orders,
    ca.total_orders,
    ca.loyalty_pct,
    ca.total_net_spend
FROM (
    SELECT * FROM vw_customer_cuisine_affinity WHERE total_orders >= 2
) AS ca
WHERE ca.loyalty_pct > (
    SELECT AVG(loyalty_pct) FROM vw_customer_cuisine_affinity WHERE total_orders >= 2
)
ORDER BY ca.loyalty_pct DESC, ca.total_net_spend DESC;

-- 4. Using Stored Procedure and CTE
DELIMITER //
CREATE PROCEDURE sp_cuisine_crossover_matrix(IN p_preferred_cuisine VARCHAR(100))
BEGIN
    WITH cuisine_orders_cte AS (
        SELECT 
            c.is_premium,
            r.cuisine_type AS ordered_cuisine,
            COUNT(o.order_id) AS order_volume,
            ROUND(SUM(o.total_amount - o.discount_applied), 2) AS net_spend,
            ROUND(AVG(o.feedback_rating), 2) AS avg_rating
        FROM customers c
        JOIN order_details o ON c.customer_id = o.customer_id
        JOIN restaurant r ON o.restaurant_id = r.restaurant_id
        WHERE c.preferred_cuisine = p_preferred_cuisine AND o.status = 'Delivered'
        GROUP BY c.is_premium, r.cuisine_type
    ),
    ranked_crossover_cte AS (
        SELECT 
            CASE WHEN is_premium = TRUE THEN 'Premium' ELSE 'Standard' END AS tier,
            ordered_cuisine,
            order_volume,
            net_spend,
            avg_rating,
            ROUND((order_volume * 100.0) / SUM(order_volume) OVER (PARTITION BY is_premium), 2) AS tier_share_pct,
            RANK() OVER (PARTITION BY is_premium ORDER BY order_volume DESC) AS cuisine_rank
        FROM cuisine_orders_cte
    )
    SELECT *
    FROM ranked_crossover_cte
    ORDER BY tier DESC, cuisine_rank ASC;
END //
DELIMITER ;

CALL sp_cuisine_crossover_matrix('Chinese');


-- ============================================================================
-- QUESTION 11: What is the average delivery fee per kilometer across different vehicle types?
-- Problem: Evaluate delivery fee per kilometer (delivery_fee / distance) across vehicle_type and delivery_status in deliveries.
-- ============================================================================

-- 1. Using Basic Functions
SELECT 
    COUNT(delivery_id) AS delivered_trips,
    ROUND(SUM(distance), 2) AS total_km_covered,
    ROUND(SUM(delivery_fee), 2) AS total_fees_collected,
    ROUND(SUM(delivery_fee) / NULLIF(SUM(distance), 0), 2) AS weighted_fee_per_km,
    ROUND(MIN(delivery_fee / NULLIF(distance, 0)), 2) AS min_fee_per_km,
    ROUND(MAX(delivery_fee / NULLIF(distance, 0)), 2) AS max_fee_per_km,
    ROUND(STDDEV(delivery_fee / NULLIF(distance, 0)), 2) AS stddev_fee_per_km
FROM deliveries
WHERE delivery_status = 'Delivered' AND distance > 0;

-- 2. Using Clauses (GROUP BY, LIMIT)
SELECT 
    vehicle_type,
    CASE 
        WHEN distance <= 10 THEN 'Short (<=10 km)'
        WHEN distance <= 25 THEN 'Medium (10-25 km)'
        ELSE 'Long (>25 km)'
    END AS distance_band,
    COUNT(delivery_id) AS trip_count,
    ROUND(AVG(distance), 2) AS avg_distance,
    ROUND(AVG(delivery_fee), 2) AS avg_fee,
    ROUND(SUM(delivery_fee) / NULLIF(SUM(distance), 0), 2) AS weighted_rate_per_km
FROM deliveries
WHERE delivery_status = 'Delivered' AND distance > 0
GROUP BY vehicle_type, distance_band
ORDER BY weighted_rate_per_km DESC
LIMIT 12;

-- 3. Using View, Derived Table, and Subqueries
CREATE OR REPLACE VIEW vw_delivery_unit_economics AS
SELECT 
    d.delivery_id,
    d.order_id,
    dp.name AS partner_name,
    d.vehicle_type,
    d.distance,
    d.delivery_fee,
    o.total_amount AS order_value,
    ROUND(d.delivery_fee / NULLIF(d.distance, 0), 2) AS fee_per_km,
    ROUND((d.delivery_fee / NULLIF(o.total_amount, 0)) * 100, 2) AS fee_to_order_pct
FROM deliveries d
JOIN order_details o ON d.order_id = o.order_id
JOIN delivery_persons dp ON d.delivery_person_id = dp.delivery_person_id
WHERE d.delivery_status = 'Delivered' AND d.distance > 0;

SELECT * FROM vw_delivery_unit_economics;

SELECT 
    ue.delivery_id,
    ue.partner_name,
    ue.vehicle_type,
    ue.distance,
    ue.delivery_fee,
    ue.fee_per_km,
    ue.fee_to_order_pct
FROM (
    SELECT * FROM vw_delivery_unit_economics
) AS ue
WHERE ue.fee_per_km > (
    SELECT AVG(sub.fee_per_km)
    FROM vw_delivery_unit_economics sub
    WHERE sub.vehicle_type = ue.vehicle_type
)
ORDER BY ue.fee_per_km DESC
LIMIT 15;

-- 4. Using Stored Procedure and CTE
DELIMITER //
CREATE PROCEDURE sp_vehicle_economics_breakdown(IN p_min_distance DECIMAL(7,2))
BEGIN
    WITH trip_economics_cte AS (
        SELECT 
            d.vehicle_type,
            d.delivery_id,
            d.distance,
            d.delivery_fee,
            o.total_amount,
            ROUND(d.delivery_fee / NULLIF(d.distance, 0), 2) AS fee_per_km
        FROM deliveries d
        JOIN order_details o ON d.order_id = o.order_id
        WHERE d.delivery_status = 'Delivered' AND d.distance >= p_min_distance
    ),
    aggregated_vehicle_cte AS (
        SELECT 
            vehicle_type,
            COUNT(delivery_id) AS trips,
            ROUND(AVG(distance), 2) AS avg_km,
            ROUND(AVG(delivery_fee), 2) AS avg_fee,
            ROUND(SUM(delivery_fee) / NULLIF(SUM(distance), 0), 2) AS weighted_fee_per_km,
            ROUND(AVG(fee_per_km), 2) AS simple_avg_fee_per_km,
            RANK() OVER (ORDER BY (SUM(delivery_fee) / NULLIF(SUM(distance), 0)) DESC) AS profitability_rank
        FROM trip_economics_cte
        GROUP BY vehicle_type
    )
    SELECT *
    FROM aggregated_vehicle_cte
    ORDER BY profitability_rank ASC;
END //
DELIMITER ;

CALL sp_vehicle_economics_breakdown(5.00);


-- ============================================================================
-- QUESTION 12: How do order volume, ratings, and cancellation rates compare between active and inactive restaurants?
-- Problem: Compare order volume, cancellation rates, and customer feedback between active (is_active = TRUE) and inactive (is_active = FALSE) restaurants in restaurant and order_details.
-- ============================================================================

-- 1. Using Basic Functions
SELECT 
    SUM(CASE WHEN r.is_active = TRUE THEN 1 ELSE 0 END) AS active_order_records,
    SUM(CASE WHEN r.is_active = FALSE THEN 1 ELSE 0 END) AS inactive_order_records,
    ROUND((SUM(CASE WHEN r.is_active = TRUE AND o.status = 'Cancelled' THEN 1 ELSE 0 END) * 100.0) / 
          NULLIF(SUM(CASE WHEN r.is_active = TRUE THEN 1 ELSE 0 END), 0), 2) AS active_cancel_rate_pct,
    ROUND((SUM(CASE WHEN r.is_active = FALSE AND o.status = 'Cancelled' THEN 1 ELSE 0 END) * 100.0) / 
          NULLIF(SUM(CASE WHEN r.is_active = FALSE THEN 1 ELSE 0 END), 0), 2) AS inactive_cancel_rate_pct,
    ROUND(AVG(CASE WHEN r.is_active = TRUE THEN o.feedback_rating END), 2) AS active_avg_feedback,
    ROUND(AVG(CASE WHEN r.is_active = FALSE THEN o.feedback_rating END), 2) AS inactive_avg_feedback
FROM restaurant r
JOIN order_details o ON r.restaurant_id = o.restaurant_id;

-- 2. Using Clauses (GROUP BY, LIMIT)
SELECT 
    r.is_active,
    r.cuisine_type,
    COUNT(DISTINCT r.restaurant_id) AS restaurant_count,
    COUNT(o.order_id) AS total_orders,
    SUM(CASE WHEN o.status = 'Cancelled' THEN 1 ELSE 0 END) AS cancelled_orders,
    ROUND((SUM(CASE WHEN o.status = 'Cancelled' THEN 1 ELSE 0 END) * 100.0) / NULLIF(COUNT(o.order_id), 0), 2) AS cancel_pct,
    ROUND(SUM(CASE WHEN o.status = 'Delivered' THEN o.total_amount - o.discount_applied ELSE 0 END), 2) AS net_revenue
FROM restaurant r
JOIN order_details o ON r.restaurant_id = o.restaurant_id
GROUP BY r.is_active, r.cuisine_type
ORDER BY r.is_active DESC, cancel_pct DESC
LIMIT 10;

-- 3. Using View, Derived Table, and Subqueries
CREATE OR REPLACE VIEW vw_restaurant_health_audit AS
SELECT 
    r.restaurant_id,
    r.name,
    r.cuisine_type,
    r.is_active,
    r.rating AS listed_rating,
    COUNT(o.order_id) AS total_orders,
    SUM(CASE WHEN o.status = 'Delivered' THEN 1 ELSE 0 END) AS delivered_orders,
    SUM(CASE WHEN o.status = 'Cancelled' THEN 1 ELSE 0 END) AS cancelled_orders,
    ROUND((SUM(CASE WHEN o.status = 'Cancelled' THEN 1 ELSE 0 END) * 100.0) / NULLIF(COUNT(o.order_id), 0), 2) AS cancel_rate_pct,
    ROUND(AVG(o.feedback_rating), 2) AS actual_avg_feedback
FROM restaurant r
JOIN order_details o ON r.restaurant_id = o.restaurant_id
GROUP BY r.restaurant_id, r.name, r.cuisine_type, r.is_active, r.rating;

SELECT * FROM vw_restaurant_health_audit;

SELECT 
    ha.restaurant_id,
    ha.name,
    ha.cuisine_type,
    ha.is_active,
    ha.total_orders,
    ha.cancel_rate_pct,
    ha.listed_rating,
    ha.actual_avg_feedback
FROM (
    SELECT * FROM vw_restaurant_health_audit WHERE total_orders >= 5
) AS ha
WHERE ha.cancel_rate_pct > (
    SELECT AVG(sub.cancel_rate_pct)
    FROM vw_restaurant_health_audit sub
    WHERE sub.is_active = ha.is_active AND sub.total_orders >= 5
)
ORDER BY ha.is_active DESC, ha.cancel_rate_pct DESC;

-- 4. Using Stored Procedure and CTE
DELIMITER //
CREATE PROCEDURE sp_restaurant_churn_risk(IN p_is_active BOOLEAN, IN p_min_orders INT)
BEGIN
    WITH restaurant_metrics_cte AS (
        SELECT 
            r.restaurant_id,
            r.name,
            r.cuisine_type,
            r.rating,
            COUNT(o.order_id) AS total_orders,
            SUM(CASE WHEN o.status = 'Cancelled' THEN 1 ELSE 0 END) AS cancelled_orders,
            ROUND((SUM(CASE WHEN o.status = 'Cancelled' THEN 1 ELSE 0 END) * 100.0) / NULLIF(COUNT(o.order_id), 0), 2) AS cancel_rate_pct,
            ROUND(SUM(CASE WHEN o.status = 'Delivered' THEN o.total_amount - o.discount_applied ELSE 0 END), 2) AS net_revenue
        FROM restaurant r
        JOIN order_details o ON r.restaurant_id = o.restaurant_id
        WHERE r.is_active = p_is_active
        GROUP BY r.restaurant_id, r.name, r.cuisine_type, r.rating
    ),
    ranked_risk_cte AS (
        SELECT 
            *,
            DENSE_RANK() OVER (PARTITION BY cuisine_type ORDER BY cancel_rate_pct DESC, net_revenue ASC) AS risk_rank_in_cuisine
        FROM restaurant_metrics_cte
        WHERE total_orders >= p_min_orders
    )
    SELECT *
    FROM ranked_risk_cte
    ORDER BY cancel_rate_pct DESC, total_orders DESC
    LIMIT 15;
END //
DELIMITER ;

CALL sp_restaurant_churn_risk(TRUE, 5);


-- ============================================================================
-- QUESTION 13: What is the lifetime order volume and net revenue generated by each customer signup year cohort?
-- Problem: Group customers by YEAR(signup_date) in customers and measure their lifetime order count and average spend in order_details.
-- ============================================================================

-- 1. Using Basic Functions
SELECT 
    COUNT(DISTINCT c.customer_id) AS total_customers,
    COUNT(DISTINCT CASE WHEN o.order_id IS NOT NULL THEN c.customer_id END) AS active_ordering_customers,
    ROUND(AVG(DATEDIFF(o.order_date, c.signup_date)), 1) AS avg_days_since_signup_to_order,
    ROUND(SUM(CASE WHEN o.status = 'Delivered' THEN o.total_amount - o.discount_applied ELSE 0 END), 2) AS total_platform_ltv
FROM customers c
LEFT JOIN order_details o ON c.customer_id = o.customer_id AND o.order_date >= c.signup_date;

-- 2. Using Clauses (GROUP BY, LIMIT)
SELECT 
    YEAR(c.signup_date) AS signup_year,
    c.is_premium,
    COUNT(DISTINCT c.customer_id) AS cohort_size,
    COUNT(o.order_id) AS delivered_orders,
    ROUND(SUM(o.total_amount - o.discount_applied), 2) AS cohort_net_revenue,
    ROUND(SUM(o.total_amount - o.discount_applied) / NULLIF(COUNT(DISTINCT c.customer_id), 0), 2) AS avg_ltv_per_customer
FROM customers c
LEFT JOIN order_details o ON c.customer_id = o.customer_id AND o.status = 'Delivered'
GROUP BY YEAR(c.signup_date), c.is_premium
ORDER BY signup_year ASC, c.is_premium DESC
LIMIT 12;

-- 3. Using View, Derived Table, and Subqueries
CREATE OR REPLACE VIEW vw_customer_cohort_ltv AS
SELECT 
    YEAR(c.signup_date) AS signup_year,
    c.customer_id,
    c.name,
    c.is_premium,
    COUNT(o.order_id) AS delivered_orders,
    ROUND(COALESCE(SUM(o.total_amount - o.discount_applied), 0), 2) AS net_ltv
FROM customers c
LEFT JOIN order_details o ON c.customer_id = o.customer_id AND o.status = 'Delivered'
GROUP BY YEAR(c.signup_date), c.customer_id, c.name, c.is_premium;

SELECT * FROM vw_customer_cohort_ltv;

SELECT 
    cl.signup_year,
    cl.customer_id,
    cl.name,
    cl.is_premium,
    cl.delivered_orders,
    cl.net_ltv
FROM (
    SELECT * FROM vw_customer_cohort_ltv WHERE delivered_orders > 0
) AS cl
WHERE cl.net_ltv > (
    SELECT AVG(sub.net_ltv)
    FROM vw_customer_cohort_ltv sub
    WHERE sub.signup_year = cl.signup_year AND sub.delivered_orders > 0
)
ORDER BY cl.signup_year ASC, cl.net_ltv DESC;

-- 4. Using Stored Procedure and CTE
DELIMITER //
CREATE PROCEDURE sp_cohort_ltv_segmentation(IN p_signup_year INT)
BEGIN
    WITH user_ltv_cte AS (
        SELECT 
            c.customer_id,
            c.name,
            c.is_premium,
            c.preferred_cuisine,
            COUNT(o.order_id) AS delivered_orders,
            ROUND(COALESCE(SUM(o.total_amount - o.discount_applied), 0), 2) AS net_ltv
        FROM customers c
        LEFT JOIN order_details o ON c.customer_id = o.customer_id AND o.status = 'Delivered'
        WHERE YEAR(c.signup_date) = p_signup_year
        GROUP BY c.customer_id, c.name, c.is_premium, c.preferred_cuisine
    ),
    segmented_cte AS (
        SELECT 
            *,
            NTILE(4) OVER (ORDER BY net_ltv DESC) AS spend_quartile,
            ROUND((net_ltv * 100.0) / NULLIF(SUM(net_ltv) OVER (), 0), 2) AS cohort_revenue_share_pct
        FROM user_ltv_cte
    )
    SELECT *
    FROM segmented_cte
    ORDER BY net_ltv DESC
    LIMIT 15;
END //
DELIMITER ;

CALL sp_cohort_ltv_segmentation(2023);


-- ============================================================================
-- QUESTION 14: Which deliveries were completed using a different vehicle type than the delivery partner's registered vehicle?
-- Problem: Identify deliveries where the vehicle recorded on the trip (deliveries.vehicle_type) differs from the delivery partner's registered vehicle (delivery_persons.vehicle_type).
-- ============================================================================

-- 1. Using Basic Functions
SELECT 
    COUNT(d.delivery_id) AS total_trips,
    SUM(CASE WHEN d.vehicle_type <> dp.vehicle_type THEN 1 ELSE 0 END) AS mismatch_trips,
    ROUND((SUM(CASE WHEN d.vehicle_type <> dp.vehicle_type THEN 1 ELSE 0 END) * 100.0) / COUNT(d.delivery_id), 2) AS mismatch_rate_pct,
    ROUND(AVG(CASE WHEN d.vehicle_type = dp.vehicle_type THEN d.delivery_time - d.estimated_time END), 2) AS matched_avg_delay_mins,
    ROUND(AVG(CASE WHEN d.vehicle_type <> dp.vehicle_type THEN d.delivery_time - d.estimated_time END), 2) AS mismatched_avg_delay_mins
FROM deliveries d
JOIN delivery_persons dp ON d.delivery_person_id = dp.delivery_person_id
WHERE d.delivery_status = 'Delivered';

-- 2. Using Clauses (GROUP BY, LIMIT)
SELECT 
    dp.vehicle_type AS registered_vehicle,
    d.vehicle_type AS trip_vehicle,
    COUNT(d.delivery_id) AS mismatch_count,
    ROUND(AVG(d.distance), 2) AS avg_distance_km,
    ROUND(AVG(d.delivery_time - d.estimated_time), 2) AS avg_sla_variance_mins,
    ROUND(SUM(d.delivery_fee), 2) AS total_fees_involved
FROM deliveries d
JOIN delivery_persons dp ON d.delivery_person_id = dp.delivery_person_id
WHERE d.vehicle_type <> dp.vehicle_type AND d.delivery_status = 'Delivered'
GROUP BY dp.vehicle_type, d.vehicle_type
ORDER BY mismatch_count DESC, total_fees_involved DESC
LIMIT 10;

-- 3. Using View, Derived Table, and Subqueries
CREATE OR REPLACE VIEW vw_fleet_compliance_audit AS
SELECT 
    d.delivery_id,
    d.order_id,
    dp.delivery_person_id,
    dp.name AS partner_name,
    dp.average_rating AS partner_rating,
    dp.vehicle_type AS registered_vehicle,
    d.vehicle_type AS trip_vehicle,
    d.distance,
    d.delivery_fee,
    (d.delivery_time - d.estimated_time) AS delay_mins
FROM deliveries d
JOIN delivery_persons dp ON d.delivery_person_id = dp.delivery_person_id
WHERE d.vehicle_type <> dp.vehicle_type AND d.delivery_status = 'Delivered';

SELECT * FROM vw_fleet_compliance_audit;

SELECT 
    fca.delivery_id,
    fca.partner_name,
    fca.registered_vehicle,
    fca.trip_vehicle,
    fca.distance,
    fca.delivery_fee,
    fca.delay_mins
FROM (
    SELECT * FROM vw_fleet_compliance_audit WHERE delay_mins > 0
) AS fca
WHERE fca.delivery_fee > (
    SELECT AVG(sub.delivery_fee)
    FROM vw_fleet_compliance_audit sub
    WHERE sub.registered_vehicle = fca.registered_vehicle
)
ORDER BY fca.delay_mins DESC, fca.delivery_fee DESC
LIMIT 15;

-- 4. Using Stored Procedure and CTE
DELIMITER //
CREATE PROCEDURE sp_partner_fleet_compliance(IN p_registered_vehicle VARCHAR(50))
BEGIN
    WITH partner_trips_cte AS (
        SELECT 
            dp.delivery_person_id,
            dp.name,
            dp.vehicle_type AS registered_vehicle,
            COUNT(d.delivery_id) AS total_delivered_trips,
            SUM(CASE WHEN d.vehicle_type <> dp.vehicle_type THEN 1 ELSE 0 END) AS mismatch_trips,
            ROUND(SUM(CASE WHEN d.vehicle_type <> dp.vehicle_type THEN d.delivery_fee ELSE 0 END), 2) AS mismatch_fees
        FROM delivery_persons dp
        JOIN deliveries d ON dp.delivery_person_id = d.delivery_person_id
        WHERE dp.vehicle_type = p_registered_vehicle AND d.delivery_status = 'Delivered'
        GROUP BY dp.delivery_person_id, dp.name, dp.vehicle_type
    ),
    compliance_score_cte AS (
        SELECT 
            *,
            ROUND((mismatch_trips * 100.0) / NULLIF(total_delivered_trips, 0), 2) AS mismatch_pct,
            DENSE_RANK() OVER (ORDER BY mismatch_trips DESC, mismatch_fees DESC) AS audit_priority_rank
        FROM partner_trips_cte
        WHERE mismatch_trips > 0
    )
    SELECT *
    FROM compliance_score_cte
    ORDER BY audit_priority_rank ASC
    LIMIT 15;
END //
DELIMITER ;

CALL sp_partner_fleet_compliance('Scooter');


-- ============================================================================
-- QUESTION 15: How does active restaurant density compare against local net sales across Chennai neighborhoods?
-- Problem: Extract the Chennai neighborhood/area from location across customers and restaurant to compare local customer demand against restaurant supply.
-- ============================================================================

-- 1. Using Basic Functions
SELECT 
    COUNT(DISTINCT TRIM(SUBSTRING_INDEX(SUBSTRING_INDEX(location, ',', 2), ',', -1))) AS distinct_areas,
    COUNT(restaurant_id) AS total_restaurants,
    SUM(CASE WHEN is_active = TRUE THEN 1 ELSE 0 END) AS active_restaurants,
    ROUND(AVG(CASE WHEN is_active = TRUE THEN rating END), 2) AS active_avg_rating,
    ROUND(AVG(CASE WHEN is_active = TRUE THEN average_delivery_time END), 2) AS active_avg_prep_mins
FROM restaurant;

-- 2. Using Clauses (GROUP BY, LIMIT)
SELECT 
    TRIM(SUBSTRING_INDEX(SUBSTRING_INDEX(r.location, ',', 2), ',', -1)) AS neighborhood,
    COUNT(DISTINCT r.restaurant_id) AS total_restaurants,
    SUM(CASE WHEN r.is_active = TRUE THEN 1 ELSE 0 END) AS active_restaurants,
    COUNT(o.order_id) AS delivered_orders,
    ROUND(SUM(o.total_amount - o.discount_applied), 2) AS area_net_revenue,
    ROUND(SUM(o.total_amount - o.discount_applied) / NULLIF(COUNT(DISTINCT r.restaurant_id), 0), 2) AS revenue_per_restaurant
FROM restaurant r
LEFT JOIN order_details o ON r.restaurant_id = o.restaurant_id AND o.status = 'Delivered'
GROUP BY neighborhood
ORDER BY area_net_revenue DESC
LIMIT 10;

-- 3. Using View, Derived Table, and Subqueries
CREATE OR REPLACE VIEW vw_neighborhood_supply_demand AS
SELECT 
    TRIM(SUBSTRING_INDEX(SUBSTRING_INDEX(r.location, ',', 2), ',', -1)) AS neighborhood,
    COUNT(DISTINCT r.restaurant_id) AS active_restaurants,
    COUNT(o.order_id) AS total_delivered_orders,
    ROUND(COALESCE(SUM(o.total_amount - o.discount_applied), 0), 2) AS net_sales,
    ROUND(COALESCE(SUM(o.total_amount - o.discount_applied), 0) / NULLIF(COUNT(DISTINCT r.restaurant_id), 0), 2) AS sales_per_restaurant
FROM restaurant r
LEFT JOIN order_details o ON r.restaurant_id = o.restaurant_id AND o.status = 'Delivered'
WHERE r.is_active = TRUE
GROUP BY neighborhood;

SELECT * FROM vw_neighborhood_supply_demand;

SELECT 
    sd.neighborhood,
    sd.active_restaurants,
    sd.total_delivered_orders,
    sd.net_sales,
    sd.sales_per_restaurant,
    (
        SELECT COUNT(DISTINCT c.customer_id)
        FROM customers c
        WHERE TRIM(SUBSTRING_INDEX(SUBSTRING_INDEX(c.location, ',', 2), ',', -1)) = sd.neighborhood
    ) AS local_customer_base
FROM (
    SELECT * FROM vw_neighborhood_supply_demand
) AS sd
WHERE sd.sales_per_restaurant > (
    SELECT AVG(sales_per_restaurant) FROM vw_neighborhood_supply_demand
)
ORDER BY sd.sales_per_restaurant DESC;

-- 4. Using Stored Procedure and CTE
DELIMITER //
CREATE PROCEDURE sp_neighborhood_cuisine_dominance(IN p_neighborhood VARCHAR(100))
BEGIN
    WITH local_restaurants_cte AS (
        SELECT 
            r.restaurant_id,
            r.name AS restaurant_name,
            r.cuisine_type,
            r.rating,
            COUNT(o.order_id) AS delivered_orders,
            ROUND(COALESCE(SUM(o.total_amount - o.discount_applied), 0), 2) AS net_revenue
        FROM restaurant r
        LEFT JOIN order_details o ON r.restaurant_id = o.restaurant_id AND o.status = 'Delivered'
        WHERE TRIM(SUBSTRING_INDEX(SUBSTRING_INDEX(r.location, ',', 2), ',', -1)) = p_neighborhood
          AND r.is_active = TRUE
        GROUP BY r.restaurant_id, r.name, r.cuisine_type, r.rating
    ),
    ranked_local_cte AS (
        SELECT 
            *,
            DENSE_RANK() OVER (PARTITION BY cuisine_type ORDER BY net_revenue DESC) AS rank_in_cuisine,
            ROUND((net_revenue * 100.0) / NULLIF(SUM(net_revenue) OVER (), 0), 2) AS neighborhood_revenue_share_pct
        FROM local_restaurants_cte
    )
    SELECT *
    FROM ranked_local_cte
    ORDER BY net_revenue DESC, delivered_orders DESC
    LIMIT 15;
END //
DELIMITER ;

CALL sp_neighborhood_cuisine_dominance('T. Nagar');

-- Q1: Customer spending & top spenders

-- Q2: Cuisine sales & restaurant ratings

-- Q3: On-time vs. delayed deliveries

-- Q4: Top delivery partners & fees

-- Q5: Payment modes & discounts

-- Q6: Premium vs. Standard users

-- Q7: Monthly orders & net revenue

-- Q8: 5-table status mismatch audit

-- Q9: Peak hours & busiest days

-- Q10: Preferred vs. ordered cuisine

-- Q11: Delivery fee per kilometer

-- Q12: Active vs. inactive restaurants

-- Q13: Customer signup year cohorts

-- Q14: Vehicle mismatch audit

-- Q15: Area restaurant density & sales