-- Retrieve the data

Select * from dataco

/*
2.  Total revenue.
    Total profit.
    Total number of unique orders.
    Total quantity of products sold.
    Total number of unique customers. */

SELECT 
    ROUND(SUM("Sales")::NUMERIC, 2) AS total_revenue,
    ROUND(SUM("Benefit per order")::NUMERIC, 2) AS total_profit,
    COUNT(DISTINCT "Order Id") AS unique_orders,
    SUM("Order Item Quantity") AS total_quantity_sold,
    COUNT(DISTINCT "Customer Id") AS unique_customers
FROM dataco;


/* 
3.  Calculate the Average Order Value (AOV).
    Calculate the average profit generated per order.
    Calculate the average quantity of products per order. */

With order_totals AS (
	Select
		"Order Id",
		Sum("Sales") as total_order_value,
		Sum("Benefit per order") as total_profit,
		sum("Order Item Quantity") as total_quantity
	From dataco
	group by "Order Id"
)
Select
	round(avg(total_order_value)::numeric,2) as average_order_value,
	round(avg(total_profit)::numeric,2) as average_profit_per_order,
	round(avg(total_quantity)::numeric,2) as average_quantity_per_order
	from order_totals

-- 4 Porfit Margin Analysis
/* Calculate the overall profit margin percentage.
Calculate the average discount percentage offered.
Calculate the total discount amount. */

Select
	round(((sum("Benefit per order")/sum("Sales"))*100)::numeric,2) as profit_margin_perentage,
	round((avg("Order Item Discount Rate")*100)::numeric,2) as average_discount_percentage,
	round(sum("Order Item Discount")::numeric,2) as total_discount_amount
From dataco

-- 5. Customer & Order Performance
/* Find the top 10 customers based on total revenue.
Display their customer ID.
Calculate their total revenue.
Calculate their total profit.
Calculate their total number of unique orders.
Calculate their average order value. */

Select 
	"Customer Id",
	round((Sum("Sales")::numeric),2) as total_revenue,
	round((Sum("Order Profit Per Order")::numeric),2) as total_profit,
	Count(Distinct "Order Id") as total_unique_orders,
	round((Sum("Sales") / Count(Distinct "Order Id"))::numeric,2) as avg_order_value
from dataco 
group by "Customer Id"
order by total_revenue  desc
LIMIT 10

-- 6. Monthly Sales and Profit Analysis
/* Calculate monthly total revenue.
Calculate monthly total profit.
Calculate the number of unique orders per month.
Calculate monthly profit margin percentage.
Display results in chronological order. */

Select
	Date_Trunc('month',TO_timestamp("order date (DateOrders)",'MM/DD/YYYY HH24:MI')) as order_month,
	round(SUM("Sales")::numeric,2) as monthly_total_revenue,
	round(sum("Order Profit Per Order")::numeric,2) as monthly_total_profit,
	count(Distinct "Order Id") as unique_orders,
	round(((sum("Order Profit Per Order") / Nullif(sum("Sales"),0))*100)::numeric,2) as profit_margin_percentage
from dataco
group by 1 
order by order_month asc

-- 7. Month-over-Month Revenue Growth
/* Calculate total monthly revenue.
Display the previous month's revenue.
Calculate the absolute change in revenue.
Calculate month-over-month revenue growth percentage.
Identify months where revenue declined. */

WITH monthly_sales AS (
    SELECT 
        DATE_TRUNC('month', TO_TIMESTAMP("order date (DateOrders)", 'MM/DD/YYYY HH24:MI')) AS order_month,
        SUM("Sales") AS total_revenue
    FROM dataco
    GROUP BY 1
)
SELECT 
    order_month,
    ROUND(total_revenue::numeric, 2) AS monthly_total_revenue,
    ROUND(LAG(total_revenue) OVER (ORDER BY order_month ASC)::numeric, 2) AS previous_month_revenue,
    ROUND((total_revenue - LAG(total_revenue) OVER (ORDER BY order_month ASC))::numeric, 2) AS absolute_change,
    ROUND((((total_revenue - LAG(total_revenue) OVER (ORDER BY order_month ASC)) / NULLIF(LAG(total_revenue) OVER (ORDER BY order_month ASC), 0)) * 100)::numeric, 2) AS mom_growth_percentage,
    CASE 
        WHEN total_revenue < LAG(total_revenue) OVER (ORDER BY order_month ASC) THEN 'Declined'
        WHEN LAG(total_revenue) OVER (ORDER BY order_month ASC) IS NULL THEN 'First Month'
        ELSE 'Increased / Flat'
    END AS revenue_status
