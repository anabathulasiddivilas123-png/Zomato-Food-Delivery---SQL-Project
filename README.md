
# 🍔 Zomato Food Delivery - SQL Project

MySQL | 5 Tables | 1500 Orders | 15 Complex Queries| MySQL, JOIN, CTE, VIEW, Stored Procedure, DENSE_RANK | ER Diagram + Insights

## 📌 About This Project
This project analyzes 【Zomato Food Delivery - SQL Project】 food delivery data using MySQL. It finds which cuisine sells most, which partners earn most, which orders have problems, and which areas give most sales.

## 📊 ER Diagram
![ER Diagram](er%20daigram%20%28unique%20project%29.png)

## 📁 Files In This Repo
- MY SQL( UNIQUE PROJECT).sql - Full SQL file, all tables + 15 questions
- er daigram (unique project).png - ER Diagram
- customers (2).csv - Customer data
- restaurants (1).csv - Restaurant data
- orders (2).csv - Order details data
- deliveries (1).csv - Delivery data
- delivery_persons (2).csv - Delivery partner data

## 🗃️ Tables
1. customers - customer_id, name, email, phone, location, signup_date, is_premium, preferred_cuisine, total_orders, average_rating
2. restaurant - restaurant_id, name, cuisine_type, location, owner_name, average_delivery_time, contact_number, rating, total_orders, is_active
3. order_details - order_id, customer_id, restaurant_id, order_date, delivery_time, status, total_amount, payment_mode, discount_applied, feedback_rating
4. deliveries - delivery_id, order_id, delivery_person_id, delivery_status, distance, delivery_time, estimated_time, delivery_fee, vehicle_type
5. delivery_persons - delivery_person_id, name, contact_number, vehicle_type, total_deliveries, average_rating, location

## 🔗 How Tables Are Connected
- customers.customer_id -> order_details.customer_id
- restaurant.restaurant_id -> order_details.restaurant_id
- order_details.order_id -> deliveries.order_id
- delivery_persons.delivery_person_id -> deliveries.delivery_person_id

## ▶️ How To Run This Project
1. Open MySQL Workbench
2. Create a new database: CREATE DATABASE zomato_project; USE zomato_project;
3. Open file MY SQL( UNIQUE PROJECT).sql
4. Run the full file - it creates all tables
5. Import all 5 CSV files into their tables
6. Run any question from Q1 to Q15

## ❓ Questions Covered - 15 Questions
Each question has 4 levels: 1. Basic Functions 2. Clauses - GROUP BY, ORDER BY, LIMIT 3. VIEW + Subquery 4. Stored Procedure + CTE
- Q1: Customer spending & top spenders
- Q2: Cuisine sales & restaurant ratings
- Q3: On-time vs delayed deliveries
- Q4: Top delivery partners & fees
- Q5: Payment modes & discounts
- Q6: Premium vs Standard users
- Q7: Monthly orders & net revenue
- Q8: 5-table status mismatch audit
- Q9: Peak hours & busiest days
- Q10: Preferred vs ordered cuisine
- Q11: Delivery fee per kilometer
- Q12: Active vs inactive restaurants
- Q13: Customer signup year cohorts
- Q14: Vehicle mismatch audit
- Q15: Area restaurant density & sales

## 💡 Key Insights
- Continental is the top cuisine with sales 2,69,939
- 1151 out of 1500 orders have status mismatch
- 327 delivered trips used a different vehicle than registered
- Anna Nagar is the top area with net revenue 1,62,957
- Premium customers are NOT spending more than Standard customers
- Midnight hour 0 is the peak ordering hour

## 🛠️ Tech Used
- MySQL
- SQL - JOIN, GROUP BY, CTE, VIEW, Subquery
- Stored Procedure, DENSE_RANK, Window Function
- CSV Data

## 🎓 What I Learned
- How to design a real database
- How to clean and check data
- How to find business problems from data
- How to write complex queries step by step

## ⭐ Support
If this project helped you, give a ⭐ star.
