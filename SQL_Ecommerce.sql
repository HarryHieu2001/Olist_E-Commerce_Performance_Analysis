------------------------------------------------------------------------------
-- Total Revenue 

select ROUND(sum(payment_value),2) as total_revenue
from olist_orders_dataset 
join olist_order_payments_dataset
on olist_orders_dataset.order_id = olist_order_payments_dataset.order_id
where olist_orders_dataset.order_status != 'canceled' and olist_orders_dataset.order_status != 'unavailable'

-- total_revenue = 15739137.01
------------------------------------------------------------------------------
-- revenue by quarter
select  
		DATEPART(year,order_purchase_timestamp) as [year],
		DATEPART(QUARTER,order_purchase_timestamp) as [quarter],
		ROUND(sum(payment_value),2) as total_revenue
into #quarter_revenue
from olist_orders_dataset
join olist_order_payments_dataset
on olist_orders_dataset.order_id = olist_order_payments_dataset.order_id
where olist_orders_dataset.order_status != 'canceled' and olist_orders_dataset.order_status != 'unavailable'
group by	DATEPART(year,order_purchase_timestamp),
			DATEPART(QUARTER,order_purchase_timestamp)

with cte_quarter_rev as 
(
select	
		[year],
		[quarter],
		[total_revenue],
		LAG(total_revenue) over (order by year,quarter) as prev_quarter_revenue
from #quarter_revenue
)
select 
		[year],
		[quarter],
		prev_quarter_revenue,
		case 
			when prev_quarter_revenue = 0 or prev_quarter_revenue is null then null
			else ((total_revenue - prev_quarter_revenue) / prev_quarter_revenue *1.00) end as percent_change
from cte_quarter_rev
order by [year], [quarter]


drop table #quarter_revenue
------------------------------------------------------------------------------
-- revenue by month

select 
		DATEPART(year, order_purchase_timestamp) as [year],
		DATEPART(month, order_purchase_timestamp) as [month],
		ROUND(sum(payment_value),2) as total_revenue
into #month_revenue
from olist_orders_dataset 
join olist_order_payments_dataset
on olist_orders_dataset.order_id = olist_order_payments_dataset.order_id
where order_status != 'canceled' and order_status != 'unavailable'
group by DATEPART(year, order_purchase_timestamp),DATEPART(month, order_purchase_timestamp)

with cte_month_rev as 
(
select 
		[year],
		[month],
		total_revenue,
		LAG(total_revenue) over (order by [year],[month]) as prev_month_revenue
from #month_revenue
)
select 
		[year],
		[month],
		total_revenue,
		prev_month_revenue,
		case
			when prev_month_revenue = 0 or prev_month_revenue is null then null
			else ((total_revenue - prev_month_revenue)/ prev_month_revenue *1.00) end as percent_change
from cte_month_rev
order by [year], [month]

drop table #month_revenue

------------------------------------------------------------------------------
-- Total Order
select count(distinct order_id) as total_order
from olist_orders_dataset
where order_status != 'canceled' and order_status != 'unavailable'

-- Total Order by month
select 
		DATEPART(year, order_purchase_timestamp) as [year],
		DATEPART(month, order_purchase_timestamp) as [month],
		COUNT(distinct order_id) as  total_order
into #order_month
from olist_orders_dataset
where order_status != 'canceled' and order_status != 'unavailable'
group by DATEPART(year, order_purchase_timestamp), DATEPART(month, order_purchase_timestamp)

with cte_order_month as 
(
select 
		[year],
		[month],
		total_order,
		LAG(total_order) over (order by [year],[month]) as prev_month_order
from #order_month
)
select 
		[year],
		[month],
		total_order,
		prev_month_order,
		case 
			when prev_month_order = 0 or prev_month_order is null then null
			else ((cast(total_order as  decimal(10,2)) - cast(prev_month_order as decimal(10,2)))/cast(prev_month_order as decimal(10,2)) *1.00) end as percent_change
from cte_order_month

------------------------------------------------------------------------------
-- Total Order by Quarter

select 
		DATEPART(year, order_purchase_timestamp) as [year],
		DATEPART(quarter, order_purchase_timestamp) as [quarter],
		COUNT(distinct order_id) as  total_order
into #order_quarter
from olist_orders_dataset
where order_status != 'canceled' and order_status != 'unavailable'
group by DATEPART(year, order_purchase_timestamp), DATEPART(quarter, order_purchase_timestamp)

with cte_order_quarter as 
(
select 
		[year],
		[quarter],
		total_order,
		LAG(total_order) over (order by [year],[quarter]) as prev_quarter_order
from #order_quarter
)
select 
		[year],
		[quarter],
		total_order,
		prev_quarter_order,
		case 
			when prev_quarter_order = 0 or prev_quarter_order is null then null
			else ((cast(total_order as  decimal(10,2)) - cast(prev_quarter_order as decimal(10,2)))/cast(prev_quarter_order as decimal(10,2)) *1.00) end as percent_change
from cte_order_quarter

------------------------------------------------------------------------------
-- Avg Delivery Time (days)
select	
		AVG(DATEDIFF(day, order_purchase_timestamp,order_delivered_customer_date)) as avg_date_diff
from olist_orders_dataset

-- order status
select 
		order_status,
		count(distinct order_id) as total_order
from olist_orders_dataset
group by order_status

-- top 10 order 
select  top 10
		product_category_name,
		COUNT(distinct a.order_id) as num_order
from olist_order_items_dataset a
join olist_products_dataset b
on a.product_id = b.product_id
group by product_category_name
order by COUNT(distinct a.order_id) desc

------------------------------------------------------------------------------
-- Revenue by Product Category
select 
		a.product_id,
		b.product_category_name_english,
		a.product_description_lenght,
		a.product_height_cm,
		a.product_length_cm,
		a.product_name_lenght,
		a.product_photos_qty,
		a.product_weight_g,
		a.product_width_cm
