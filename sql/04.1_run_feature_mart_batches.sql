-- ============================================================
-- 04.1_run_feature_mart_batches.sql
-- Project: Digital Retail Offer Intelligence
-- MySQL 8.x
--
-- PURPOSE
-- Runner script for the heavy batch-processing steps created by
-- 04_build_offer_feature_mart_FINAL.sql.
--
-- IMPORTANT
-- 1) Run Script 04 setup ONCE before using this file.
-- 2) Run this file SECTION BY SECTION, not all at once.
-- 3) Repeat each batch section until its status becomes COMPLETE.
-- 4) Only move to the next section after the current one is COMPLETE.
-- 5) Do NOT rerun the full Script 04 setup while using this runner.
-- ============================================================

USE digital_offer_analytics;

SET SESSION net_read_timeout = 1200;
SET SESSION net_write_timeout = 1200;
SET SESSION wait_timeout = 28800;
SET SESSION interactive_timeout = 28800;


-- ============================================================
-- SECTION 0 — CHECK CURRENT STATUS
--
-- Run this anytime to see where the pipeline currently stands.
-- ============================================================



SELECT
    process_name,
    next_date,
    next_seq,
    batches_completed,
    last_batch_start,
    last_batch_end,
    status,
    updated_at
FROM etl_04_progress
ORDER BY process_name;


-- ============================================================
-- SECTION 1 — TRANSACTION STAGING
--
-- Run the CALL below.
-- Then run the status check.
-- If status = RUNNING, run the CALL again.
-- Repeat until status = COMPLETE.
-- 79 batches are there
-- ============================================================

CALL run_transaction_batches(7, 10);

SELECT
    process_name,
    next_date,
    batches_completed,
    last_batch_start,
    last_batch_end,
    status,
    updated_at
FROM etl_04_progress
WHERE process_name = 'transaction_staging';


-- ============================================================
-- SECTION 2 — CUSTOMER-CAMPAIGN FEATURES
--
-- DO NOT run this section until transaction_staging = COMPLETE.
--
-- Run the CALL below.
-- Then run the status check.
-- If status = RUNNING, run the CALL again.
-- Repeat until status = COMPLETE.
-- 28 batches are there
-- ============================================================

CALL run_customer_campaign_batches(250, 30);

SELECT
    process_name,
    next_seq,
    batches_completed,
    last_batch_start,
    last_batch_end,
    status,
    updated_at
FROM etl_04_progress
WHERE process_name = 'customer_campaign_features';


-- ============================================================
-- SECTION 3 — OFFER-CATEGORY AFFINITY
--
-- DO NOT run this section until:
-- transaction_staging = COMPLETE
-- customer_campaign_features = COMPLETE
--
-- Run the CALL below.
-- Then run the status check.
-- If status = RUNNING, run the CALL again.
-- Repeat until status = COMPLETE.
-- 515 batches are there
-- ============================================================

CALL run_affinity_batches(250, 30);

SELECT
    process_name,
    next_seq,
    batches_completed,
    last_batch_start,
    last_batch_end,
    status,
    updated_at
FROM etl_04_progress
WHERE process_name = 'offer_affinity';


-- ============================================================
-- SECTION 4 — CONFIRM ALL THREE PROCESSES ARE COMPLETE
--
-- Only continue if every row shows COMPLETE.
-- ============================================================

SELECT
    process_name,
    status,
    batches_completed,
    last_batch_start,
    last_batch_end,
    updated_at
FROM etl_04_progress
ORDER BY process_name;


-- ============================================================
-- SECTION 5 — HARD COMPLETENESS VALIDATION
--
-- Run only after all three statuses above are COMPLETE.
-- Expected:
-- PASS - all 04 staging tables are complete
-- ============================================================

CALL assert_04_complete();


-- ============================================================
-- SECTION 6 — BUILD FINAL FEATURE MART
--
-- Run only if SECTION 5 returns PASS.
-- ============================================================

CALL build_mart_offer_features();


-- ============================================================
-- SECTION 7 — FINAL MART VALIDATION
-- ============================================================

SELECT
    source_set,
    COUNT(*) AS row_count
FROM mart_offer_features
GROUP BY source_set
ORDER BY source_set;

-- Expected:
-- train = 78,369
-- test  = 50,226


SELECT
    COUNT(*) AS train_rows,
    SUM(redemption_status) AS redemptions,
    ROUND(100 * AVG(redemption_status), 4) AS redemption_rate_pct
FROM mart_offer_features
WHERE source_set = 'train';

-- Expected:
-- train_rows = 78,369
-- redemptions = 729
-- redemption_rate_pct ≈ 0.9302


SELECT
    COUNT(*) AS leakage_violations
FROM stage_customer_campaign_base c
JOIN stage_cc_behavior b
    ON c.source_set = b.source_set
   AND c.campaign_id = b.campaign_id
   AND c.customer_id = b.customer_id
WHERE b.last_purchase_before_campaign >= c.campaign_start_date;

-- Expected:
-- leakage_violations = 0


SELECT
    (SELECT COUNT(*) FROM stage_offer_base)
    -
    (SELECT COUNT(*) FROM mart_offer_features)
    AS missing_offer_rows;

-- Expected:
-- missing_offer_rows = 0


SELECT '04.1 feature-mart runner completed successfully.' AS status;