FROM monthly_sales
ORDER BY order_month ASC;

-- 8. Yearly Business Performance
/*  Year
	Total revenue
	Total profit
	Unique orders
	Unique customers
	Average order value
	Profit margin percentage */

WITH yearly_metrics AS (
    SELECT 
        EXTRACT(YEAR FROM TO_TIMESTAMP("order date (DateOrders)", 'MM/DD/YYYY HH24:MI'))::INT AS order_year,
        SUM("Sales") AS total_revenue,
        SUM("Order Profit Per Order") AS total_profit,
        COUNT(DISTINCT "Order Id") AS unique_orders,
        COUNT(DISTINCT "Customer Id") AS unique_customers
    FROM dataco
    GROUP BY 1
)
SELECT 
    order_year,
    ROUND(total_revenue::numeric, 2) AS total_revenue,
    ROUND(total_profit::numeric, 2) AS total_profit,
    unique_orders,
    unique_customers,
    ROUND((total_revenue / NULLIF(unique_orders, 0))::numeric, 2) AS average_order_value,
    ROUND(((total_profit / NULLIF(total_revenue, 0)) * 100)::numeric, 2) AS profit_margin_percentage
FROM yearly_metrics
ORDER BY order_year ASC;

-- 9. Quarterly Performance Analysis
/* 
1. Year
2. Quarter (Q1, Q2, Q3, Q4)
3. Total revenue
4. Total profit
5. Unique orders
6. Profit margin percentage */

with quarterly_metrics as (
	Select 
		Extract(Year from To_timestamp("order date (DateOrders)", 'MM/DD/YYYY HH24:MI'))::int as year,
		Extract(Quarter from to_timestamp("order date (DateOrders)",'MM/DD/YYYY HH24:MI'))::INT as quarter_num,
		SUM("Sales") as total_revenue,
		SUM("Order Profit Per Order") as total_profit,
		count(distinct "Order Id") as unique_orders
	From dataco
	group by 1,2
)

Select
	YEAR as "Year",
	'Q' || quarter_num as "Quarter",
	Round(total_revenue::numeric,2) as "Revenue",
	Round(total_profit::numeric,2) as "Profit",
	unique_orders as "Orders",
	Round(((total_profit / NULLIF(total_revenue,0))*100)::numeric,2) as "Profit Margin"

From quarterly_metrics
order by year asc,quarter_num asc

--10. Top Performing Month in Each Year
/* 
1. Year
2. Month
3. Monthly revenue
4. Monthly profit
5. Profit margin percentage
6. Revenue rank within that year */

with monthly_metrix As (
	Select 
		Extract(year from to_timestamp("order date (DateOrders)",'MM/DD/YYYY HH24:MI'))::int as year,
	 	Extract(Month from to_timestamp("order date (DateOrders)",'MM/DD/YYYY HH24:MI'))::int as month_num,
		Round(sum("Sales")::numeric,2) as total_revenue,
		Round(sum("Order Profit Per Order")::numeric,2) as total_profit,
		to_char(to_timestamp("order date (DateOrders)", 'MM/DD/YYYY HH24:MI'),'Month') as month_name
	From dataco
	group by 1,2,5
),
ranked_month as (
	Select 
		year,
		trim(month_name) as month,
		round(total_revenue::numeric,2) as monthly_revenue,
		round(total_profit::numeric,2) as monthly_porift,
		round(((total_profit / Nullif(total_revenue,0)) * 100)::numeric,2) as profit_margin_percentage,
		rank () over (partition by year order by total_revenue desc) as revenue_rank
	From monthly_metrix
)

Select 
	year as "Year",
	month as "Month",
	monthly_revenue as "Monthly Revenue",
	monthly_porift as "Monthly Profit",
	profit_margin_percentage as "Profit Margin",
	revenue_rank as "Revenue Rank"
From ranked_month
where revenue_rank = 1
order by year asc

