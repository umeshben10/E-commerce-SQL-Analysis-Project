/*


				------------------------------------------------------------
						E-Commerce Sales & Customer Analytics System
				------------------------------------------------------------                                     */

		-- 1. Which customers purchase repeatedly?

		select customers.customer_name, count(orders.customer_id) as purchase_count
			from orders left join customers 
				on customers.customer_id = orders.customer_id
					where orders.order_status <> 'cancelled'
						group by customers.customer_name, orders.order_status
							having count(orders.customer_id) > 1 ;
							
							
		-- 2. Which customers have never placed an order?

	select customers.customer_name
		from customers left join orders 
			on customers.customer_id = orders.customer_id
				where orders.order_id is null
					group by customers.customer_name;





		-- 3. Which customers have been inactive in the last 90 days?

	select customers.customer_name, max(orders.order_date) as last_order_date
		from customers left join orders 
			on customers.customer_id = orders.customer_id
				group by customers.customer_name
					having max(orders.order_date) < DATEADD(day, -90, GETDATE());






		-- 4. What is the best selling category?

	select products.category, sum(order_items.quantity) as total_quantity
		from order_items left join products 
			on products.product_id = order_items.product_id
				group by products.category
					order by total_quantity desc;




		-- 5. Which product generates the highest revenue?

	select TOP 1 products.product_name, sum(order_items.quantity * order_items.unit_price) as total_revenue
		from order_items left join products 
			on products.product_id = order_items.product_id
				group by products.product_name
					order by total_revenue desc;




		-- 6. Which product generates the lowest revenue?

	Select TOP 1 products.product_name, 
		sum(order_items.quantity * order_items.unit_price) as total_revenue
		from order_items left join products 
			on products.product_id = order_items.product_id
				group by products.product_name
					order by total_revenue asc;








		-- 7. On an Average, how many Products are bought per order?

	Select avg(quantity) as avg_products_per_order
		from order_items;



		-- 8. Which customers have the highest average order value?

	SELECT TOP 10 customers.customer_name, 
		AVG(order_items.quantity * order_items.unit_price) as avg_order_value
			FROM orders JOIN order_items 
				ON orders.order_id = order_items.order_id
					JOIN customers ON orders.customer_id = customers.customer_id
						WHERE orders.order_status <> 'cancelled'
							GROUP BY customers.customer_name
								ORDER BY avg_order_value DESC;


		-- 9. What are the top 3 cities by revenue?

	SELECT TOP 3 customers.city, 
		SUM(order_items.quantity * order_items.unit_price) as total_revenue
			FROM orders	JOIN order_items ON orders.order_id = order_items.order_id
					JOIN customers ON orders.customer_id = customers.customer_id
						WHERE orders.order_status <> 'cancelled'
							GROUP BY customers.city
								ORDER BY total_revenue DESC;



		-- 10. How are customers ranked based on Spendings?

	SELECT customers.customer_name, 
		SUM(order_items.quantity * order_items.unit_price) as total_revenue
			FROM orders	JOIN order_items ON orders.order_id = order_items.order_id
					JOIN customers ON orders.customer_id = customers.customer_id
						WHERE orders.order_status <> 'cancelled'
							group BY customers.customer_name
								ORDER BY total_revenue DESC;



		-- 11. What is the top-selling product in each category?
	
	With RankedProducts as (
		select products.category, products.product_name, sum(order_items.quantity) as total_quantity,
			dense_rank() over (partition by products.category order by sum(order_items.quantity) desc) as rank
				from order_items left join products 
					on products.product_id = order_items.product_id
						group by products.category, products.product_name
					)
	Select category, product_name, total_quantity
		from RankedProducts
			where rank = 1 ;
				



		-- 12. How has our revenue accumulated over time - running total?

	with MonthlySales as (
		select datefromparts(YEAR(o.order_date), MONTH(o.order_date), 1) as FirstDayOfCurrentMonth,
			year(o.order_date) as Year, 
				month(o.order_date) as Month,
					SUM(oi.quantity * oi.unit_price) as TotalSales
						from orders as o join order_items as oi on o.order_id = oi.order_id		
							group by datefromparts(YEAR(o.order_date), MONTH(o.order_date), 1),
								year(o.order_date), month(o.order_date)
						
						)
		select Year, Month, totalsales,
			sum(TotalSales) over (order by FirstDayOfCurrentMonth) as RunningTotal
				from MonthlySales;




		--	13. Who are the top 3 customers by revenue?

		select TOP 3 customers.customer_name, 
			SUM(order_items.quantity * order_items.unit_price) as total_revenue
				from orders	JOIN order_items ON orders.order_id = order_items.order_id
						JOIN customers ON orders.customer_id = customers.customer_id
							WHERE orders.order_status <> 'cancelled'
								group by customers.customer_name
									ORDER BY total_revenue DESC;






		--	14. What percentage does each product contribute to total revenue?
		
		select products.product_name, 
			SUM(order_items.quantity * order_items.unit_price) as product_revenue,
				(SUM(order_items.quantity * order_items.unit_price) 
				/ (select SUM(quantity * unit_price) from order_items)) * 100 as revenue_percentage
					from order_items left join products 
						on products.product_id = order_items.product_id
							group by products.product_name
								order by revenue_percentage desc;





		--	15. What is the month-over-month revenue growth?  NEED TO FIX THIS QUERY

		select datefromparts(YEAR(o.order_date), MONTH(o.order_date), 1) as FirstDayOfCurrentMonth,
			year(o.order_date) as Year, 
				month(o.order_date) as Month,
					SUM(oi.quantity * oi.unit_price) as TotalSales,
						LAG(SUM(oi.quantity * oi.unit_price)) over (order by datefromparts(YEAR(o.order_date), MONTH(o.order_date), 1)) as PreviousMonthSales,
							((SUM(oi.quantity * oi.unit_price) - LAG(SUM(oi.quantity * oi.unit_price)) over (order by datefromparts(YEAR(o.order_date), MONTH(o.order_date), 1))) / LAG(SUM(oi.quantity * oi.unit_price)) over (order by datefromparts(YEAR(o.order_date), MONTH(o.order_date), 1))) * 100 as MoM_Growth
								from orders as o join order_items as oi on o.order_id = oi.order_id		
									group by datefromparts(YEAR(o.order_date), MONTH(o.order_date), 1), year(o.order_date), month(o.order_date)
										order by Year, Month;



		--	16. What was each customer's highest-value order?
		
		With CustomerOrders as (	
			select c.customer_name, oi.order_id, SUM(oi.quantity * oi.unit_price) as order_value,
				dense_rank() over (partition by c.customer_name order by SUM(oi.quantity * oi.unit_price) desc)
					as highest_order_value
						from orders o join order_items oi on o.order_id = oi.order_id
							join customers c on o.customer_id = c.customer_id
								where o.order_status <> 'cancelled'
									group by c.customer_name, oi.order_id 
								)
		select customer_name, order_id, order_value from CustomerOrders
				where highest_order_value = 1 ;


		--	17. What percentage of customers make repeat purchases?
	
	With ReturningCustomers as (
		select customer_id,
			count(order_id) as order_count
				from orders
					where order_status <> 'cancelled'
						group by customer_id
							having count(customer_id) > 1
						)
						
	Select (COUNT(r.order_count) / count(c.customer_id)) * 100 as repeat_purchase_percentage
		from ReturningCustomers r join customers c on r.customer_id = c.customer_id ;




		--	18. Which customers purchase from more than one category?

		Select customers.customer_name, count(distinct products.category) as category_count
			from orders join order_items on orders.order_id = order_items.order_id
				join products on order_items.product_id = products.product_id
					join customers on orders.customer_id = customers.customer_id
						where orders.order_status <> 'cancelled'
							group by customers.customer_name
								having count(distinct products.category) > 1;




		--	19. Which two products are most frequently purchased together?

		Select p1.product_name as Product1, p2.product_name as Product2, count(*) as PurchaseCount
			from order_items oi1
				join order_items oi2 on oi1.order_id = oi2.order_id 
				and oi1.product_id < oi2.product_id
					join products p1 on oi1.product_id = p1.product_id
						join products p2 on oi2.product_id = p2.product_id
							group by p1.product_name, p2.product_name
								order by PurchaseCount desc;



		--	20. On average, how many days pass between a customer's orders?

	select AVG(DATEDIFF(day, o2.order_date, o1.order_date)) as avg_days_between_orders
		from orders o1
			join orders o2 on o1.customer_id = o2.customer_id
				and o1.order_id < o2.order_id
					where o1.order_status <> 'cancelled' and o2.order_status <> 'cancelled';




		--	21. What is the daily sales trend?
		
		select cast(order_date AS DATE) as OrderDate, 
			SUM(order_items.quantity * order_items.unit_price) as DailySales
				from orders join order_items on orders.order_id = order_items.order_id
					where orders.order_status <> 'cancelled'
						group by cast(order_date AS DATE)
							order by OrderDate;


		
		--	22. What  are the top 10 customers by revenue?
		
		SELECT TOP 10 customers.customer_name, 
			SUM(order_items.quantity * order_items.unit_price) as total_revenue
				FROM orders	JOIN order_items ON orders.order_id = order_items.order_id
						JOIN customers ON orders.customer_id = customers.customer_id
							WHERE orders.order_status <> 'cancelled'
								group by customers.customer_name
									ORDER BY total_revenue DESC;



		
		--	23. How much revenue comes from male vs female customers?

		SELECT customers.gender, 
			SUM(order_items.quantity * order_items.unit_price) as total_revenue
				FROM orders	JOIN order_items ON orders.order_id = order_items.order_id
						JOIN customers ON orders.customer_id = customers.customer_id
							WHERE orders.order_status <> 'cancelled'
								group by customers.gender
									ORDER BY total_revenue DESC;


		
		--	24. How many orders were delivered VS cancelled ? 
		
		Select order_status, count(orders.order_id) as order_count
			from orders
				group by order_status
					order by order_count desc;



		
		--	25. What is the worst-selling category?
		
		select TOP 1 products.category, sum(order_items.quantity) as total_quantity
			from order_items left join products 
				on products.product_id = order_items.product_id
					group by products.category
						order by total_quantity asc;

		
		
		--	26. What is the most expensive product sold?

		select TOP 1 products.product_name, products.unit_price
			from products
				order by products.unit_price desc;

		
		
		-- 27. Which month had the highest revenue?
 
		Select TOP 1 datefromparts(YEAR(o.order_date), MONTH(o.order_date), 1) as FirstDayOfCurrentMonth,
			year(o.order_date) as Year, 
				month(o.order_date) as Month,
					SUM(oi.quantity * oi.unit_price) as TotalSales
						from orders as o join order_items as oi on o.order_id = oi.order_id		
		group by datefromparts(YEAR(o.order_date), MONTH(o.order_date), 1), year(o.order_date), month(o.order_date)
								order by TotalSales desc;

		
		
		-- 28. How many new customers were acquired each month?			Yet to be fixed

		Select datefromparts(YEAR(c.signup_date), MONTH(c.signup_date), 1) as FirstDayOfCurrentMonth,
			year(c.signup_date) as Year, 
				month(c.signup_date) as Month,
					count(c.customer_id) as NewCustomers
						from customers as c