into #category_name
from olist_products_dataset a
join product_category_name b
on a.product_category_name = b.product_category_name

select *
from #category_name

/*
olist_orders_dataset.order_id = olist_order_payments_dataset.order_id
olist_orders_dataset.order_id = olist_order_items_dataset.order_id
olist_order_items_dataset.product_id = #category_name.product_id
*/

select 
		#category_name.product_category_name_english,
		ROUND(sum(payment_value),2) as total_sales_volume
into #total_revenue_category
from olist_orders_dataset
join olist_order_payments_dataset on olist_orders_dataset.order_id = olist_order_payments_dataset.order_id
join olist_order_items_dataset on olist_orders_dataset.order_id = olist_order_items_dataset.order_id
join #category_name on olist_order_items_dataset.product_id = #category_name.product_id
where order_status != 'canceled' and order_status != 'unavailable'
group by #category_name.product_category_name_english
order by ROUND(sum(payment_value),2) desc

select SUM(total_sales_volume) as total_revenue
from #total_revenue_category

with cte_total as 
(
select 
		product_category_name,
		SUM(price+freight_value) as total_revenue
from olist_order_items_dataset a
join olist_products_dataset b
on a.product_id = b.product_id
group by product_category_name
)
select SUM(total_revenue) as total
from cte_total

with cte_score as
(
select 
		product_id,
		cast(AVG(b.review_score) as decimal(10,2)) as avg_score
from olist_order_items_dataset a
join olist_order_reviews_dataset b
on a.order_id = b.order_id
group by product_id
)
select p.product_category_name,
		avg_score
from cte_score s
join olist_products_dataset p
on s.product_id = p.product_id

------------------------------------------------------------------------------
-- AOV (Average Order Value)
select 
		ROUND(AVG(payment_value),2) as AOV
from olist_orders_dataset
join olist_order_payments_dataset
on olist_orders_dataset.order_id = olist_order_payments_dataset.order_id
where order_status != 'canceled' and order_status != 'unavailable'

-- AOV per payment type
select 
		payment_type,
		ROUND(AVG(payment_value),2) as aov_payment_type
from olist_orders_dataset 
join olist_order_payments_dataset
on olist_orders_dataset.order_id = olist_order_payments_dataset.order_id
where order_status != 'canceled' and order_status != 'unavailable'
group by payment_type
order by ROUND(AVG(payment_value),2) desc

-- AOV per category
select 
		#category_name.product_category_name_english,
		ROUND(AVG(payment_value),2) as total_sales_volume
from olist_orders_dataset
join olist_order_payments_dataset on olist_orders_dataset.order_id = olist_order_payments_dataset.order_id
join olist_order_items_dataset on olist_orders_dataset.order_id = olist_order_items_dataset.order_id
join #category_name on olist_order_items_dataset.product_id = #category_name.product_id
where order_status != 'canceled' and order_status != 'unavailable'
group by #category_name.product_category_name_english
order by ROUND(AVG(payment_value),2) desc

-- count and revenue per category name
select *
from #category_name

select 
		COUNT(distinct op.order_id) as num_order,
		SUM(op.payment_value) as total_revenue,
		c.product_category_name_english
from olist_order_payments_dataset op
join olist_order_items_dataset oi
on op.order_id = oi.order_id
join #category_name c
on oi.product_id = c.product_id
group by c.product_category_name_english
order by COUNT(distinct op.order_id) desc

-------------------------------------------------------
-- number customer per product category
select 
		c.product_category_name_english,
		COUNT(distinct o.customer_id) as num_customer
from olist_order_items_dataset oi
join olist_orders_dataset o
on oi.order_id = o.order_id
join #category_name c
on oi.product_id = c.product_id
group by c.product_category_name_english
order by COUNT(distinct o.customer_id) desc 

select *
from #category_name

-- Seller: Active/Dropped/Addition count by year
select 
		YEAR(order_purchase_timestamp) as [year],
		COUNT(distinct seller_id) as num_seller,
		ISnull(count(distinct seller_id) - lag(count(distinct seller_id)) over (order by YEAR(order_purchase_timestamp)),0) as num_seller_added_dropped,
		case 
			when count(distinct seller_id) - lag(count(distinct seller_id)) over (order by YEAR(order_purchase_timestamp)) > 0 then 'addition'
			when count(distinct seller_id) - lag(count(distinct seller_id)) over (order by YEAR(order_purchase_timestamp)) < 0 then 'dropped'
			else 'no change'
			end as change_indication
			
from olist_orders_dataset 
join olist_order_items_dataset
on olist_orders_dataset.order_id = olist_order_items_dataset.order_id
group by YEAR(order_purchase_timestamp)
order by YEAR(order_purchase_timestamp)

-- Seller: Active/Dropped/Addition count by quarter

select 
		Year(order_purchase_timestamp) as [quarter],
		DATEPART(QUARTER, order_purchase_timestamp) as [quarter],
		COUNT(distinct seller_id) as num_seller,
		ISnull(count(distinct seller_id) - lag(count(distinct seller_id)) over (PARTITION by YEAR(order_purchase_timestamp) order by DATEPART(QUARTER, order_purchase_timestamp)),0) as num_seller_added_dropped,
		case 
			when count(distinct seller_id) - lag(count(distinct seller_id)) over (PARTITION by YEAR(order_purchase_timestamp) order by DATEPART(QUARTER, order_purchase_timestamp)) > 0 then 'addition'
			when count(distinct seller_id) - lag(count(distinct seller_id)) over (PARTITION by YEAR(order_purchase_timestamp) order by DATEPART(QUARTER, order_purchase_timestamp)) < 0 then 'dropped'
			else 'no change'
			end as change_indication

