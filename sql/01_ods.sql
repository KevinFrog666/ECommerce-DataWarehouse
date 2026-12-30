-- 保留原始 JSON 行，避免解析失败的记录在采集阶段消失。
CREATE EXTERNAL TABLE IF NOT EXISTS ods_log(line STRING) STORED AS TEXTFILE LOCATION '/raw/events';
CREATE TABLE IF NOT EXISTS ods_users USING json LOCATION '/raw/users';
CREATE TABLE IF NOT EXISTS ods_products USING json LOCATION '/raw/products';
CREATE TABLE IF NOT EXISTS ods_categories USING json LOCATION '/raw/categories';
CREATE OR REPLACE TEMP VIEW parsed AS
SELECT ev.*,row_number() over(partition by ev.event_id order by line) rn
FROM (SELECT line,from_json(line,'event_id STRING,user_id BIGINT,product_id BIGINT,behavior_type STRING,event_time STRING,session_id STRING,order_id STRING,price DECIMAL(12,2),quantity INT') ev FROM ods_log);
