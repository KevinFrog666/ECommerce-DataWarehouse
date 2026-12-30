-- 宽表按用户、品类与会话聚合，保留可追溯的点击和支付时间。
CREATE TABLE dws_session USING parquet AS
SELECT dt,user_id,category_id,session_id,
 count_if(behavior_type='impression') impressions,count_if(behavior_type='click') clicks,
 min(if(behavior_type='click',ts,null)) first_click,
 max(if(behavior_type='payment',ts,null)) last_pay,
 count(distinct if(behavior_type='payment',order_id,null)) payments,
 sum(if(behavior_type='payment',amount,0)) gmv
FROM dwd_wide GROUP BY dt,user_id,category_id,session_id;
CREATE TABLE dws_user_day USING parquet AS
SELECT dt,user_id,sum(payments) payments,sum(gmv) gmv FROM dws_session GROUP BY dt,user_id;
CREATE TABLE dws_first USING parquet AS SELECT user_id,min(dt) first_dt FROM dws_user_day GROUP BY user_id;
CREATE TABLE dws_category_user USING parquet AS
SELECT dt,category_id,user_id,sum(impressions) impressions,sum(clicks) clicks,sum(payments) payments,
 max(if(last_pay>first_click,1,0)) converted,sum(gmv) gmv FROM dws_session GROUP BY dt,category_id,user_id;
