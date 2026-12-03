-- ============================================================
-- 02_data_quality_checks.sql
-- Establish trust before analysis.
-- ============================================================

USE digital_offer_analytics;

-- 1. Row counts
SELECT 'train' table_name, COUNT(*) row_count FROM train
UNION ALL SELECT 'test', COUNT(*) FROM test
UNION ALL SELECT 'campaign_data', COUNT(*) FROM campaign_data
UNION ALL SELECT 'coupon_item_mapping', COUNT(*) FROM coupon_item_mapping
UNION ALL SELECT 'customer_demographics', COUNT(*) FROM customer_demographics
UNION ALL SELECT 'customer_transaction_data', COUNT(*) FROM customer_transaction_data
UNION ALL SELECT 'item_data', COUNT(*) FROM item_data;

-- 2. Target domain and base rate
SELECT redemption_status, COUNT(*) row_count
FROM train GROUP BY redemption_status ORDER BY redemption_status;

SELECT COUNT(*) offer_impressions,
       SUM(redemption_status) redemptions,
       ROUND(100 * AVG(redemption_status), 4) redemption_rate_pct
FROM train;
-- Expected redemptions = 729; rate ~= 0.9302%

-- 3. ID uniqueness
SELECT COUNT(*) row_count, COUNT(DISTINCT id) distinct_ids FROM train;
SELECT COUNT(*) row_count, COUNT(DISTINCT id) distinct_ids FROM test;
SELECT COUNT(*) row_count, COUNT(DISTINCT campaign_id) distinct_ids FROM campaign_data;
SELECT COUNT(*) row_count, COUNT(DISTINCT item_id) distinct_ids FROM item_data;
SELECT COUNT(*) row_count, COUNT(DISTINCT customer_id) distinct_ids FROM customer_demographics;

-- 4. Duplicate coupon-item mappings: should return zero rows.
SELECT coupon_id, item_id, COUNT(*) duplicate_count
FROM coupon_item_mapping
GROUP BY coupon_id, item_id
HAVING COUNT(*) > 1;

-- 5. Campaign date sanity: should return zero rows.
SELECT * FROM campaign_data
WHERE start_date IS NULL OR end_date IS NULL OR end_date < start_date;

-- 6. Historical vs future campaign windows.
SELECT 'train' dataset, COUNT(DISTINCT t.campaign_id) campaigns,
       MIN(c.start_date) first_start, MAX(c.start_date) last_start
FROM train t JOIN campaign_data c ON t.campaign_id = c.campaign_id
UNION ALL
SELECT 'test', COUNT(DISTINCT t.campaign_id), MIN(c.start_date), MAX(c.start_date)
FROM test t JOIN campaign_data c ON t.campaign_id = c.campaign_id;

-- 7. Referential checks: each should ideally return 0.
SELECT COUNT(*) train_campaign_missing
FROM train t LEFT JOIN campaign_data c ON t.campaign_id = c.campaign_id
WHERE c.campaign_id IS NULL;

SELECT COUNT(*) test_campaign_missing
FROM test t LEFT JOIN campaign_data c ON t.campaign_id = c.campaign_id
WHERE c.campaign_id IS NULL;

SELECT COUNT(*) mapping_item_missing
FROM coupon_item_mapping m LEFT JOIN item_data i ON m.item_id = i.item_id
WHERE i.item_id IS NULL;

SELECT COUNT(*) transaction_item_missing
FROM customer_transaction_data t LEFT JOIN item_data i ON t.item_id = i.item_id
WHERE i.item_id IS NULL;

-- 8. Demographic null profile.
SELECT COUNT(*) demographic_rows,
       SUM(age_range IS NULL) age_missing,
       SUM(marital_status IS NULL) marital_missing,
       SUM(rented IS NULL) rented_missing,
       SUM(family_size IS NULL) family_size_missing,
       SUM(no_of_children IS NULL) children_missing,
       SUM(income_bracket IS NULL) income_missing
FROM customer_demographics;

-- 9. Train-audience demographic coverage.
SELECT COUNT(DISTINCT t.customer_id) train_customers,
       COUNT(DISTINCT d.customer_id) train_customers_with_demographics,
       ROUND(100 * COUNT(DISTINCT d.customer_id) /
             NULLIF(COUNT(DISTINCT t.customer_id),0), 2) demographic_coverage_pct
FROM train t
LEFT JOIN customer_demographics d ON t.customer_id = d.customer_id;

-- 10. Transaction sanity.
SELECT MIN(transaction_date) min_date,
       MAX(transaction_date) max_date,
       COUNT(*) transaction_rows,
       COUNT(DISTINCT customer_id) customers,
       COUNT(DISTINCT item_id) items,
       SUM(quantity < 0) negative_quantity_rows,
       SUM(selling_price < 0) negative_selling_price_rows
FROM customer_transaction_data;

-- 11. Preserve source discount signs; use ABS only when measuring magnitude.
SELECT MIN(other_discount) min_other_discount,
       MAX(other_discount) max_other_discount,
       MIN(coupon_discount) min_coupon_discount,
       MAX(coupon_discount) max_coupon_discount,
       SUM(coupon_discount <> 0) rows_with_coupon_discount
FROM customer_transaction_data;

-- 12. Coupons without item mappings.
WITH all_coupons AS (
    SELECT coupon_id FROM train
    UNION
    SELECT coupon_id FROM test
)
SELECT COUNT(*) coupons_without_item_mapping
FROM all_coupons c
LEFT JOIN coupon_item_mapping m ON c.coupon_id = m.coupon_id
WHERE m.coupon_id IS NULL;

-- 13. Compact controls table for Power BI.
DROP TABLE IF EXISTS dq_summary;
CREATE TABLE dq_summary AS
SELECT 'Train row count' check_name, CAST(COUNT(*) AS CHAR) observed_value,
       '78369' expected_or_rule,
       CASE WHEN COUNT(*) = 78369 THEN 'PASS' ELSE 'REVIEW' END status
FROM train
UNION ALL
SELECT 'Test row count', CAST(COUNT(*) AS CHAR), '50226',
       CASE WHEN COUNT(*) = 50226 THEN 'PASS' ELSE 'REVIEW' END
FROM test
UNION ALL
SELECT 'Campaign row count', CAST(COUNT(*) AS CHAR), '28',
       CASE WHEN COUNT(*) = 28 THEN 'PASS' ELSE 'REVIEW' END
FROM campaign_data
UNION ALL
SELECT 'Train target domain', CAST(COUNT(DISTINCT redemption_status) AS CHAR),
       'Only 0 and 1',
       CASE WHEN MIN(redemption_status)=0 AND MAX(redemption_status)=1
                  AND COUNT(DISTINCT redemption_status)=2
            THEN 'PASS' ELSE 'REVIEW' END
FROM train
UNION ALL
SELECT 'Campaign date order', CAST(SUM(end_date < start_date) AS CHAR),
       '0 invalid campaigns',
       CASE WHEN SUM(end_date < start_date)=0 THEN 'PASS' ELSE 'REVIEW' END
FROM campaign_data;

SELECT * FROM dq_summary;
