-- ============================================================
-- 05_business_analysis_queries_FINAL.sql
-- Project: Digital Retail Offer Intelligence
-- MySQL 8.x
--
-- PURPOSE
-- Business-analysis queries only.
--
-- DEPENDENCIES
-- Script 03 must have created fact_offer_history (basic historical offer fact).
-- Script 04 must have created mart_offer_features (engineered behavioural features) after all batches
-- were completed and validated.
--
-- IMPORTANT
-- This script does NOT rebuild Script-04 staging tables or the mart.
-- It is safe to rerun after Scripts 03 and 04 are complete.
-- ============================================================

USE digital_offer_analytics;

SET SESSION net_read_timeout = 1200;
SET SESSION net_write_timeout = 1200;
SET SESSION wait_timeout = 28800;
SET SESSION interactive_timeout = 28800;


-- ============================================================
-- 0. INPUT VALIDATION
-- ============================================================

SELECT
    (SELECT COUNT(*) FROM fact_offer_history) AS historical_offer_rows,
    (SELECT COUNT(*) FROM mart_offer_features WHERE source_set='train') AS mart_train_rows,
    (SELECT COUNT(*) FROM mart_offer_features WHERE source_set='test') AS mart_test_rows,
    (SELECT SUM(redemption_status) FROM mart_offer_features WHERE source_set='train') AS train_redemptions;

-- Expected:
-- historical_offer_rows = 78,369
-- mart_train_rows        = 78,369
-- mart_test_rows         = 50,226
-- train_redemptions      = 729


-- ============================================================
-- A. EXECUTIVE OFFER PERFORMANCE
-- ============================================================


-- ------------------------------------------------------------
-- A1. Overall adoption
-- ------------------------------------------------------------

SELECT
    COUNT(*) AS offers_sent,

    SUM(redemption_status)
        AS offers_redeemed,

    ROUND(
        100 * AVG(redemption_status),
        3
    ) AS redemption_rate_pct,

    COUNT(DISTINCT customer_id)
        AS customers_targeted,

    COUNT(
        DISTINCT CASE
            WHEN redemption_status = 1
            THEN customer_id
        END
    ) AS unique_redeemers,

    COUNT(DISTINCT campaign_id)
        AS campaigns,

    COUNT(DISTINCT coupon_id)
        AS coupons

FROM fact_offer_history;


-- ------------------------------------------------------------
-- A2. Campaign performance
-- ------------------------------------------------------------

SELECT
    campaign_id,
    campaign_type,
    start_date,
    end_date,
    campaign_duration_days,

    COUNT(*) AS offers_sent,

    SUM(redemption_status)
        AS redemptions,

    ROUND(
        100 * AVG(redemption_status),
        3
    ) AS redemption_rate_pct,

    COUNT(DISTINCT customer_id)
        AS customers_targeted,

    COUNT(DISTINCT coupon_id)
        AS coupons_used

FROM fact_offer_history

GROUP BY
    campaign_id,
    campaign_type,
    start_date,
    end_date,
    campaign_duration_days

ORDER BY start_date;


-- ------------------------------------------------------------
-- A3. Campaign-type performance
-- ------------------------------------------------------------

SELECT
    campaign_type,

    COUNT(*) AS offers_sent,

    SUM(redemption_status)
        AS redemptions,

    ROUND(
        100 * AVG(redemption_status),
        3
    ) AS redemption_rate_pct

FROM fact_offer_history

GROUP BY campaign_type

ORDER BY redemption_rate_pct DESC;


-- ------------------------------------------------------------
-- A4. Coupon breadth vs redemption
-- ------------------------------------------------------------

SELECT
    CASE
        WHEN eligible_item_count <= 10
            THEN '01: 1-10 items'

        WHEN eligible_item_count <= 50
            THEN '02: 11-50 items'

        WHEN eligible_item_count <= 100
            THEN '03: 51-100 items'

        WHEN eligible_item_count <= 500
            THEN '04: 101-500 items'

        ELSE '05: 500+ items'
    END AS coupon_breadth_band,

    COUNT(*) AS offers,

    SUM(redemption_status)
        AS redemptions,

    ROUND(
        100 * AVG(redemption_status),
        3
    ) AS redemption_rate_pct

FROM fact_offer_history

GROUP BY coupon_breadth_band

ORDER BY coupon_breadth_band;


-- ============================================================
-- B. CUSTOMER / DEMOGRAPHIC ASSOCIATIONS
--
-- These are descriptive associations only.
-- They do NOT prove demographics caused redemption.
-- ============================================================


-- ------------------------------------------------------------
-- B1. Demographic coverage and response
-- ------------------------------------------------------------

SELECT
    demographic_available,

    COUNT(*) AS offers,

    SUM(redemption_status)
        AS redemptions,

    ROUND(
        100 * AVG(redemption_status),
        3
    ) AS redemption_rate_pct

FROM fact_offer_history

