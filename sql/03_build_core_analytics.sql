-- ============================================================
-- 03_build_core_analytics.sql
-- Reusable dimensions, profiles and historical offer fact.
-- ============================================================

USE digital_offer_analytics;

DROP TABLE IF EXISTS dim_campaign;
CREATE TABLE dim_campaign AS
SELECT campaign_id, campaign_type, start_date, end_date,
       DATEDIFF(end_date, start_date) + 1 AS campaign_duration_days,
       CASE
         WHEN campaign_id IN (SELECT DISTINCT campaign_id FROM train)
           THEN 'Historical / Train'
         WHEN campaign_id IN (SELECT DISTINCT campaign_id FROM test)
           THEN 'Future / Test'
         ELSE 'Unassigned'
       END AS dataset_role
FROM campaign_data;
ALTER TABLE dim_campaign ADD PRIMARY KEY (campaign_id);

-- Coupon breadth/profile.
DROP TABLE IF EXISTS dim_coupon_profile;
CREATE TABLE dim_coupon_profile AS
SELECT m.coupon_id,
       COUNT(DISTINCT m.item_id) eligible_item_count,
       COUNT(DISTINCT i.brand) eligible_brand_count,
       COUNT(DISTINCT i.category) eligible_category_count,
       SUM(i.brand_type='Established') established_item_mappings,
       SUM(i.brand_type='Local') local_item_mappings
FROM coupon_item_mapping m
LEFT JOIN item_data i ON m.item_id=i.item_id
GROUP BY m.coupon_id;
ALTER TABLE dim_coupon_profile ADD PRIMARY KEY (coupon_id);

-- Bridge for category analysis.
DROP TABLE IF EXISTS bridge_coupon_category;
CREATE TABLE bridge_coupon_category AS
SELECT DISTINCT m.coupon_id, i.category
FROM coupon_item_mapping m
JOIN item_data i ON m.item_id=i.item_id;
ALTER TABLE bridge_coupon_category
  ADD INDEX idx_bcc_coupon (coupon_id),
  ADD INDEX idx_bcc_category (category);

-- Full-history customer profile: DESCRIPTIVE ONLY.
-- Do not use as an ML predictor because it can include future transactions.
-- Explicit schema avoids MySQL CTAS precision/truncation warnings.
DROP TABLE IF EXISTS dim_customer_lifetime_profile;

CREATE TABLE dim_customer_lifetime_profile (
    customer_id INT NOT NULL,
    transaction_rows BIGINT NOT NULL,
    active_shopping_days INT NOT NULL,
    unique_items_bought INT NOT NULL,
    total_quantity DECIMAL(20,2),
    total_sales_value DECIMAL(20,2),
    avg_transaction_row_value DECIMAL(20,6),
    other_discount_magnitude DECIMAL(20,2),
    coupon_discount_magnitude DECIMAL(20,2),
    rows_with_coupon_discount BIGINT NOT NULL,
    first_transaction_date DATE,
    last_transaction_date DATE,
    PRIMARY KEY (customer_id)
);

INSERT INTO dim_customer_lifetime_profile (
    customer_id,
    transaction_rows,
    active_shopping_days,
    unique_items_bought,
    total_quantity,
    total_sales_value,
    avg_transaction_row_value,
    other_discount_magnitude,
    coupon_discount_magnitude,
    rows_with_coupon_discount,
    first_transaction_date,
    last_transaction_date
)
SELECT
    customer_id,
    COUNT(*) AS transaction_rows,
    COUNT(DISTINCT transaction_date) AS active_shopping_days,
    COUNT(DISTINCT item_id) AS unique_items_bought,
    CAST(SUM(quantity) AS DECIMAL(20,2)) AS total_quantity,
    CAST(SUM(selling_price) AS DECIMAL(20,2)) AS total_sales_value,
    CAST(AVG(selling_price) AS DECIMAL(20,6)) AS avg_transaction_row_value,
    CAST(SUM(ABS(other_discount)) AS DECIMAL(20,2)) AS other_discount_magnitude,
    CAST(SUM(ABS(coupon_discount)) AS DECIMAL(20,2)) AS coupon_discount_magnitude,
    SUM(coupon_discount <> 0) AS rows_with_coupon_discount,
    MIN(transaction_date) AS first_transaction_date,
    MAX(transaction_date) AS last_transaction_date
FROM customer_transaction_data
GROUP BY customer_id;

-- Customer-category full-history profile for descriptive dashboarding.
DROP TABLE IF EXISTS customer_category_profile;
CREATE TABLE customer_category_profile AS
SELECT t.customer_id, i.category,
       COUNT(*) transaction_rows,
       COUNT(DISTINCT t.transaction_date) active_days,
       SUM(t.quantity) quantity,
       SUM(t.selling_price) sales_value,
       MAX(t.transaction_date) last_purchase_date
FROM customer_transaction_data t
JOIN item_data i ON t.item_id=i.item_id
GROUP BY t.customer_id, i.category;
ALTER TABLE customer_category_profile
  ADD INDEX idx_ccp_customer (customer_id),
  ADD INDEX idx_ccp_category (category);

-- Historical offer fact; grain = one train impression.
DROP TABLE IF EXISTS fact_offer_history;
CREATE TABLE fact_offer_history AS
SELECT t.id offer_id, t.campaign_id, t.coupon_id, t.customer_id,
       t.redemption_status,
       c.campaign_type, c.start_date, c.end_date, c.campaign_duration_days,
       cp.eligible_item_count, cp.eligible_brand_count, cp.eligible_category_count,
       CASE WHEN d.customer_id IS NULL THEN 0 ELSE 1 END demographic_available,
       d.age_range, d.marital_status, d.rented, d.family_size,
       d.no_of_children, d.income_bracket
FROM train t
JOIN dim_campaign c ON t.campaign_id=c.campaign_id
LEFT JOIN dim_coupon_profile cp ON t.coupon_id=cp.coupon_id
LEFT JOIN customer_demographics d ON t.customer_id=d.customer_id;
ALTER TABLE fact_offer_history
  ADD PRIMARY KEY (offer_id),
  ADD INDEX idx_foh_campaign (campaign_id),
  ADD INDEX idx_foh_coupon (coupon_id),
  ADD INDEX idx_foh_customer (customer_id);

SELECT 'Core analytics tables built.' status;