from olist_orders_dataset 
join olist_order_items_dataset
on olist_orders_dataset.order_id = olist_order_items_dataset.order_id
group by YEAR(order_purchase_timestamp), DATEPART(QUARTER, order_purchase_timestamp)
order by YEAR(order_purchase_timestamp), DATEPART(QUARTER, order_purchase_timestamp)

------------------------------------------------------------------------------
-- Review Score (total_revenue, avg_revenue)

select 
		r.review_score,
		ROUND(sum(payment_value),2) as total_revenue,
		ROUND(AVG(payment_value),2) as avg_revenue,
		LAG(ROUND(sum(payment_value),2)) over (order by r.review_score) as prev_score_sum,
		LAG(ROUND(AVG(payment_value),2)) over (order by r.review_score) as prev_score_avg,
		(
		sum(payment_value) - LAG(sum(payment_value)) over (order by r.review_score)
		) / nullif(LAG(sum(payment_value)) over (order by r.review_score),0) *1.00 as percent_change_sum,
		(
		AVG(payment_value) - LAG(AVG(payment_value)) over (order by r.review_score)
		) / nullif(LAG(AVG(payment_value)) over (order by r.review_score),0) *1.00 as percent_change_avg

from olist_order_payments_dataset p
join olist_order_reviews_dataset r
on p.order_id = r.order_id
group by r.review_score

-- correlation coeffection (revenue vs review score)
/*
r = sum(review_score - mean(review_score)(payment_value - mean(payment_value))/ (n-1) * standarddeviation(review_score)*standarddeviation(payment_value)
*/
with cte_join as 
(
select 
		p.order_id,
		r.review_score,
		p.payment_value
from olist_order_payments_dataset p
join olist_order_reviews_dataset r
on r.order_id = p.order_id
), stat as 
(
select 
		AVG(review_score) as avg_score,
		AVG(payment_value) as avg_value,
		STDEV(review_score) as std_score,
		STDEV(payment_value) as std_value
from cte_join
), cov as 
(
select 
		SUM
		(
		(cte_join.review_score - stat.avg_score) * (cte_join.payment_value - stat.avg_value) 
		) / (COUNT(*) - 1) as cov
from cte_join, stat
)
select 
		cov / (stat.std_score * stat.std_value) as cor_coe
from cov, stat

------------------------------------------------------------------------------
-- returning customer
with cte_returning as 
(
select 
		olist_customers_dataset.customer_unique_id,
		COUNT(distinct olist_orders_dataset.order_id) as order_count,
		round(SUM(payment_value),2) as total_spent
from olist_orders_dataset
join olist_customers_dataset 
on olist_orders_dataset.customer_id = olist_customers_dataset.customer_id
join olist_order_payments_dataset
on olist_orders_dataset.order_id = olist_order_payments_dataset.order_id
group by olist_customers_dataset.customer_unique_id
having COUNT(distinct olist_orders_dataset.order_id) > 1
)
select 
		COUNT(distinct cte_returning.customer_unique_id) as num_returning_cust,
		ROUND(sum(cte_returning.total_spent) / (select SUM(payment_value) from olist_order_payments_dataset),2) *100 as returning_cust_percent,
		COUNT(distinct olist_customers_dataset.customer_unique_id) as total_customer,
		COUNT(distinct olist_customers_dataset.customer_unique_id) - COUNT(distinct cte_returning.customer_unique_id) as num_non_return
from olist_customers_dataset 
left join cte_returning
on olist_customers_dataset.customer_unique_id = cte_returning.customer_unique_id

------------------------------------------------------------------------------
-- Average customer rating
select AVG(review_score) as avg_score
from olist_order_reviews_dataset

select 
		olist_products_dataset.product_category_name,
		review_score,
		AVG(review_score) as avg_score,
		COUNT(distinct olist_orders_dataset.order_id) as num_order,
		ROUND(sum(olist_order_payments_dataset.payment_value),2) as total_revenue,
		ROUND(sum(payment_value)/ COUNT(distinct olist_orders_dataset.order_id),2) as avg_revenue
		
from olist_order_reviews_dataset
join olist_orders_dataset on olist_order_reviews_dataset.order_id = olist_orders_dataset.order_id
join olist_order_payments_dataset on olist_order_reviews_dataset.order_id = olist_order_payments_dataset.order_id
join olist_order_items_dataset on olist_order_reviews_dataset.order_id = olist_order_items_dataset.order_id
join olist_products_dataset on olist_products_dataset.product_id = olist_order_items_dataset.product_id
where olist_orders_dataset.order_status not in ('unavailable', 'canceled') 
group by olist_products_dataset.product_category_name, review_score
order by total_revenue desc

------------------------------------------------------------------------------
-- overall cancellation rate and total canceled orders
select 
		ROUND(cast(sum(case when olist_orders_dataset.order_status = 'canceled' then 1 else 0 end) as FLOAT) / count(*) *100,2) as cancellation_rate,
		COUNT(distinct olist_order_items_dataset.order_id) as num_order,
		ROUND(sum(olist_order_payments_dataset.payment_value),2) as amount_lost,
		COUNT(distinct olist_order_items_dataset.seller_id) as num_seller
from olist_order_items_dataset
join olist_orders_dataset on olist_order_items_dataset.order_id = olist_orders_dataset.order_id
join olist_order_payments_dataset on olist_order_items_dataset.order_id = olist_order_payments_dataset.order_id

------------------------------------------------------------------------------
-- the seller with canceled orders, the rate, and the number of orders that they have to cancel
-- seller performance

select 
		olist_order_items_dataset.seller_id,
		COUNT(case when olist_orders_dataset.order_status = 'canceled' then olist_order_items_dataset.order_id end) as num_cancel_order,
		ROUND(sum(olist_order_payments_dataset.payment_value),2) as total_revenue,
		AVG(olist_order_reviews_dataset.review_score) as customer_satisfy,
		ROUND(cast(count(case when olist_orders_dataset.order_status ='canceled' then 1 end) as FLOAT) / count(distinct olist_order_items_dataset.order_id) * 1.0,2) as cancellation_rate

