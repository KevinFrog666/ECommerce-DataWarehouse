CREATE TABLE ads_daily USING parquet AS
SELECT dt,count(*) dau,count_if(first_dt=dt) fresh,sum(payments) orders,sum(gmv) gmv,count_if(payments>0) buyers
FROM dws_user_day JOIN dws_first USING(user_id) GROUP BY dt;
-- 分母为零或观察窗口未结束的留存为 NULL。按人去重后再连接。
CREATE TABLE ads_retention USING parquet AS
SELECT first_dt dt,count(*) cohort,count(n.user_id) kept1,count(w.user_id) kept7,
 if(date_add(first_dt,1)<=max(last_dt),count(n.user_id)/count(*),null) d1,
 if(date_add(first_dt,7)<=max(last_dt),count(w.user_id)/count(*),null) d7
FROM dws_first f CROSS JOIN (SELECT max(dt) last_dt FROM dws_user_day) m
LEFT JOIN dws_user_day n ON f.user_id=n.user_id AND n.dt=date_add(first_dt,1)
LEFT JOIN dws_user_day w ON f.user_id=w.user_id AND w.dt=date_add(first_dt,7) GROUP BY first_dt;
-- 整月复购先跨日按人合并，避免把每日比例取平均。
CREATE TABLE ads_category USING parquet AS
WITH people AS (SELECT category_id,user_id,sum(impressions) im,sum(clicks) cl,max(converted) cv,sum(payments) pay,sum(gmv) gm
 FROM dws_category_user GROUP BY category_id,user_id)
SELECT category_id,category_name,sum(im) impressions,sum(cl) clicks,count_if(cl>0) clickers,sum(cv) converts,
 count_if(pay>0) buyers,count_if(pay>=2) repeats,sum(gm) gmv,
 sum(cl)/nullif(sum(im),0) ctr,sum(cv)/nullif(count_if(cl>0),0) cvr,
 count_if(pay>=2)/nullif(count_if(pay>0),0) repurchase
FROM people JOIN dwd_category USING(category_id) GROUP BY category_id,category_name;
CREATE TABLE ads_funnel USING parquet AS SELECT dt,behavior_type,count(*) events FROM dwd_event GROUP BY dt,behavior_type;
CREATE TABLE ads_product USING parquet AS SELECT dt,product_id,product_name,sum(amount) gmv,count(*) orders FROM dwd_payment GROUP BY dt,product_id,product_name;
CREATE TABLE ads_province USING parquet AS SELECT dt,province,sum(amount) gmv FROM dwd_payment GROUP BY dt,province;
CREATE TABLE ads_device USING parquet AS SELECT dt,device_type,count(distinct user_id) users FROM dwd_wide GROUP BY dt,device_type;
CREATE TABLE ads_hour USING parquet AS SELECT dt,hour(ts) hr,count(*) events FROM dwd_event GROUP BY dt,hour(ts);
CREATE TABLE ads_quality USING parquet AS SELECT reason,count(*) records FROM dwd_reject GROUP BY reason UNION ALL SELECT 'valid',count(*) FROM dwd_event;
