create database amazon_analysis;

use amazon_analysis;

create table samples(id int);

select * from samples;

create schema amazon_brazil;

create table customers (customer_id varchar primary key, 
	customer_unique_id varchar, customer_zip_code_prefix int)
	;

create table orders (order_id varchar primary key, customer_id varchar,
	order_status varchar, order_purchase_timestamp timestamp, order_approved_at datetime2,
	order_delivered_carrier_date datetime2, order_delivered_customer_date datetime2, 
	order_estimated_delivery_date datetime2
	);

create table payments (order_id varchar , payment_sequential int, payment_type varchar,
	payment_installments int, payment_value int);

create table sellers (seller_id varchar primary key, seller_zip_code_prefix int, seller_city varchar,
	seller_state varchar);

create table orer_items (order_id varchar, order_item_id int, product_id varchar,
	seller_id varchar, shipping_limit_date timestamp, price int, freight_value int)
	;

create table products (product_id varchar primary key, product_category_name varchar,
	product_name_length int, product_description_length int, product_photos_qty int,
	product_weight_g int, product_length_cm int, product_height_cm int, product_width_cm int
	);

alter table orer_items rename to order_items;

sp_rename 'orer_items', 'order_items';

show tables;

select * from Customer;

drop table customers;

drop table order_items;

drop table orders;

drop table payments;

drop table products;

drop table sellers;

select * from Customer;

select * from customers;

select * from payments;

--- Q1. To simplify its financial reports, Amazon India needs 
---to standardize payment values. Round the average 
---payment values to integer (no decimal) for each payment type 
---and display the results sorted in ascending order.
use amazon_analysis;

select * from payments;

select payment_type, round(AVG(payment_value),0) as rounded_avg_payment
from payments
group by payment_type
having round(AVG(payment_value),0) > 0
order by rounded_avg_payment asc
;

select * from payments;
select * from orders;

---Q2. To refine its payment strategy, Amazon India wants to know the 
---distribution of orders by payment type. Calculate the percentage
---of total orders for each payment type, rounded to one decimal place,
---and display them in descending order

select payment_type, count(distinct order_id)*100 / sum(count(*)) over()  as percentage_orders
from payments
group by payment_type
order by percentage_orders desc;

select * from products
where product_category_name like '%smart%';

select * from order_items;

---Amazon India seeks to create targeted promotions for products within specific price ranges.
---Identify all products priced between 100 and 500 BRL that contain the word 'Smart' in their name.
---Display these products, sorted by price in descending order.

select distinct p.product_id, o.price
from products p
join order_items o
on p.product_id = o.product_id
where (p.product_category_name like '%smart%') and (o.price between 100 and 500)
order by o.price desc
;

select * from orders;

---Q. To identify seasonal sales patterns, Amazon India needs to focus on the most 
---successful months. Determine the top 3 months with the highest total sales value, 
---rounded to the nearest integer.

select top 3 month(o.order_purchase_timestamp) as monthh , round(sum(oi.price),0) as total_sales
from orders o
join order_items oi
on o.order_id = oi.order_id
group by month(o.order_purchase_timestamp)
order by total_sales desc
;

---5. Amazon India is interested in product categories with significant price variations. 
---Find categories where the difference between the maximum and minimum product prices is 
---greater than 500 BRL

select p.product_category_name, max(o.price)-min(o.price) as price_difference
from products p
join order_items o
on p.product_id = o.product_id
group by p.product_category_name
having max(o.price)-min(o.price) > 500
;

---6. To enhance the customer experience, Amazon India wants to find which payment 
---types have the most consistent transaction amounts. Identify the payment types with
---the least variance in transaction amounts, sorting by the smallest standard deviation first

select count(*) from payments where payment_type = 'not_defined';

select payment_type, STDEV(payment_value) as std_deviation
from payments
group by payment_type
order by std_deviation
;

---7. Amazon India wants to identify products that may have incomplete
---name in order to fix it from their end. Retrieve the list of products
---where the product category name is missing or contains only a single character.