--11. Product Performance Analysis
/* 1. Product ID
2. Product Name
3. Total Revenue
4. Total Profit
5. Total Quantity Sold
6. Number of Unique Orders
7. Profit Margin Percentage */

With product_metrix as (
	Select 
		"Product Card Id" as product_id,
		"Product Name" as product_name,
		Sum("Sales") as total_revenue,
		Sum("Order Profit Per Order") as total_profit,
		Sum("Order Item Quantity") as total_quantity_sold,
		count(distinct "Order Id") as unique_orders
	From dataco
	group by 1,2
)

Select 
	product_id as "Product ID",
	product_name AS "Product Name",
    ROUND(total_revenue::numeric, 2) AS "Total Revenue",
    ROUND(total_profit::numeric, 2) AS "Total Profit",
    total_quantity_sold AS "Total Quantity Sold",
    unique_orders AS "Unique Orders",
    ROUND(((total_profit / NULLIF(total_revenue, 0)) * 100)::numeric, 2) AS "Profit Margin"
FROM product_metrix
ORDER BY total_revenue DESC
LIMIT 10

--12. Loss-Making Products Analysis
/* 
1. Product ID
2. Product Name
3. Total Revenue
4. Total Profit
5. Total Quantity Sold
6. Profit Margin Percentage
7. Profit per Unit
 */

With product_metrix as (
	Select 
		"Product Card Id" as product_id,
		"Product Name" as product_name,
		Sum("Sales") as total_revenue,
		Sum("Order Profit Per Order") as total_profit,
		Sum("Order Item Quantity") as total_quantity_sold,
		count(distinct "Order Id") as unique_orders
	From dataco
	group by 1,2
	HAVING SUM("Order Profit Per Order") < 0
)

Select 
	product_id as "Product ID",
	product_name AS "Product Name",
    ROUND(total_revenue::numeric, 2) AS "Total Revenue",
    ROUND(total_profit::numeric, 2) AS "Total Profit",
    total_quantity_sold AS "Total Quantity Sold",
    unique_orders AS "Unique Orders",
    ROUND(((total_profit / NULLIF(total_revenue, 0)) * 100)::numeric, 2) AS "Profit Margin",
	Round((total_profit / NULLIF(total_quantity_sold,0))::numeric,2) AS "Profit Per Unit"
FROM product_metrix
ORDER BY total_profit ASC

limit 10

--13. Category contribution to total revenue
/* 
1. Product Category ID
2. Product Category Name
3. Total Revenue
4. Revenue Contribution Percentage
5. Total Profit
6. Total Quantity Sold
7. Revenue Rank */


WITH category_metrics AS (
    SELECT
        "Product Category Id" AS category_id,
        TRIM("Category Name") AS category_name,
        SUM("Sales") AS total_revenue,
        SUM("Order Profit Per Order") AS total_profit,
        SUM("Order Item Quantity") AS total_quantity_sold
    FROM dataco
    GROUP BY
        "Product Category Id",
        TRIM("Category Name")
)
SELECT
    category_id,
    category_name,
    ROUND(total_revenue::numeric, 2) AS total_revenue,
    ROUND(
        (total_revenue / SUM(total_revenue) OVER () * 100)::numeric,
        2
    ) AS revenue_contribution_percentage,
    ROUND(total_profit::numeric, 2) AS total_profit,
    total_quantity_sold,
    RANK() OVER (ORDER BY total_revenue DESC) AS revenue_rank
FROM category_metrics
ORDER BY total_revenue DESC;

--14. Regional sales performance
/* 
1. Order Region
2. Order Country
3. Sales
4. Order Profit Per Order
5. Order Id
6. Order Item Quantity */


SELECT
    "Order Region" AS region,
    COUNT(DISTINCT "Order Country") AS unique_countries,
    ROUND(SUM("Sales")::numeric, 2) AS total_revenue,
    ROUND(SUM("Order Profit Per Order")::numeric, 2) AS total_profit,
    COUNT(DISTINCT "Order Id") AS unique_orders,
    SUM("Order Item Quantity") AS total_quantity_sold,
    ROUND(
        (SUM("Order Profit Per Order") /
        NULLIF(SUM("Sales"), 0) * 100)::numeric,
        2
    ) AS profit_margin_percentage
FROM dataco
GROUP BY "Order Region"
ORDER BY total_revenue DESC;