from olist_order_items_dataset
join olist_orders_dataset on olist_order_items_dataset.order_id = olist_orders_dataset.order_id
join olist_order_payments_dataset on olist_order_items_dataset.order_id = olist_order_payments_dataset.order_id
join olist_order_reviews_dataset on olist_order_items_dataset.order_id = olist_order_reviews_dataset.order_id
group by olist_order_items_dataset.seller_id
order by cancellation_rate desc

------------------------------------------------------------------------------
-- top selling prodicts - change overtime
with cte_product as 
(
select 
		p.product_category_name,
		DATEPART(quarter, o.order_purchase_timestamp) as order_quater,
		DATEPART(year, o.order_purchase_timestamp) as order_year,
		SUM(oop.payment_value) as total_revenue,
		RANK() over (partition by p.product_category_name order by SUM(oop.payment_value) desc) as product_rank

from olist_order_items_dataset oi
join olist_order_payments_dataset oop on oi.order_id = oop.order_id
join olist_products_dataset p on oi.product_id = p.product_id
join olist_orders_dataset o on oi.order_id = o.order_id
where p.product_category_name is not null
group by 
p.product_category_name,
DATEPART(quarter, o.order_purchase_timestamp),
DATEPART(year, o.order_purchase_timestamp)
)
select top 20
	product_category_name,
    order_quater,
    order_year,
    total_revenue
from cte_product
where product_rank  = 1
order by total_revenue desc

------------------------------------------------------------------------------
-- total_number order placed with each payment type

select payment_type, COUNT(distinct order_id) as num_order
from olist_order_payments_dataset
group by payment_type
order by COUNT(distinct order_id) desc

-- by product

select  top 20
		oop.payment_type,
		COUNT(distinct c.customer_id) as num_customer,
		p.product_category_name,
		c.customer_state
from olist_orders_dataset od
join olist_order_payments_dataset oop on od.order_id = oop.order_id
join olist_order_items_dataset oi  on od.order_id = oi.order_id
join olist_products_dataset p on oi.product_id = p.product_id
join olist_customers_dataset c on od.customer_id = c.customer_id
where product_category_name is not null
group by 
oop.payment_type,
p.product_category_name,
c.customer_state
order by num_customer desc

-- by region
select top 20
		c.customer_state,
		COUNT(distinct c.customer_id) as num_customer,
		oop.payment_type
from olist_orders_dataset o
join olist_order_payments_dataset oop on o.order_id = oop.order_id
join olist_customers_dataset c on o.customer_id = c.customer_id
group by oop.payment_type, c.customer_state
order by COUNT(distinct c.customer_id) desc

-- total number of order placed with each payment types
select 
		payment_type,
		COUNT(distinct order_id) as num_order
from olist_order_payments_dataset
group by payment_type
order by COUNT(distinct order_id) desc

-- by product 

select 
		oop.payment_type,
		p.product_category_name,
		c.customer_state,
		count(distinct o.order_id) as num_order


from olist_orders_dataset o 
join olist_order_items_dataset oi on o.order_id = oi.order_id
join olist_order_payments_dataset oop on o.order_id = oop.order_id
join olist_products_dataset p on p.product_id = oi.product_id
join olist_customers_dataset c on o.customer_id = c.customer_id
group by 
		oop.payment_type,
		p.product_category_name,
		c.customer_state
order by count(distinct o.order_id) desc
-- by region

select 
		oop.payment_type,
		c.customer_state,
		COUNT(distinct o.order_id) as num_order
		
from olist_orders_dataset o
join olist_customers_dataset c on o.customer_id = c.customer_id
join olist_order_payments_dataset oop on o.order_id = oop.order_id
group by 
		oop.payment_type,
		c.customer_state
order by 
		COUNT(distinct o.order_id) desc
------------------------------------------------------------------------------
-- customer review/ rating affect sales and product performance
select 
		case	
			when r.review_score = 5 then 'Excellent'
			when r.review_score = 4 then 'very good'
			when r.review_score = 3 then 'good'
			when r.review_score = 2 then 'bad'
			when r.review_score = 1 then 'very bad'
		end rating,
		COUNT(distinct p.product_id) as num_product,
		COUNT(distinct r.review_id) as num_review,
		ROUND(SUM(oop.payment_value),2) as total_revenue,
		ROUND(AVG(oop.payment_value),2) as avg_revenue

from olist_order_reviews_dataset r
join olist_orders_dataset o on r.order_id = o.order_id
join olist_order_payments_dataset oop on o.order_id = oop.order_id
join olist_order_items_dataset oi on o.order_id = oi.order_id
join olist_products_dataset p on oi.product_id = p.product_id
where o.order_status != 'canceled' and  o.order_status = 'unavailable'
group by r.review_score
order by total_revenue desc

select *
from olist_order_reviews_dataset oor
join olist_orders_dataset o on oor.order_id = o.order_id
join olist_order_payments_dataset oop on o.order_id = oop.order_id
join olist_order_items_dataset oi on o.order_id = oi.order_id
join olist_products_dataset p on oi.product_id = p.product_id
------------------------------------------------------------------------------
--company increase profitability across different categories

select 
		op.product_category_name,
		ROUND(SUM(oi.price),2) as total_price,
		ROUND(SUM(oi.freight_value),2) as total_freight,
		ROUND(SUM(oop.payment_value),2) as total_payment,
		ROUND(SUM(oop.payment_value - oi.freight_value),2) as total_profit,
		ROUND(SUM(oop.payment_value - oi.freight_value)/ SUM(oi.price),2) as percent_profit_margin