select product_id, product_category_name
from products
where (product_category_name is null) or (len(product_category_name) = 1)
;

---ANALYSIS 2

---Amazon India wants to understand which payment types are most popular across different
---order value segments (e.g., low, medium, high). Segment order values into three ranges: 
---orders less than 200 BRL, between 200 and 1000 BRL, and over 1000 BRL. Calculate the count
---of each payment type within these ranges and display the results in descending order of count

select 
case
when o.price < 200 then 'low'
when o.price between 200 and 1000 then 'medium'
else 'high' 
end as order_value_segment, p.payment_type, count(p.payment_type) as count
from payments p
join order_items o
on p.order_id = o.order_id
group by p.payment_type, 
case
when o.price < 200 then 'low'
when o.price between 200 and 1000 then 'medium'
else 'high' 
end
order by count(p.payment_type) desc
;

---2. Amazon India wants to analyse the price range and average price for 
---each product category. Calculate the minimum, maximum, and average price for
---each category, and list them in descending order by the average price.

select p.product_category_name, min(o.price) as min_price, max(o.price) as max_price, avg(o.price) as avg_price
from products p
join order_items o
on p.product_id = o.product_id
group by p.product_category_name
order by avg(o.price) desc
;

---3. Amazon India wants to identify the customers who have placed multiple orders over time. Find
---all customers with more than one order, and display their customer unique IDs along with the total 
---number of orders they have placed.

select c.customer_unique_id, count(*) as total_orders
from Customer c
join orders o
on c.customer_id = o.customer_id
group by c.customer_unique_id
having count(order_id) > 1
;

--- 4.Amazon India wants to categorize customers into different types ('New – order qty. = 1' ;
---'Returning' –order qty. 2 to 4;  'Loyal' – order qty. >4) based on their purchase history. Use 
---a temporary table to define these categories and join it with the customers table to update and
---display the customer types.

use amazon_analysis;

select 
case 
when count(*) = 1 then 'new'
when count(*) between 2 and 4 then 'returning'
when count(*) > 4 then 'loyal'
end as category_type, c.customer_unique_id
into #cat_customer1
from Customer c
join orders o
on c.customer_id = o.customer_id
group by c.customer_unique_id
;

select * from #cat_customer1;

select * from Customer;

alter table Customer
add category_type varchar(50);

alter table #cat_customer
drop column category_type;

update c
set c.category_type = c1.category_type
from Customer c
join #cat_customer1 c1
on c.customer_unique_id = c1.customer_unique_id
;

select * from Customer;
sp_help 'Customer';

---5. Amazon India wants to know which product categories generate the most revenue. Use joins 
---between the tables to calculate the total revenue for each product category. Display the top 5 categories.

select top 5 p.product_category_name, sum(o.price) as total_revenue
from products p
join order_items o
on p.product_id = o.product_id
group by p.product_category_name
;

---ANALYSIS III

---1. The marketing team wants to compare the total sales between different seasons. Use a subquery
---to calculate total sales for each season (Spring, Summer, Autumn, Winter) based on order purchase 
---dates, and display the results. Spring is in the months of March, April and May. Summer is from 
---June to August and Autumn is between September and November and rest months are Winter

select
case when month(order_purchase_timestamp) between 3 and 5 then 'spring'
when month(order_purchase_timestamp) between 6 and 8 then 'summer'
when month(order_purchase_timestamp) between 9 and 11 then 'autumn'
else 'winter'
end as season, round(sum(p.payment_value), 2) as total_sales
from orders o
join payments p
on o.order_id = p.order_id
group by
case when month(order_purchase_timestamp) between 3 and 5 then 'spring'
when month(order_purchase_timestamp) between 6 and 8 then 'summer'
when month(order_purchase_timestamp) between 9 and 11 then 'autumn'
else 'winter'
end

select season, round(sum(payment_value), 2) as total_sales
from (
select p.payment_value,
case when month(order_purchase_timestamp) between 3 and 5 then 'spring'
when month(order_purchase_timestamp) between 6 and 8 then 'summer'
when month(order_purchase_timestamp) between 9 and 11 then 'autumn'
else 'winter'
end as season
from orders o
join payments p
on o.order_id = p.order_id
) as pay_val
group by season
;