GROUP BY demographic_available;


-- ------------------------------------------------------------
-- B2. Income-bracket association
-- ------------------------------------------------------------

SELECT
    COALESCE(
        CAST(income_bracket AS CHAR),
        'Missing'
    ) AS income_bracket,

    COUNT(*) AS offers,

    SUM(redemption_status)
        AS redemptions,

    ROUND(
        100 * AVG(redemption_status),
        3
    ) AS redemption_rate_pct

FROM fact_offer_history

GROUP BY income_bracket

ORDER BY income_bracket;


-- ------------------------------------------------------------
-- B3. Age association
-- ------------------------------------------------------------

SELECT
    COALESCE(
        age_range,
        'Missing'
    ) AS age_range,

    COUNT(*) AS offers,

    SUM(redemption_status)
        AS redemptions,

    ROUND(
        100 * AVG(redemption_status),
        3
    ) AS redemption_rate_pct

FROM fact_offer_history

GROUP BY age_range

ORDER BY redemption_rate_pct DESC;


-- ============================================================
-- C. OFFER RELEVANCE / CUSTOMER BEHAVIOUR
-- ============================================================


-- ------------------------------------------------------------
-- C1. Recent category relevance vs redemption
-- ------------------------------------------------------------

SELECT
    CASE
        WHEN category_match_ratio_180d = 0
            THEN 'No recent category match'

        WHEN category_match_ratio_180d < 0.5
            THEN 'Partial match (<50%)'

        WHEN category_match_ratio_180d < 1
            THEN 'Strong partial match'

        ELSE 'All coupon categories matched'
    END AS relevance_band,

    COUNT(*) AS offers,

    SUM(redemption_status)
        AS redemptions,

    ROUND(
        100 * AVG(redemption_status),
        3
    ) AS redemption_rate_pct,

    ROUND(
        AVG(prior_sales_value),
        2
    ) AS avg_prior_sales

FROM mart_offer_features
WHERE source_set = 'train'

GROUP BY relevance_band

ORDER BY redemption_rate_pct DESC;


-- ------------------------------------------------------------
-- C2. Shopping recency vs redemption
-- ------------------------------------------------------------

SELECT
    CASE
        WHEN days_since_last_purchase IS NULL
            THEN 'No prior purchase'

        WHEN days_since_last_purchase <= 7
            THEN '0-7 days'

        WHEN days_since_last_purchase <= 30
            THEN '8-30 days'

        WHEN days_since_last_purchase <= 90
            THEN '31-90 days'

        ELSE '90+ days'
    END AS recency_band,

    COUNT(*) AS offers,

    SUM(redemption_status)
        AS redemptions,

    ROUND(
        100 * AVG(redemption_status),
        3
    ) AS redemption_rate_pct

FROM mart_offer_features
WHERE source_set = 'train'

GROUP BY recency_band

ORDER BY redemption_rate_pct DESC;


-- ------------------------------------------------------------
-- C3. Prior offer response vs current redemption
-- ------------------------------------------------------------

SELECT
    CASE
        WHEN prior_offers_received = 0
            THEN 'No prior offers'

        WHEN prior_offers_redeemed = 0
            THEN 'Prior offers, no redemption'

        WHEN prior_offer_redemption_rate < 0.25
            THEN 'Low prior response'

        ELSE 'Higher prior response'
    END AS prior_response_band,

    COUNT(*) AS offers,

    SUM(redemption_status)
        AS redemptions,

    ROUND(
        100 * AVG(redemption_status),
        3
    ) AS redemption_rate_pct

FROM mart_offer_features
WHERE source_set = 'train'

GROUP BY prior_response_band

ORDER BY redemption_rate_pct DESC;


-- ============================================================
-- D. CATEGORY / BRAND TRANSACTION FOOTPRINT
--
-- Script 04 already produced customer-category-day and
-- customer-item-first-purchase staging tables.
-- We reuse them to reduce repeated full raw-table scans.
-- ============================================================


-- ------------------------------------------------------------
-- D0. Lightweight helper: transaction totals per item
--
-- This scans customer_transaction_data once and reduces ~1.3M raw
-- rows to one row per item. It is much cheaper for subsequent brand
-- analysis than repeating DISTINCT aggregations over the full join.
-- ------------------------------------------------------------

DROP TABLE IF EXISTS stage_05_item_transaction_summary;

CREATE TABLE stage_05_item_transaction_summary (
    item_id INT NOT NULL,
    transaction_rows BIGINT NOT NULL,
    sales_value DECIMAL(20,2) NOT NULL,
    coupon_discount_magnitude DECIMAL(20,2) NOT NULL,
    PRIMARY KEY (item_id)
);