from olist_orders_dataset o
join olist_order_items_dataset oi on o.order_id =oi.order_id
join olist_sellers_dataset os on oi.seller_id = os.seller_id
join olist_order_payments_dataset oop on o.order_id = oop.order_id
join olist_products_dataset op on oi.product_id = op.product_id
group by op.product_category_name
order by ROUND(SUM(oop.payment_value - oi.freight_value)/ SUM(oi.price),2) desc

-- Tổng số đơn hàng là bao nhiêu?
select COUNT(distinct order_id) as num_order
from olist_orders_dataset

-- . Có bao nhiêu khách hàng duy nhất?
select COUNT(distinct customer_id) as num_customer
from olist_customers_dataset
--Liệt kê top 10 thành phố có nhiều khách hàng nhất.
select	top 10
		customer_city,
		COUNT(distinct customer_id) as num_customer
from olist_customers_dataset
group by customer_city 
order by COUNT(distinct customer_id) desc
-- Đếm số seller theo từng bang (seller_state).

select 
		seller_state,
		COUNT(distinct seller_id) as num_seller
from olist_sellers_dataset
group by seller_state
order by COUNT(distinct seller_id) desc
-- Có bao nhiêu loại sản phẩm (product_category_name) khác nhau?
select 
		COUNT(distinct product_category_name) as num_product
from olist_products_dataset

-- Đếm số sản phẩm theo từng category.
select 
		product_category_name,
		COUNT(distinct product_id) as num_product
from olist_products_dataset
group by product_category_name
order by COUNT(distinct product_id) desc

--Tính tổng doanh thu (sum payment_value).
select SUM(payment_value) as total_revenue
from olist_order_payments_dataset

-- Tính doanh thu theo phương thức thanh toán.
select 
		payment_type,
		SUM(payment_value) as total_revenue
from olist_order_payments_dataset
group by payment_type
order by SUM(payment_value) desc
-- Liệt kê số đơn theo từng trạng thái order_status.

select 
		order_status,
		COUNT(distinct order_id) num_order
from olist_orders_dataset
group by order_status 
order by COUNT(distinct order_id) desc
-- Tính số đơn theo từng tháng
select 
		DATEPART(month, order_purchase_timestamp) as [month],
		count(distinct order_id) as num_order
from olist_orders_dataset
group by DATEPART(month, order_purchase_timestamp)
order by DATEPART(month, order_purchase_timestamp) 

-- Top 10 sản phẩm bán chạy nhất (theo quantity).

select	top 10
		p.product_category_name,
		COUNT(distinct oi.order_id) as num_order
from olist_order_items_dataset oi
join olist_products_dataset p on oi.product_id = p.product_id
group by p.product_category_name
order by COUNT(distinct oi.order_id) desc

--Top 10 sản phẩm có doanh thu cao nhất.
select	top 10
		p.product_category_name,
		SUM(op.payment_value) as total_revenue
from olist_order_payments_dataset op
join olist_order_items_dataset oi on op.order_id = oi.order_id
join olist_products_dataset p on oi.product_id = p.product_id
group by p.product_category_name
order by SUM(op.payment_value) desc
-- Top 10 seller có nhiều order nhất.
select	top 10
		s.seller_id,
		COUNT(distinct order_id) as num_order
from olist_sellers_dataset s
join olist_order_items_dataset oi on s.seller_id = oi.seller_id
group by s.seller_id
order by COUNT(distinct order_id) desc

-- Tính số lượng đơn bị canceled, delivered, unavailable.

select 
		order_status,
		COUNT(distinct order_id) as num_order
from olist_orders_dataset
where order_status in ('canceled','delivered','unavailable')
group by order_status
order by COUNT(distinct order_id) desc
-- Tính thời gian giao hàng trung bình (delivery_date – purchase_date).

with cte_datadiff as 
(
select 
		DATEDIFF(day, order_purchase_timestamp, order_delivered_carrier_date) as date_diff
from olist_orders_dataset
) 
select AVG(date_diff) as avg_date
from cte_datadiff

-- Tính thời gian duyệt đơn trung bình (approved_date – purchase_date).
with cte_date as 
(
select DATEDIFF(day, order_purchase_timestamp, order_approved_at) as date_diff 
from olist_orders_dataset
where order_status not in ('canceled','unavailable') and order_approved_at is not null
)
select cast(AVG(date_diff) as float) as avg_date
from cte_date
-- Doanh thu theo seller.
select 
		s.seller_id,
		SUM(op.payment_value) as total_revenue
from olist_sellers_dataset s
join olist_order_items_dataset oi on s.seller_id = oi.seller_id
join olist_order_payments_dataset op on oi.order_id = op.order_id
group by s.seller_id
order by SUM(op.payment_value) desc
-- Doanh thu theo category.

select 
		p.product_category_name,
		SUM(op.payment_value) as total_revenue
from olist_order_items_dataset oi
join olist_order_payments_dataset op
on oi.order_id = op.order_id
join olist_products_dataset p
on oi.product_id = p.product_id
group by p.product_category_name
order by SUM(op.payment_value) desc

-- Tính số order mỗi ngày trong 1 tháng bất kỳ.

select 
		DATEPART(day, o.order_purchase_timestamp) as [day],
		DATEPART(month, o.order_purchase_timestamp) as [month],
		count(distinct o.order_id) as num_order
from olist_orders_dataset o
join olist_order_payments_dataset op
on o.order_id = op.order_id
group by DATEPART(day, o.order_purchase_timestamp),DATEPART(month, o.order_purchase_timestamp)
having DATEPART(month, o.order_purchase_timestamp) = 1

-- Tính số review theo rating (1 → 5).
select
		review_score,
		COUNT(distinct review_id) as num_review
from olist_order_reviews_dataset
group by review_score
order by COUNT(distinct review_id) desc

-- Tìm khách hàng mua nhiều nhất trong 1 năm.

select	customer_id,
		count(order_id) as num_cus,
		DATEPART(year,order_purchase_timestamp) as [year]
