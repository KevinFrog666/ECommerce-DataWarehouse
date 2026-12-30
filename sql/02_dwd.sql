-- 先按事件去重，再分类。每条错误只归入一个原因。
CREATE OR REPLACE TEMP VIEW checked AS
SELECT p.*,CASE
 WHEN rn>1 THEN 'duplicate'
 WHEN user_id IS NULL THEN 'missing_user'
 WHEN p.price IS NULL OR p.price<=0 THEN 'bad_price'
 WHEN to_timestamp(event_time) IS NULL THEN 'bad_time'
 WHEN event_id IS NULL OR session_id IS NULL OR quantity IS NULL OR quantity<=0
 OR behavior_type IS NULL OR behavior_type NOT IN ('impression','click','view','cart','favorite','order','payment')
 OR (behavior_type IN ('order','payment') AND order_id IS NULL) THEN 'bad_field'
 WHEN u.user_id IS NULL OR g.product_id IS NULL OR c.category_id IS NULL THEN 'missing_dimension'
 ELSE 'valid' END reason
FROM parsed p LEFT JOIN ods_users u USING(user_id)
LEFT JOIN ods_products g USING(product_id) LEFT JOIN ods_categories c USING(category_id);
CACHE TABLE checked;
CREATE TABLE dwd_reject USING parquet AS SELECT * FROM checked WHERE reason<>'valid';
CREATE TABLE dwd_user USING parquet AS SELECT * FROM ods_users;
CREATE TABLE dwd_product USING parquet AS SELECT product_id,product_name,category_id,cast(price as decimal(12,2)) price FROM ods_products;
CREATE TABLE dwd_category USING parquet AS SELECT * FROM ods_categories;
CREATE TABLE dwd_event USING parquet PARTITIONED BY (dt) AS
SELECT /*+ REPARTITION(dt) */ event_id,user_id,product_id,behavior_type,to_timestamp(event_time) ts,session_id,order_id,price,quantity,to_date(event_time) dt
FROM checked WHERE reason='valid';
UNCACHE TABLE checked;
CREATE TABLE dwd_date USING parquet AS SELECT DISTINCT dt,month(dt) month_no,dayofweek(dt) weekday_no FROM dwd_event;
CREATE TABLE dwd_wide USING parquet PARTITIONED BY (dt) AS
SELECT /*+ REPARTITION(dt) */ e.*,u.province,u.device_type,g.product_name,g.category_id,c.category_name,e.price*e.quantity amount
FROM dwd_event e JOIN dwd_user u ON e.user_id=u.user_id
JOIN dwd_product g ON e.product_id=g.product_id JOIN dwd_category c ON c.category_id=g.category_id;
CREATE TABLE dwd_orders USING parquet AS SELECT * FROM dwd_wide WHERE behavior_type='order';
CREATE TABLE dwd_payment USING parquet AS SELECT * FROM dwd_wide WHERE behavior_type='payment';
