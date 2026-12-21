
CREATE TABLE user_events(
event_id INT,
user_id INT,
event_type	VARCHAR(50),
event_date DATE,
product_id	INT,
amount DECIMAL(10,2),
traffic_source	VARCHAR(50)
);

SELECT * FROM user_events;

SELECT event_id FROM user_events
WHERE event_id IS NULL

SELECT event_type, COUNT( event_type) 
FROM user_events 
GROUP BY event_type
ORDER BY COUNT(event_type) DESC

--Event funnel Analysis 
WITH funnel_stages AS (
SELECT

	COUNT(DISTINCT CASE WHEN event_type ='page_view' THEN user_id END) AS stage_1_view,
	COUNT(DISTINCT CASE WHEN event_type ='add_to_cart' THEN user_id END) AS stage_2_cart,
	COUNT(DISTINCT CASE WHEN event_type = 'checkout_start' THEN user_id END) AS stage_3_checkout,
	COUNT(DISTINCT CASE WHEN event_type ='payment_info' THEN user_id END) AS stage_4_payment,
	COUNT(DISTINCT CASE WHEN event_type ='purchase' THEN user_id END) AS stage_5_purchase
FROM user_events
WHERE event_date >= (SELECT MAX(event_date) FROM user_events) - INTERVAL '30 DAYS'
)
 -- SELECT * FROM funnel_stages;

SELECT

 ROUND(stage_2_cart *100/stage_1_view) AS view_to_cart_rate ,
 ROUND(stage_3_checkout*100/stage_2_cart) AS cart_to_checkout_rate, 
 ROUND(stage_4_payment*100/stage_3_checkout) AS checkout_to_payment_rate ,
 ROUND(stage_5_purchase*100/stage_4_payment) AS payment_to_purchase_rate,
 ROUND(stage_5_purchase*100/stage_1_view) AS view_to_purchase_rate
 FROM funnel_stages;

-- Source funnel Analysis
WITH source_funnel AS (
SELECT
	traffic_source,
	COUNT(DISTINCT CASE WHEN event_type ='page_view' THEN user_id END) AS view,
	COUNT(DISTINCT CASE WHEN event_type ='add_to_cart' THEN user_id END) AS cart,
	COUNT(DISTINCT CASE WHEN event_type = 'checkout_start' THEN user_id END) AS checkout,
	COUNT(DISTINCT CASE WHEN event_type ='payment_info' THEN user_id END) AS payment,
	COUNT(DISTINCT CASE WHEN event_type ='purchase' THEN user_id END) AS purchase
FROM user_events

WHERE event_date >= (SELECT MAX(event_date) FROM user_events) - INTERVAL '30 DAYS'
GROUP BY traffic_source
)
-- SELECT * FROM source_funnel;


 SELECT
 traffic_source,
 view,cart,purchase,
	 ROUND(cart*100/view) AS cart_conversion_rate,
	 ROUND(purchase*100/view) AS purchase_conversion_rate,
	 ROUND(purchase*100/cart) AS cart_to_purchase_conversion_rate
 FROM source_funnel
ORDER BY purchase DESC;

-- Users funnel Analysis
with user_journey AS (
 SELECT 
	user_id,
	MIN(CASE WHEN event_type = 'page_view' THEN event_date END) AS view_time,
	MIN(CASE WHEN event_type = 'add_to_cart' THEN event_date END) AS cart_time,
	MIN(CASE WHEN event_type = 'purchase' THEN event_date END) AS purchase_time
FROM user_events
WHERE event_date >= (SELECT MAX(event_date) FROM user_events) - INTERVAL '30 DAYS'
GROUP BY user_id
HAVING MIN(CASE WHEN event_type >= 'purchase' THEN event_date END) IS NOT NULL

)

 SELECT
    ROUND(
        AVG(EXTRACT(EPOCH FROM (cart_time::timestamp - view_time::timestamp)) / 60.0)::numeric,
        2
    ) AS avg_view_to_cart_min,

    ROUND(
        AVG(EXTRACT(EPOCH FROM (purchase_time::timestamp - cart_time::timestamp)) / 60.0)::numeric,
        2
    ) AS avg_cart_to_purchase_min,

    ROUND(
        AVG(EXTRACT(EPOCH FROM (purchase_time::timestamp - view_time::timestamp)) / 60.0)::numeric,
        2
    ) AS avg_view_to_purchase_min
FROM user_journey;

-- Revenue funnel Analysis
WITH funnel_revenue AS(
 SELECT 
 	COUNT(DISTINCT CASE WHEN event_type = 'page_view' THEN user_id END) AS total_visitors,
	COUNT(DISTINCT CASE WHEN event_type = 'purchase' THEN user_id END) AS total_buyers,
	SUM(CASE WHEN event_type = 'purchase' THEN amount END) AS total_revenue,
	COUNT(CASE WHEN event_type = 'purchase' THEN 1 END) AS total_orders
FROM user_events
WHERE event_date >= (SELECT MAX(event_date) FROM user_events) - INTERVAL '30 DAYS'

)
SELECT
 total_visitors,
 total_buyers,
 total_revenue,
 total_orders,
 total_revenue / total_orders AS total_order_value,
 total_revenue / total_buyers AS revenue_per_buyer,
 total_revenue / total_visitors AS revenue_per_visitor 
FROM funnel_revenue