from olist_orders_dataset
group by customer_id,DATEPART(year,order_purchase_timestamp)
order by count(order_id) desc

-- Phân tích RFM: Recency count order_id, frequency( day_max - day_min) , monetary sum(payment_value)

with cte_ref_date as 
(
select 
		DATEADD(day,1,MAX(order_purchase_timestamp)) as ref_date 
from olist_orders_dataset
),
cte_raw_rfm as 
(
select	
		o.customer_id,
		COUNT(distinct o.order_id) as frequency,
		DATEDIFF(day, MAX(o.order_purchase_timestamp), max(r.ref_date)) as Recency,
		SUM(op.payment_value) as monetory
from olist_orders_dataset o
join olist_order_payments_dataset op
on o.order_id = op.order_id
cross join cte_ref_date r
group by o.customer_id
),
cte_rfm_score as 
(
select  *, 
		NTILE(5) over (order by frequency) as f_score,
		NTILE(5) over (order by recency) as r_score,
		NTILE(5) over (order by monetory) as m_score
from cte_raw_rfm
)
select  *,
		CONCAT(r_score, f_score, m_score) as rfm_score,
	CASE
        WHEN r_score >= 4 AND f_score >= 4 AND m_score >= 4 THEN 'Champions'
        WHEN r_score >= 3 AND f_score >= 4 THEN 'Loyal Customers'
        WHEN r_score >= 4 AND f_score <= 2 THEN 'Potential Loyalist'
        WHEN r_score <= 2 AND f_score >= 4 THEN 'At Risk'
        WHEN r_score = 1 AND f_score = 1 THEN 'Lost Customers'
        ELSE 'Need Attention'
    END AS customer_segment
from cte_rfm_score

-- Tính số order lặp lại lần 2, lần 3 của khách hàng.

select 
		customer_id,
		order_id,
		order_purchase_timestamp,
		ROW_NUMBER() over (partition by customer_id order by order_purchase_timestamp) as row_num
from olist_orders_dataset

-- Trung bình doanh thu theo phương thức thanh toán và category.

select 
		op.payment_type,
		p.product_category_name,
		AVG(op.payment_value) as avg_revenue
from olist_order_payments_dataset op
join olist_order_items_dataset oi
on op.order_id = oi.order_id
join olist_products_dataset p
on oi.product_id = p.product_id
group by op.payment_type,
		p.product_category_name
order by AVG(op.payment_value) desc

-----------------------------------------------------------------------
with cte_price_item as 
(
select 
		order_id,
		SUM(price) as order_item_total
from olist_order_items_dataset
group by order_id
),
item_revenue as 
(
select 
		oi.order_id,
		oi.product_id,
		oi.price,
		op.payment_type,
		op.payment_value,
		oi.price/pr.order_item_total as revenue_ratio

from olist_order_items_dataset oi
join cte_price_item pr
on oi.order_id = pr.order_id
join olist_order_payments_dataset op
on oi.order_id = op.order_id
)
select 
		item_revenue.payment_type,
		olist_products_dataset.product_category_name,
		AVG( item_revenue.payment_value * item_revenue.revenue_ratio) as avg_revenue

from item_revenue
join olist_products_dataset
on item_revenue.product_id = olist_products_dataset.product_id
group by 
		item_revenue.payment_type,
		olist_products_dataset.product_category_name
order by AVG( item_revenue.payment_value * item_revenue.revenue_ratio) desc

-- Xác định các seller có tỉ lệ hủy đơn cao nhất.
-- order_id (canceled)/ order_id(total)

with cte_order as 
(
select 
		oi.seller_id,
		COUNT(distinct o.order_id) as num_order
from olist_orders_dataset o
join olist_order_items_dataset oi
on o.order_id = oi.order_id
group by oi.seller_id
),
cte_canceled_order as 
(
select 
		oi.seller_id,
		COUNT(distinct o.order_id) as num_canceled_order
from olist_orders_dataset o
join olist_order_items_dataset oi
on o.order_id = oi.order_id
where o.order_status = 'canceled'
group by oi.seller_id
)
select 
		cte_order.seller_id,
		cte_order.num_order,
		ISNULL(cte_canceled_order.num_canceled_order,0) as num_canceled_order,
		CAST(
				ISNULL(cte_canceled_order.num_canceled_order,0)*1.0
				/ nullif(cte_order.num_order,0)
				as decimal(10,2)) as cancel_rate

from cte_order 
left join cte_canceled_order 
on cte_order.seller_id = cte_canceled_order.seller_id
order by cancel_rate

--6. Tính review trung bình theo từng category.
with cte_order_product as 
(
select  distinct
		oi.order_id,
		p.product_category_name
		
from olist_order_items_dataset oi
join olist_products_dataset p
on oi.product_id = p.product_id
)
select 
		co.product_category_name,
		cast(AVG(r.review_score) as decimal(10,2)) as avg_score
from cte_order_product co
join olist_order_reviews_dataset r
on co.order_id = r.order_id
group by co.product_category_name
order by avg_score

--  Lọc ra các sản phẩm chưa từng được bán.
select 
		p.product_id,
		p.product_category_name
from olist_products_dataset p
left join olist_order_items_dataset oi
on p.product_id = oi.product_id
where oi.product_id is null

-- Tính tỉ lệ đơn được giao đúng hạn (delivered < estimated_delivery_date).

select *
from olist_orders_dataset
where order_status != 'delivered' 

--------------------------------
-- Doanh thu & số đơn biến động theo tháng ra sao?
select 
		FORMAT(o.order_purchase_timestamp, 'yyyy-MM') as order_month,
		COUNT(distinct o.order_id) as total_order,
		SUM(oi.price + oi.freight_value) as total_revenue
from olist_orders_dataset o
join olist_order_items_dataset oi
on o.order_id = oi.order_id
where o.order_status = 'delivered'
group by FORMAT(o.order_purchase_timestamp, 'yyyy-MM')
order by FORMAT(o.order_purchase_timestamp, 'yyyy-MM') 