---2. The inventory team is interested in identifying products that have sales volumes 
---above the overall average. Write a query that uses a subquery to filter products with a 
--total quantity sold above the average quantity.

select p.product_id, 
from products p
join order_items o
on p.product_id = o.product_id
where o.price > (select avg(price) from order_items)
;

select avg(count(*))
from order_items
group by product_id
;

select order_item_id from order_items;

---3. To understand seasonal sales patterns, the finance team is analysing the monthly
--revenue trends over the past year (year 2018). Run a query to calculate total revenue 
--generated each month and identify periods of peak and low sales. Export the data to Excel
--and create a graph to visually represent revenue changes across the months

select month(order_purchase_timestamp) as month, round(sum(payment_value),2) as total_revenue
from orders o
join payments p
on o.order_id = p.order_id
where year(order_purchase_timestamp) = 2018
group by month(order_purchase_timestamp)
order by total_revenue
;

--4. A loyalty program is being designed  for Amazon India. Create a segmentation based on purchase
--frequency: ‘Occasional’ for customers with 1-2 orders, ‘Regular’ for 3-5 orders, and ‘Loyal’ for more
--than 5 orders. Use a CTE to classify customers and their count and generate a chart in Excel to show the proportion 
--of each segment.

select * from orders
with cte_category as (
select customer_id,
case when count(order_id) between 1 and 2 then 'occasional'
when count(order_id) between 3 and 5 then 'regular'
else 'loyal'
end as class_customer
from orders
group by customer_id

)
select class_customer, count(1) as total
from cte_category
group by class_customer
;

--Q5. Amazon wants to identify high-value customers to target for an exclusive rewards program. 
--You are required to rank customers based on their average order value (avg_order_value) to find
--the top 20 customers

select top 20 o.customer_id, avg(oi.price) as avg_order_value, 
rank() over(order by avg(oi.price) desc) as customer_rank
from orders o
join order_items oi
on o.order_id = oi.order_id
group by o.customer_id


select * from orders


--with cte
with cte_rank as (
select o.customer_id, avg(oi.price) as avg_order_value, 
rank() over(order by avg(oi.price) desc) as customer_rank
from orders o
join order_items oi
on o.order_id = oi.order_id
group by o.customer_id 
)
select *
from cte_rank
where customer_rank <= 20
order by customer_rank
;

--Q.6 Amazon wants to analyze sales growth trends for its key products over their lifecycle. Calculate 
--monthly cumulative sales for each product from the date of its first sale. Use a recursive CTE to compute
--the cumulative sales (total_sales) for each product month by month.

select product_id, month(order_timestamp), 
sum(payment_value) over(order by month(order_timestamp))as cumulative_sum
from products

with records as (
select distinct p.product_id as pid, month(o.order_purchase_timestamp) as month_of_order, oi.price as price
from products p
join order_items oi 
on p.product_id = oi.product_id
join orders o
on oi.order_id = o.order_id
)
select *,
sum(price) over(partition by pid order by month_of_order rows unbounded preceding) as cumulative_sum
from records

--Q7 To understand how different payment methods affect monthly sales growth, Amazon wants to compute
--the total sales for each payment method and calculate the month-over-month growth rate for the past 
--year (year 2018). Write query to first calculate total monthly sales for each payment method, then compute
--the percentage change from the previous month

with total_monthly_sales as (
select p.payment_type, month(o.order_purchase_timestamp) as month_of_order, round(sum(p.payment_value),2) as total_sales
from payments p
join orders o
on p.order_id = o.order_id
group by p.payment_type, month(o.order_purchase_timestamp)
)
, previous_value as (
select *, lag(total_sales) over(partition by payment_type order by month_of_order) as prev_val
from total_monthly_sales
)
select *,
CASE 
        WHEN prev_val = 0 THEN null
        ELSE ISNULL(((total_sales - prev_val) / prev_val) * 100, 0)
    END AS PercentageChange
from previous_value