group by datefromparts(YEAR(c.signup_date), MONTH(c.signup_date), 1), year(c.signup_date), month(c.signup_date)
								order by Year, Month;


		
		--	29. What percentage does each category contribute to total revenue?

		Select products.category, 
			SUM(order_items.quantity * order_items.unit_price) as category_revenue,
				(SUM(order_items.quantity * order_items.unit_price) /
					(select SUM(quantity * unit_price) from order_items)) * 100 as revenue_percentage
						from order_items left join products 
							on products.product_id = order_items.product_id
								group by products.category
									order by revenue_percentage desc;


		
		--	30. When was each customer's previous order placed?

		Select c.customer_name, o1.order_date as PreviousOrderDate, o2.order_date as CurrentOrderDate
			from orders o1
				join orders o2 on o1.customer_id = o2.customer_id
					and o1.order_id < o2.order_id
						join customers c on o1.customer_id = c.customer_id
							where o1.order_status <> 'cancelled' and o2.order_status <> 'cancelled'
								order by c.customer_name, o2.order_date;
								

		select c.customer_name, o.order_date as PreviousOrderDate,
			LEAD(o.order_date) over (partition by c.customer_name order by o.order_date) as NextOrderDate
				from orders o join customers c on o.customer_id = c.customer_id
					where o.order_status <> 'cancelled'
						order by c.customer_name, o.order_date;
			

		
		
		-- 31. When was each customer's next order placed, if any?

	select c.customer_name, o.order_date as CurrentOrderDate,
		Lead(o.order_date) over (partition by c.customer_name order by o.order_date) as NextOrderDate
			from orders o join customers c on o.customer_id = c.customer_id
				where o.order_status <> 'cancelled'
					order by c.customer_name, o.order_date;

		
		
		-- 32. How many days are there between a customer's consecutive orders?

		Select c.customer_name, o.order_date as CurrentOrderDate,
			Lead(o.order_date) over (partition by c.customer_name order by o.order_date) as NextOrderDate,
				DATEDIFF(day, o.order_date, Lead(o.order_date) 
					over (partition by c.customer_name order by o.order_date)) as DaysBetweenOrders
						from orders o join customers c on o.customer_id = c.customer_id
							where o.order_status <> 'cancelled'
								order by c.customer_name, o.order_date;
			

		
		
		--	33. What is our customer churn rate?

		Select Ceiling( (COUNT(DISTINCT CASE WHEN o.order_status = 'cancelled' THEN o.customer_id END) * 1.0 
			/ COUNT(DISTINCT o.customer_id)) * 100) as churn_rate
				from orders o;



		
			
			--	34. What percentage of orders get cancelled ?

		Select Ceiling ( (COUNT(CASE WHEN o.order_status = 'cancelled' THEN 1 END) * 1.0
			/ COUNT(o.order_id)) * 100 ) as cancelled_order_percentage
				from orders o;


		
		
		-- 	35. How many customers are new vs returning?

		Select COUNT(DISTINCT CASE WHEN o.order_id IS NULL THEN c.customer_id END) as NewCustomers,
			COUNT(DISTINCT CASE WHEN o.order_id IS NOT NULL THEN c.customer_id END) as ReturningCustomers
				from customers c
					left join orders o on c.customer_id = o.customer_id;


		
		
		-- 	36. How many customers were active each month - retention?

		select datefromparts(YEAR(o.order_date), MONTH(o.order_date), 1) as FirstDayOfCurrentMonth,
			year(o.order_date) as Year, 
				month(o.order_date) as Month,
					count(DISTINCT o.customer_id) as ActiveCustomers
						from orders o
	group by datefromparts(YEAR(o.order_date), MONTH(o.order_date), 1), year(o.order_date), month(o.order_date)
								order by Year, Month;