--------------------------------
-- Category nào bán nhiều nhưng doanh thu thấp?
select 
		p.product_category_name,
		COUNT(distinct oi.product_id) as num_order,
		SUM(oi.price) as total_revenue,
		AVG(oi.price) avg_revenue
from olist_order_items_dataset oi
join olist_products_dataset p
on oi.product_id = p.product_id
group by p.product_category_name
order by COUNT(distinct oi.product_id) desc

--------------------------------
-- Khách có mua lại không?

select 
		num_customer,
		COUNT(*) as count_customer
from
(
select 
		customer_unique_id,
		COUNT(distinct o.order_id) num_customer
		
from olist_orders_dataset o
join olist_customers_dataset c
on o.customer_id = c.customer_id
where order_status = 'delivered'
group by customer_unique_id
) t
group by num_customer
order by num_customer

----------------------------------------------------------------
--Giao trễ ảnh hưởng review thế nào?
select 
		delivered_time,
		COUNT(distinct o.order_id) as num_order,
		AVG(r.review_score) as avg_score
from
(
select 
		o.order_id,
		case
			when DATEDIFF(day, o.order_estimated_delivery_date,o.order_delivered_customer_date) > 0 
			then 'Late'
			else 'On Time'
		end as delivered_time
from olist_orders_dataset o
where order_status = 'delivered'
) d
join olist_orders_dataset o
on d.order_id = o.order_id
join olist_order_reviews_dataset r
on d.order_id = r.order_id
group by delivered_time

--------------------------------------------------------------------
-- Seller nào tạo ra phần lớn doanh thu?
select	top 5
		oi.seller_id,
		SUM(op.payment_value) as total_revenue
from olist_order_items_dataset oi
join olist_order_payments_dataset op
on oi.order_id = op.order_id
group by oi.seller_id
order by SUM(op.payment_value) desc

-- Payment method nào phổ biến và tiềm ẩn rủi ro?
select 
		payment_type,
		count(distinct o.order_id) as num_order, 
		sum(payment_value) as total_revenue
from olist_order_payments_dataset op
join olist_orders_dataset o
on op.order_id = o.order_id
group by payment_type
order by count(distinct o.order_id) desc

-- Khu vực nào doanh thu cao nhưng giao hàng chậm?
select 
		c.customer_id, c.customer_city,
		COUNT(distinct o.order_id) as num_order,
		SUM(oi.price + oi.freight_value) as total_revenue,
		AVG(datediff(day, o.order_purchase_timestamp, o.order_delivered_customer_date)) as avg_delivered_date 

from olist_orders_dataset o
join olist_customers_dataset c
on o.customer_id = c.customer_id
join olist_order_items_dataset oi
on o.order_id = oi.order_id
group by c.customer_id, c.customer_city
having AVG(datediff(day, o.order_purchase_timestamp, o.order_delivered_customer_date)) is not null
order by SUM(oi.price + oi.freight_value) desc

-- Analyze overall sales performance and trends
select 
		FORMAT(o.order_purchase_timestamp,'yyyy-MM') as order_month,
		COUNT(distinct o.order_id) as num_order,
		SUM(oi.price + oi.freight_value) as total_revenue,
		SUM(oi.price + oi.freight_value)/COUNT(distinct o.order_id)  as avg_order_value

from olist_orders_dataset o
join olist_order_items_dataset oi
on o.order_id = oi.order_id
group by FORMAT(o.order_purchase_timestamp,'yyyy-MM')
order by order_month

-- Understand customer behavior and retention
select 
		num_order,
		COUNT(*)  as num_customer
from
(
select 
		c.customer_id,
		COUNT(distinct o.order_id) num_order

from olist_orders_dataset o
join olist_customers_dataset c
on o.customer_id = c.customer_id
where o.order_status = 'delivered'
group by c.customer_id
) a
group by num_order
order by num_order

-- Identify high- and low-performing product categories
select 
		p.product_category_name,
		COUNT(distinct o.order_id) num_order,
		SUM(oi.price) as total_revenue,
		AVG(oi.price) as avg_price
from olist_orders_dataset o 
join olist_order_items_dataset oi
on o.order_id = oi.order_id
join olist_products_dataset p
on oi.product_id = p.product_id
where o.order_status = 'delivered' and p.product_category_name is not null
group by p.product_category_name
order by total_revenue

-- Evaluate payment methods and potential risks
-- Payment distribution
select 
		p.payment_value,
		COUNT(distinct o.order_id) num_order,
		SUM(p.payment_value) as total_revenue
from olist_order_payments_dataset p
join olist_orders_dataset o
on p.order_id = p.order_id
group by p.payment_value

-- Payment & cancellation risk
select 
		p.payment_type,
		COUNT(distinct o.order_id) num_order,
		SUM( case when o.order_status = 'canceled' then 1 else 0 end) as canceled_order

from olist_order_payments_dataset p
join olist_orders_dataset o
on p.order_id = o.order_id
group by p.payment_type

-- Assess regional performance and logistics efficiency
select 
		c.customer_state,
		COUNT(distinct o.order_id) as num_order,
		SUM(oi.price + oi.freight_value) as total_revenue,
		AVG(datediff(day, o.order_purchase_timestamp, order_delivered_customer_date)) as avg_delivered_days

from olist_orders_dataset o
join olist_customers_dataset c
on o.customer_id = c.customer_id
join olist_order_items_dataset oi
on o.order_id = oi.order_id
where o.order_status = 'delivered'
group by c.customer_state
order by total_revenue desc

-- Measure seller performance and revenue concentration
SELECT
    oi.seller_id,
    COUNT(DISTINCT oi.order_id) AS total_orders,
    SUM(oi.price) AS total_revenue
