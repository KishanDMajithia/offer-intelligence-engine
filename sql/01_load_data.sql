-- ============================================================
-- 01_load_data.sql
-- Replace C:/CHANGE_ME/... with your local repository path.
-- Use forward slashes in Windows SQL paths.
-- ============================================================

USE digital_offer_analytics;

-- If necessary, enable as root/admin then reconnect Workbench:
-- SET GLOBAL local_infile = 1;

LOAD DATA LOCAL INFILE 'C:/CHANGE_ME/digital-retail-offer-intelligence/data/raw/train.csv'
INTO TABLE train
FIELDS TERMINATED BY ',' ENCLOSED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 LINES
(id, campaign_id, coupon_id, customer_id, redemption_status);

LOAD DATA LOCAL INFILE 'C:/CHANGE_ME/digital-retail-offer-intelligence/data/raw/test.csv'
INTO TABLE test
FIELDS TERMINATED BY ',' ENCLOSED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 LINES
(id, campaign_id, coupon_id, customer_id);

-- Source campaign dates are dd/mm/yy, so parse explicitly.
LOAD DATA LOCAL INFILE 'C:/CHANGE_ME/digital-retail-offer-intelligence/data/raw/campaign_data.csv'
INTO TABLE campaign_data
FIELDS TERMINATED BY ',' ENCLOSED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 LINES
(campaign_id, campaign_type, @start_date, @end_date)
SET start_date = STR_TO_DATE(TRIM(@start_date), '%d/%m/%y'),
    end_date   = STR_TO_DATE(TRIM(@end_date), '%d/%m/%y');

LOAD DATA LOCAL INFILE 'C:/CHANGE_ME/digital-retail-offer-intelligence/data/raw/coupon_item_mapping.csv'
INTO TABLE coupon_item_mapping
FIELDS TERMINATED BY ',' ENCLOSED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 LINES
(coupon_id, item_id);

-- Empty demographic strings become SQL NULL.
LOAD DATA LOCAL INFILE 'C:/CHANGE_ME/digital-retail-offer-intelligence/data/raw/customer_demographics.csv'
INTO TABLE customer_demographics
FIELDS TERMINATED BY ',' ENCLOSED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 LINES
(customer_id, @age_range, @marital_status, @rented, @family_size, @no_of_children, @income_bracket)
SET age_range      = NULLIF(TRIM(@age_range), ''),
    marital_status = NULLIF(TRIM(@marital_status), ''),
    rented         = NULLIF(TRIM(@rented), ''),
    family_size    = NULLIF(TRIM(@family_size), ''),
    no_of_children = NULLIF(TRIM(@no_of_children), ''),
    income_bracket = NULLIF(TRIM(@income_bracket), '');

LOAD DATA LOCAL INFILE 'C:/CHANGE_ME/digital-retail-offer-intelligence/data/raw/item_data.csv'
INTO TABLE item_data
FIELDS TERMINATED BY ',' ENCLOSED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 LINES
(item_id, brand, brand_type, category);

-- Source transaction dates are yyyy-mm-dd.
LOAD DATA LOCAL INFILE 'C:/CHANGE_ME/digital-retail-offer-intelligence/data/raw/customer_transaction_data.csv'
INTO TABLE customer_transaction_data
FIELDS TERMINATED BY ',' ENCLOSED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 LINES
(@transaction_date, customer_id, item_id, quantity, selling_price, other_discount, coupon_discount)
SET transaction_date = STR_TO_DATE(TRIM(@transaction_date), '%Y-%m-%d');

SELECT 'train' table_name, COUNT(*) row_count FROM train
UNION ALL SELECT 'test', COUNT(*) FROM test
UNION ALL SELECT 'campaign_data', COUNT(*) FROM campaign_data
UNION ALL SELECT 'coupon_item_mapping', COUNT(*) FROM coupon_item_mapping
UNION ALL SELECT 'customer_demographics', COUNT(*) FROM customer_demographics
UNION ALL SELECT 'customer_transaction_data', COUNT(*) FROM customer_transaction_data
UNION ALL SELECT 'item_data', COUNT(*) FROM item_data;

-- Expected:
-- train                         78,369
-- test                          50,226
-- campaign_data                    28
-- coupon_item_mapping           92,663
-- customer_demographics            760
-- customer_transaction_data  1,324,566
-- item_data                     74,066

-- IF LOAD DATA LOCAL INFILE FAILS:
-- MySQL Workbench -> right-click table -> Table Data Import Wizard.
-- Prefer LOAD DATA when possible because it makes the project reproducible.


SELECT
    (SELECT COUNT(*) FROM train) AS train_rows,
    (SELECT COUNT(*) FROM test) AS test_rows,
    (SELECT COUNT(*) FROM campaign_data) AS campaign_rows,
    (SELECT COUNT(*) FROM coupon_item_mapping) AS coupon_mapping_rows,
    (SELECT COUNT(*) FROM customer_demographics) AS demographic_rows,
    (SELECT COUNT(*) FROM customer_transaction_data) AS transaction_rows,
    (SELECT COUNT(*) FROM item_data) AS item_rows;