INSERT INTO stage_05_item_transaction_summary (
    item_id,
    transaction_rows,
    sales_value,
    coupon_discount_magnitude
)
SELECT
    item_id,

    COUNT(*)
        AS transaction_rows,

    CAST(
        SUM(selling_price)
        AS DECIMAL(20,2)
    ) AS sales_value,

    CAST(
        SUM(ABS(coupon_discount))
        AS DECIMAL(20,2)
    ) AS coupon_discount_magnitude

FROM customer_transaction_data

GROUP BY item_id;


-- ------------------------------------------------------------
-- D1. Category transaction footprint
--
-- Uses Script-04 customer-category-day table for row/sales/customer
-- metrics and the compact item summary for coupon-discount magnitude.
-- ------------------------------------------------------------

SELECT
    c.category,

    c.transaction_rows,

    c.purchasing_customers,

    ROUND(
        c.sales_value,
        2
    ) AS sales_value,

    ROUND(
        COALESCE(d.coupon_discount_magnitude, 0),
        2
    ) AS coupon_discount_magnitude

FROM (
    SELECT
        category,

        SUM(transaction_rows)
            AS transaction_rows,

        COUNT(DISTINCT customer_id)
            AS purchasing_customers,

        SUM(sales_value)
            AS sales_value

    FROM stage_customer_category_day

    GROUP BY category
) c

LEFT JOIN (
    SELECT
        i.category,

        SUM(s.coupon_discount_magnitude)
            AS coupon_discount_magnitude

    FROM stage_05_item_transaction_summary s

    JOIN item_data i
        ON s.item_id = i.item_id

    GROUP BY i.category
) d
    ON c.category = d.category

ORDER BY sales_value DESC;


-- ------------------------------------------------------------
-- D2. Brand-type footprint — OPTIMIZED
--
-- Transaction rows + sales come from compact item summary.
-- Purchasing customers come from customer-item first-purchase table.
-- This avoids COUNT(DISTINCT customer_id) over the original 1.3M-row
-- transaction join.
-- ------------------------------------------------------------

SELECT
    x.brand_type,

    x.transaction_rows,

    COALESCE(pc.purchasing_customers, 0)
        AS purchasing_customers,

    x.brands,

    ROUND(
        x.sales_value,
        2
    ) AS sales_value

FROM (
    SELECT
        i.brand_type,

        SUM(s.transaction_rows)
            AS transaction_rows,

        COUNT(DISTINCT i.brand)
            AS brands,

        SUM(s.sales_value)
            AS sales_value

    FROM stage_05_item_transaction_summary s

    JOIN item_data i
        ON s.item_id = i.item_id

    GROUP BY i.brand_type
) x

LEFT JOIN (
    SELECT
        i.brand_type,

        COUNT(DISTINCT f.customer_id)
            AS purchasing_customers

    FROM stage_customer_item_first_purchase f

    JOIN item_data i
        ON f.item_id = i.item_id

    GROUP BY i.brand_type
) pc
    ON x.brand_type = pc.brand_type

ORDER BY sales_value DESC;


-- ============================================================
-- E. EXCEPTIONS / TARGETING OPPORTUNITY
-- ============================================================


-- ------------------------------------------------------------
-- E1. Low-redemption campaigns
-- ------------------------------------------------------------

SELECT
    campaign_id,

    COUNT(*) AS offers,

    SUM(redemption_status)
        AS redemptions,

    ROUND(
        100 * AVG(redemption_status),
        3
    ) AS redemption_rate_pct

FROM fact_offer_history

GROUP BY campaign_id

ORDER BY redemption_rate_pct ASC;


-- ------------------------------------------------------------
-- E2. Repeated targeting without redemption
-- ------------------------------------------------------------

SELECT
    customer_id,

    COUNT(*) AS offers_received,

    SUM(redemption_status)
        AS redemptions

FROM fact_offer_history

GROUP BY customer_id

HAVING
    COUNT(*) >= 10
    AND SUM(redemption_status) = 0

ORDER BY offers_received DESC

LIMIT 100;


-- ------------------------------------------------------------
-- E3. Campaigns with many offers lacking recent category match
-- ------------------------------------------------------------

SELECT
    campaign_id,

    COUNT(*) AS offers,

    SUM(
        category_match_ratio_180d = 0
    ) AS offers_with_no_recent_category_match,

    ROUND(
        100
        * SUM(category_match_ratio_180d = 0)
        / COUNT(*),
        2
    ) AS no_match_pct

FROM mart_offer_features
WHERE source_set = 'train'

GROUP BY campaign_id

ORDER BY no_match_pct DESC;


-- ============================================================
-- F. FINAL SCRIPT-05 VALIDATION
-- ============================================================

SELECT
    (SELECT COUNT(*) FROM mart_offer_features)
        AS mart_offer_rows,

    (SELECT COUNT(*) FROM fact_offer_history)
        AS historical_offer_rows,

    (SELECT COUNT(*) FROM stage_05_item_transaction_summary)
        AS item_summary_rows;


SELECT
    'Script 05 business analysis completed successfully.'
        AS status;