FROM olist_order_items_dataset oi
JOIN olist_orders_dataset o
    ON oi.order_id = o.order_id
WHERE o.order_status = 'delivered'
GROUP BY oi.seller_id
ORDER BY total_revenue DESC;

----------------------------------------------
select 
		AVG(r.review_score) as avg_score
from olist_order_reviews_dataset r
join olist_orders_dataset o
on r.order_id = o.order_id

----REVENUE BY CUSTOMER TYPE
-- Khách mua lại có giá trị hơn không?
WITH customer_orders AS (
    SELECT
        c.customer_unique_id,
        COUNT(DISTINCT o.order_id) AS order_count,
        SUM(oi.price + oi.freight_value) AS total_revenue
    FROM olist_orders_dataset o
    JOIN olist_customers_dataset c
        ON o.customer_id = c.customer_id
    JOIN olist_order_items_dataset oi
        ON o.order_id = oi.order_id
    WHERE o.order_status = 'delivered'
    GROUP BY c.customer_unique_id
)
SELECT
    CASE
        WHEN order_count = 1 THEN 'One-time'
        ELSE 'Returning'
    END AS customer_type,
    COUNT(*) AS number_of_customers,
    SUM(total_revenue) AS total_revenue,
    AVG(total_revenue) AS avg_revenue_per_customer
FROM customer_orders
GROUP BY
    CASE
        WHEN order_count = 1 THEN 'One-time'
        ELSE 'Returning'
    END;

-- customer lifetime value
select 
		c.customer_id,
		COUNT(distinct o.order_id) as num_order,
		SUM(oi.price + oi.freight_value) as total_revenue
from olist_orders_dataset o
join olist_customers_dataset c
on o.customer_id = c.customer_id
join olist_order_items_dataset oi
on o.order_id = oi.order_id
where o.order_status = 'delivered'
group by c.customer_id
order by COUNT(distinct o.order_id) desc
-- 
select 
		p.product_category_name,
		COUNT(distinct o.customer_id) as num_customer
from olist_orders_dataset o
join olist_order_items_dataset oi
on o.order_id = oi.order_id
join olist_products_dataset p
on oi.product_id = p.product_id
where p.product_category_name is not null
group by p.product_category_name

------------------------------------------------------
-- – On-time Delivery Rate (%)
select 
		CAST(
		100.0* sum(case 
			when o.order_delivered_customer_date <= o.order_estimated_delivery_date then 1 else 0 end)
			/ COUNT(*) as decimal(10,2)
			) as ontime_estimate 

from olist_orders_dataset o
where o.order_status = 'delivered'


-- AVG DELIVERY DAYS BY REGION
select 
		c.customer_state,
		AVG(datediff(day, o.order_purchase_timestamp, o.order_delivered_customer_date)) as avg_date_delivery

from olist_orders_dataset o
join olist_customers_dataset c
on o.customer_id = c.customer_id
group by c.customer_state

-- FREIGHT COST VS DELIVERY TIME
select 
		DATEDIFF(day, o.order_purchase_timestamp, o.order_delivered_customer_date) as delivery_date,
		sum(oi.freight_value) as total_revenue
from olist_orders_dataset o
join olist_order_items_dataset oi
on o.order_id = oi.order_id
where o.order_status = 'delivered' and DATEDIFF(day, o.order_purchase_timestamp, o.order_delivered_customer_date) is not null
group by DATEDIFF(day, o.order_purchase_timestamp, o.order_delivered_customer_date)
order by DATEDIFF(day, o.order_purchase_timestamp, o.order_delivered_customer_date)

-- active seller
select 
		COUNT(distinct s.seller_id) as num_seller
from olist_sellers_dataset s
join olist_order_items_dataset oi
on s.seller_id = oi.seller_id
join olist_orders_dataset o
on oi.order_id = o.order_id
where o.order_status = 'delivered'

-- customer purchase from september to november
with cte_date_month as 
(
select	
		order_id,
		DATEPART(MONTH, order_purchase_timestamp) as [month],
		DATEPART(year, order_purchase_timestamp) as [year]
from olist_orders_dataset
where DATEPART(MONTH, order_purchase_timestamp) in (9,10,11)
)
select 
		c.product_category_name_english,
		COUNT([month]) as num_product
from olist_order_items_dataset oi
join #category_name c
on oi.product_id = c.product_id
join cte_date_month d
on oi.order_id = d.order_id
group by c.product_category_name_english
order by COUNT([month])  desc

--- number of order per review score
select 
		count(r.review_score) as num_order,
		c.product_category_name_english
from olist_order_reviews_dataset r
join olist_order_items_dataset oi
on r.order_id = oi.order_id
join #category_name c
on oi.product_id = c.product_id
where r.review_score = 1
group by c.product_category_name_english
order by count(r.review_score) desc

--
with cte_date_month as 
(
select	
		order_id,
		DATEPART(MONTH, order_purchase_timestamp) as [month],
		DATEPART(year, order_purchase_timestamp) as [year]
from olist_orders_dataset
where DATEPART(MONTH, order_purchase_timestamp) in (9,10,11)
),
cte_date_diff as 
(
select
		datediff(day,order_purchase_timestamp, order_delivered_customer_date)  as date_diff
from olist_orders_dataset o
join cte_date_month d
on o.order_id = d.order_id
where datediff(day,order_purchase_timestamp, order_delivered_customer_date) is not null
)
select AVG(date_diff) as avg_date
from cte_date_diff

-----------------------------------------------------------------
-- canceled order by product category
select *
from #category_name

select 
		c.product_category_name_english,
		COUNT(o.order_status) as num_order
from olist_orders_dataset o
join olist_order_items_dataset oi
on o.order_id = oi.order_id
join #category_name c
on oi.product_id = c.product_id
where o.order_status = 'canceled'
group by c.product_category_name_english
order by COUNT(o.order_status) desc