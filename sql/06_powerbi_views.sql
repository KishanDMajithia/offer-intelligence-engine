-- ============================================================
-- 06_powerbi_views.sql
-- Stable objects for Power BI.
-- ============================================================

USE digital_offer_analytics;

CREATE OR REPLACE VIEW vw_pbi_offer_history AS
SELECT * FROM fact_offer_history;

CREATE OR REPLACE VIEW vw_pbi_campaign AS
SELECT * FROM dim_campaign;

CREATE OR REPLACE VIEW vw_pbi_coupon AS
SELECT * FROM dim_coupon_profile;

CREATE OR REPLACE VIEW vw_pbi_customer AS
SELECT p.customer_id, p.transaction_rows, p.active_shopping_days,
       p.unique_items_bought, p.total_quantity, p.total_sales_value,
       p.avg_transaction_row_value, p.other_discount_magnitude,
       p.coupon_discount_magnitude, p.rows_with_coupon_discount,
       p.first_transaction_date, p.last_transaction_date,
       CASE WHEN d.customer_id IS NULL THEN 0 ELSE 1 END demographic_available,
       d.age_range, d.marital_status, d.rented, d.family_size,
       d.no_of_children, d.income_bracket
FROM dim_customer_lifetime_profile p
LEFT JOIN customer_demographics d ON p.customer_id=d.customer_id;

CREATE OR REPLACE VIEW vw_pbi_offer_features AS
SELECT * FROM mart_offer_features WHERE source_set='train';

CREATE OR REPLACE VIEW vw_pbi_category_profile AS
SELECT * FROM customer_category_profile;

CREATE OR REPLACE VIEW vw_pbi_coupon_category AS
SELECT * FROM bridge_coupon_category;

CREATE OR REPLACE VIEW vw_pbi_transactions AS
SELECT t.transaction_row_id, t.transaction_date, t.customer_id, t.item_id,
       t.quantity, t.selling_price, t.other_discount, t.coupon_discount,
       i.brand, i.brand_type, i.category
FROM customer_transaction_data t
JOIN item_data i ON t.item_id=i.item_id;

CREATE OR REPLACE VIEW vw_pbi_data_quality AS
SELECT * FROM dq_summary;

SELECT 'Power BI views created.' status;
