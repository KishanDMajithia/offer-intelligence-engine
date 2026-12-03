-- ============================================================
-- 04_build_offer_feature_mart_SAFE_BATCHED.sql
-- Project: Digital Retail Offer Intelligence
-- MySQL 8.x
--
-- IMPORTANT:
-- 1) Run this SETUP SCRIPT ONCE from top to bottom. DO NOT rerun it after batch processing begins.
-- 2) It deliberately DOES NOT run any heavy batch loops automatically.
-- 3) After setup, follow the execution instructions below the script.
-- 4) If Workbench disconnects during a batch CALL, reconnect, make sure
--    the old process is no longer running, then run the SAME CALL again.
--    Progress is committed after every small sub-batch.
--
-- Final grain:
-- one row per offer impression.
--
-- Leakage guard:
-- only transactions / prior offers strictly before campaign_start_date
-- are used for predictive features.
-- ============================================================

USE digital_offer_analytics;

-- ============================================================
-- 0. SESSION SETTINGS
-- ============================================================

SET SESSION net_read_timeout = 1200;
SET SESSION net_write_timeout = 1200;
SET SESSION wait_timeout = 28800;
SET SESSION interactive_timeout = 28800;
SET SESSION tmp_table_size = 268435456;
SET SESSION max_heap_table_size = 268435456;


-- ============================================================
-- 1. CLEAN UP OLD 04 OBJECTS / PROCEDURES
--
-- This intentionally resets ONLY objects created by script 04.
-- Raw source tables and dimensions from earlier scripts are preserved.
-- ============================================================

DROP PROCEDURE IF EXISTS populate_customer_category_day;
DROP PROCEDURE IF EXISTS populate_offer_features_by_campaign;
DROP PROCEDURE IF EXISTS process_next_transaction_batch;
DROP PROCEDURE IF EXISTS run_transaction_batches;
DROP PROCEDURE IF EXISTS process_next_customer_campaign_batch;
DROP PROCEDURE IF EXISTS run_customer_campaign_batches;
DROP PROCEDURE IF EXISTS process_next_affinity_batch;
DROP PROCEDURE IF EXISTS run_affinity_batches;
DROP PROCEDURE IF EXISTS assert_04_complete;
DROP PROCEDURE IF EXISTS build_mart_offer_features;

DROP TABLE IF EXISTS mart_offer_features;

DROP TABLE IF EXISTS stage_offer_category_affinity;
DROP TABLE IF EXISTS stage_offer_affinity_queue;

DROP TABLE IF EXISTS stage_cc_offer_history;
DROP TABLE IF EXISTS stage_cc_unique_items;
DROP TABLE IF EXISTS stage_cc_behavior;
DROP TABLE IF EXISTS stage_customer_campaign_queue;
DROP TABLE IF EXISTS stage_customer_campaign_base;

DROP TABLE IF EXISTS stage_train_offer_history;
DROP TABLE IF EXISTS stage_coupon_category_distinct;

DROP TABLE IF EXISTS stage_customer_category_day;
DROP TABLE IF EXISTS stage_customer_item_first_purchase;
DROP TABLE IF EXISTS stage_customer_daily_txn;

DROP TABLE IF EXISTS etl_04_progress;

DROP TABLE IF EXISTS stage_offer_base;
DROP TABLE IF EXISTS offer_universe;


-- ============================================================
-- 2. UNIFIED OFFER UNIVERSE
-- Expected:
--   train = 78,369
--   test  = 50,226
-- ============================================================

CREATE TABLE offer_universe AS
SELECT
    'train' AS source_set,
    id AS offer_id,
    campaign_id,
    coupon_id,
    customer_id,
    redemption_status
FROM train

UNION ALL

SELECT
    'test' AS source_set,
    id AS offer_id,
    campaign_id,
    coupon_id,
    customer_id,
    NULL AS redemption_status
FROM test;

ALTER TABLE offer_universe
    ADD PRIMARY KEY (source_set, offer_id),
    ADD INDEX idx_ou_customer_campaign (customer_id, campaign_id),
    ADD INDEX idx_ou_coupon (coupon_id);

SELECT
    source_set,
    COUNT(*) AS row_count
FROM offer_universe
GROUP BY source_set;


-- ============================================================
-- 3. OFFER METADATA
-- Requires dim_campaign and dim_coupon_profile from earlier scripts.
-- ============================================================

CREATE TABLE stage_offer_base AS
SELECT
    o.source_set,
    o.offer_id,
    o.campaign_id,
    o.coupon_id,
    o.customer_id,
    o.redemption_status,

    c.campaign_type,
    c.start_date AS campaign_start_date,
    c.end_date AS campaign_end_date,
    c.campaign_duration_days,

    cp.eligible_item_count,
    cp.eligible_brand_count,
    cp.eligible_category_count,

    CASE
        WHEN d.customer_id IS NULL THEN 0
        ELSE 1
    END AS demographic_available,

    d.age_range,
    d.marital_status,
    d.rented,
    d.family_size,
    d.no_of_children,
    d.income_bracket

FROM offer_universe o

JOIN dim_campaign c
    ON o.campaign_id = c.campaign_id

LEFT JOIN dim_coupon_profile cp
    ON o.coupon_id = cp.coupon_id

LEFT JOIN customer_demographics d
    ON o.customer_id = d.customer_id;

ALTER TABLE stage_offer_base
    ADD PRIMARY KEY (source_set, offer_id),
    ADD INDEX idx_sob_campaign (campaign_id),
    ADD INDEX idx_sob_customer_start (customer_id, campaign_start_date),
    ADD INDEX idx_sob_coupon (coupon_id);

SELECT
    source_set,
    COUNT(*) AS row_count
FROM stage_offer_base
GROUP BY source_set;


-- ============================================================
-- 4. SMALL HELPER TABLES
-- ============================================================

-- De-duplicate coupon-category relationships before affinity joins.
CREATE TABLE stage_coupon_category_distinct (
    coupon_id INT NOT NULL,
    category VARCHAR(100) NOT NULL,
    PRIMARY KEY (coupon_id, category),
    INDEX idx_sccd_category (category)
);

INSERT INTO stage_coupon_category_distinct (
    coupon_id,
    category
)
SELECT DISTINCT
    coupon_id,
    category
FROM bridge_coupon_category
WHERE category IS NOT NULL;


-- Historical train offers used for prior-response features.
CREATE TABLE stage_train_offer_history (
    offer_id INT NOT NULL,
    customer_id INT NOT NULL,
    redemption_status INT NOT NULL,
    campaign_start_date DATE NOT NULL,
    PRIMARY KEY (offer_id),
    INDEX idx_stoh_customer_start (customer_id, campaign_start_date)
);

INSERT INTO stage_train_offer_history (
    offer_id,
    customer_id,
    redemption_status,
    campaign_start_date
)
SELECT
    t.id,
    t.customer_id,
    t.redemption_status,
    c.start_date
FROM train t
JOIN campaign_data c
    ON t.campaign_id = c.campaign_id;


-- ============================================================
-- 5. EMPTY TRANSACTION STAGING TABLES
-- ============================================================

CREATE TABLE stage_customer_daily_txn (
    customer_id INT NOT NULL,
    transaction_date DATE NOT NULL,
    transaction_rows BIGINT NOT NULL,
    quantity BIGINT,
    sales_value DECIMAL(20,2),
    other_discount_magnitude DECIMAL(20,2),
    coupon_discount_magnitude DECIMAL(20,2),
    coupon_discounted_rows BIGINT NOT NULL,
    PRIMARY KEY (customer_id, transaction_date)
);


CREATE TABLE stage_customer_item_first_purchase (
    customer_id INT NOT NULL,
    item_id INT NOT NULL,
    first_purchase_date DATE NOT NULL,
    PRIMARY KEY (customer_id, item_id),
    INDEX idx_scifp_customer_date (customer_id, first_purchase_date)
);


CREATE TABLE stage_customer_category_day (
    customer_id INT NOT NULL,
    category VARCHAR(100) NOT NULL,
    transaction_date DATE NOT NULL,
    transaction_rows BIGINT NOT NULL,
    sales_value DECIMAL(20,2),
    PRIMARY KEY (customer_id, category, transaction_date),
    INDEX idx_sccday_customer_date (customer_id, transaction_date),
    INDEX idx_sccday_customer_category_date
        (customer_id, category, transaction_date)
);


-- ============================================================
-- 6. PROGRESS TABLE
-- ============================================================

CREATE TABLE etl_04_progress (
    process_name VARCHAR(100) NOT NULL,
    next_date DATE NULL,
    next_seq BIGINT NULL,
    batches_completed INT NOT NULL DEFAULT 0,
    last_batch_start VARCHAR(50) NULL,
    last_batch_end VARCHAR(50) NULL,
    status VARCHAR(20) NOT NULL DEFAULT 'READY',
    updated_at TIMESTAMP NOT NULL
        DEFAULT CURRENT_TIMESTAMP
        ON UPDATE CURRENT_TIMESTAMP,
    PRIMARY KEY (process_name)
);

INSERT INTO etl_04_progress (
    process_name,
    next_date,
    next_seq,
    batches_completed,
    status
)
SELECT
    'transaction_staging',
    MIN(transaction_date),
    NULL,
    0,
    'READY'
FROM customer_transaction_data;


-- ============================================================
-- 7. ONE SMALL TRANSACTION-DATE BATCH
--
-- One execution processes p_days of raw transaction data.
-- The three derived transaction tables and the progress pointer commit
-- together, so a failed batch can be safely retried.
-- ============================================================

DELIMITER $$

CREATE PROCEDURE process_next_transaction_batch(IN p_days INT)
proc: BEGIN

    DECLARE v_start_date DATE;
    DECLARE v_end_date DATE;
    DECLARE v_max_date DATE;

    DECLARE v_daily_rows BIGINT DEFAULT 0;
    DECLARE v_item_rows BIGINT DEFAULT 0;
    DECLARE v_category_rows BIGINT DEFAULT 0;

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    IF p_days IS NULL OR p_days < 1 OR p_days > 31 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'p_days must be between 1 and 31';
    END IF;

    SELECT next_date
    INTO v_start_date
    FROM etl_04_progress
    WHERE process_name = 'transaction_staging';

    SELECT MAX(transaction_date)
    INTO v_max_date
    FROM customer_transaction_data;

    IF v_start_date IS NULL OR v_start_date > v_max_date THEN

        UPDATE etl_04_progress
        SET status = 'COMPLETE'
        WHERE process_name = 'transaction_staging';

        SELECT
            'COMPLETE' AS status,
            0 AS daily_rows_inserted,
            0 AS item_rows_affected,
            0 AS category_rows_inserted;

        LEAVE proc;
    END IF;

    SET v_end_date = DATE_ADD(v_start_date, INTERVAL p_days DAY);

    IF v_end_date > DATE_ADD(v_max_date, INTERVAL 1 DAY) THEN
        SET v_end_date = DATE_ADD(v_max_date, INTERVAL 1 DAY);
    END IF;

    START TRANSACTION;

    -- 7.1 customer x day
    INSERT INTO stage_customer_daily_txn (
        customer_id,
        transaction_date,
        transaction_rows,
        quantity,
        sales_value,
        other_discount_magnitude,
        coupon_discount_magnitude,
        coupon_discounted_rows
    )
    SELECT
        customer_id,
        transaction_date,
        COUNT(*) AS transaction_rows,
        SUM(quantity) AS quantity,
        CAST(SUM(selling_price) AS DECIMAL(20,2)) AS sales_value,
        CAST(SUM(ABS(other_discount)) AS DECIMAL(20,2))
            AS other_discount_magnitude,
        CAST(SUM(ABS(coupon_discount)) AS DECIMAL(20,2))
            AS coupon_discount_magnitude,
        SUM(coupon_discount <> 0) AS coupon_discounted_rows
    FROM customer_transaction_data
    WHERE transaction_date >= v_start_date
      AND transaction_date <  v_end_date
    GROUP BY
        customer_id,
        transaction_date;

    SET v_daily_rows = ROW_COUNT();


    -- 7.2 first purchase per customer x item
    INSERT INTO stage_customer_item_first_purchase (
        customer_id,
        item_id,
        first_purchase_date
    )
    SELECT
        customer_id,
        item_id,
        MIN(transaction_date) AS first_purchase_date
    FROM customer_transaction_data
    WHERE transaction_date >= v_start_date
      AND transaction_date <  v_end_date
    GROUP BY
        customer_id,
        item_id
    ON DUPLICATE KEY UPDATE
        first_purchase_date =
            LEAST(
                first_purchase_date,
                VALUES(first_purchase_date)
            );

    SET v_item_rows = ROW_COUNT();


    -- 7.3 customer x category x day
    INSERT INTO stage_customer_category_day (
        customer_id,
        category,
        transaction_date,
        transaction_rows,
        sales_value
    )
    SELECT
        t.customer_id,
        i.category,
        t.transaction_date,
        COUNT(*) AS transaction_rows,
        CAST(SUM(t.selling_price) AS DECIMAL(20,2)) AS sales_value
    FROM customer_transaction_data t
    JOIN item_data i
        ON t.item_id = i.item_id
    WHERE t.transaction_date >= v_start_date
      AND t.transaction_date <  v_end_date
      AND i.category IS NOT NULL
    GROUP BY
        t.customer_id,
        i.category,
        t.transaction_date;

    SET v_category_rows = ROW_COUNT();


    UPDATE etl_04_progress
    SET
        next_date = v_end_date,
        batches_completed = batches_completed + 1,
        last_batch_start = DATE_FORMAT(v_start_date, '%Y-%m-%d'),
        last_batch_end =
            DATE_FORMAT(DATE_SUB(v_end_date, INTERVAL 1 DAY), '%Y-%m-%d'),
        status =
            CASE
                WHEN v_end_date > v_max_date THEN 'COMPLETE'
                ELSE 'RUNNING'
            END
    WHERE process_name = 'transaction_staging';

    COMMIT;

    SELECT
        CASE
            WHEN v_end_date > v_max_date THEN 'COMPLETE'
            ELSE 'PROCESSED'
        END AS status,
        v_start_date AS batch_start,
        DATE_SUB(v_end_date, INTERVAL 1 DAY) AS batch_end,
        v_daily_rows AS daily_rows_inserted,
        v_item_rows AS item_rows_affected,
        v_category_rows AS category_rows_inserted;

END$$

DELIMITER ;


-- ============================================================
-- 8. WRAPPER: RUN A FEW TRANSACTION BATCHES PER CALL
--
-- Each inner batch commits independently.
-- If Workbench disconnects, rerun the same CALL later.
-- ============================================================

DELIMITER $$

CREATE PROCEDURE run_transaction_batches(
    IN p_days INT,
    IN p_batches INT
)
proc: BEGIN

    DECLARE i INT DEFAULT 0;
    DECLARE v_status VARCHAR(20);

    IF p_batches IS NULL OR p_batches < 1 OR p_batches > 50 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'p_batches must be between 1 and 50';
    END IF;

    batch_loop: WHILE i < p_batches DO

        SELECT status
        INTO v_status
        FROM etl_04_progress
        WHERE process_name = 'transaction_staging';

        IF v_status = 'COMPLETE' THEN
            LEAVE batch_loop;
        END IF;

        CALL process_next_transaction_batch(p_days);

        SET i = i + 1;

    END WHILE;

    SELECT
        process_name,
        next_date,
        batches_completed,
        status,
        last_batch_start,
        last_batch_end,
        updated_at
    FROM etl_04_progress
    WHERE process_name = 'transaction_staging';

END$$

DELIMITER ;


-- ============================================================
-- 9. CUSTOMER-CAMPAIGN GRAIN
--
-- Important optimisation:
-- most historical customer features depend on customer + campaign,
-- not coupon/offer. Calculate them once per customer-campaign instead
-- of repeating the same work for every offer impression.
-- ============================================================

CREATE TABLE stage_customer_campaign_base AS
SELECT DISTINCT
    source_set,
    campaign_id,
    customer_id,
    campaign_start_date
FROM stage_offer_base;

ALTER TABLE stage_customer_campaign_base
    ADD PRIMARY KEY (source_set, campaign_id, customer_id),
    ADD INDEX idx_sccb_customer_start (customer_id, campaign_start_date);


CREATE TABLE stage_customer_campaign_queue (
    seq_id BIGINT NOT NULL AUTO_INCREMENT,
    source_set VARCHAR(10) NOT NULL,
    campaign_id INT NOT NULL,
    customer_id INT NOT NULL,
    campaign_start_date DATE NOT NULL,
    PRIMARY KEY (seq_id),
    UNIQUE KEY uq_sccq
        (source_set, campaign_id, customer_id)
);

INSERT INTO stage_customer_campaign_queue (
    source_set,
    campaign_id,
    customer_id,
    campaign_start_date
)
SELECT
    source_set,
    campaign_id,
    customer_id,
    campaign_start_date
FROM stage_customer_campaign_base
ORDER BY
    campaign_start_date,
    source_set,
    campaign_id,
    customer_id;


CREATE TABLE stage_cc_behavior (
    source_set VARCHAR(10) NOT NULL,
    campaign_id INT NOT NULL,
    customer_id INT NOT NULL,

    prior_transaction_rows BIGINT NOT NULL,
    prior_active_days INT NOT NULL,
    prior_quantity DECIMAL(20,2) NOT NULL,
    prior_sales_value DECIMAL(20,2) NOT NULL,
    prior_other_discount_magnitude DECIMAL(20,2) NOT NULL,
    prior_coupon_discount_magnitude DECIMAL(20,2) NOT NULL,
    prior_coupon_discounted_rows BIGINT NOT NULL,

    active_days_30d INT NOT NULL,
    sales_30d DECIMAL(20,2) NOT NULL,

    active_days_90d INT NOT NULL,
    sales_90d DECIMAL(20,2) NOT NULL,

    last_purchase_before_campaign DATE NULL,
    days_since_last_purchase INT NULL,

    PRIMARY KEY (source_set, campaign_id, customer_id)
);


CREATE TABLE stage_cc_unique_items (
    source_set VARCHAR(10) NOT NULL,
    campaign_id INT NOT NULL,
    customer_id INT NOT NULL,
    prior_unique_items INT NOT NULL,
    PRIMARY KEY (source_set, campaign_id, customer_id)
);


CREATE TABLE stage_cc_offer_history (
    source_set VARCHAR(10) NOT NULL,
    campaign_id INT NOT NULL,
    customer_id INT NOT NULL,
    prior_offers_received INT NOT NULL,
    prior_offers_redeemed INT NOT NULL,
    prior_offer_redemption_rate DECIMAL(12,6) NOT NULL,
    PRIMARY KEY (source_set, campaign_id, customer_id)
);


INSERT INTO etl_04_progress (
    process_name,
    next_date,
    next_seq,
    batches_completed,
    status
)
VALUES (
    'customer_campaign_features',
    NULL,
    1,
    0,
    'READY'
);


-- ============================================================
-- 10. ONE SMALL CUSTOMER-CAMPAIGN FEATURE BATCH
-- ============================================================

DELIMITER $$

CREATE PROCEDURE process_next_customer_campaign_batch(
    IN p_batch_size INT
)
proc: BEGIN

    DECLARE v_start_seq BIGINT;
    DECLARE v_end_seq BIGINT;
    DECLARE v_max_seq BIGINT;
    DECLARE v_actual_rows INT DEFAULT 0;

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        DROP TEMPORARY TABLE IF EXISTS tmp_cc_batch;
        RESIGNAL;
    END;

    IF p_batch_size IS NULL
       OR p_batch_size < 1
       OR p_batch_size > 2000 THEN

        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'p_batch_size must be between 1 and 2000';
    END IF;

    IF (
        SELECT status
        FROM etl_04_progress
        WHERE process_name = 'transaction_staging'
    ) <> 'COMPLETE' THEN

        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT =
                'Transaction staging is not COMPLETE yet.';
    END IF;

    SELECT next_seq
    INTO v_start_seq
    FROM etl_04_progress
    WHERE process_name = 'customer_campaign_features';

    SELECT MAX(seq_id)
    INTO v_max_seq
    FROM stage_customer_campaign_queue;

    IF v_start_seq IS NULL OR v_start_seq > v_max_seq THEN

        UPDATE etl_04_progress
        SET status = 'COMPLETE'
        WHERE process_name = 'customer_campaign_features';

        SELECT 'COMPLETE' AS status, 0 AS rows_processed;

        LEAVE proc;
    END IF;

    SET v_end_seq = v_start_seq + p_batch_size - 1;

    DROP TEMPORARY TABLE IF EXISTS tmp_cc_batch;

    CREATE TEMPORARY TABLE tmp_cc_batch (
        seq_id BIGINT NOT NULL,
        source_set VARCHAR(10) NOT NULL,
        campaign_id INT NOT NULL,
        customer_id INT NOT NULL,
        campaign_start_date DATE NOT NULL,
        PRIMARY KEY (seq_id),
        INDEX idx_tmp_cc_customer (customer_id),
        INDEX idx_tmp_cc_campaign (source_set, campaign_id, customer_id)
    );

    INSERT INTO tmp_cc_batch (
        seq_id,
        source_set,
        campaign_id,
        customer_id,
        campaign_start_date
    )
    SELECT
        seq_id,
        source_set,
        campaign_id,
        customer_id,
        campaign_start_date
    FROM stage_customer_campaign_queue
    WHERE seq_id BETWEEN v_start_seq AND v_end_seq;

    SET v_actual_rows = ROW_COUNT();

    IF v_actual_rows = 0 THEN

        UPDATE etl_04_progress
        SET
            next_seq = v_end_seq + 1,
            status =
                CASE
                    WHEN v_end_seq >= v_max_seq THEN 'COMPLETE'
                    ELSE 'RUNNING'
                END
        WHERE process_name = 'customer_campaign_features';

        DROP TEMPORARY TABLE IF EXISTS tmp_cc_batch;

        SELECT
            'PROCESSED_EMPTY_RANGE' AS status,
            0 AS rows_processed;

        LEAVE proc;
    END IF;

    START TRANSACTION;

    -- 10.1 historical transaction behaviour
    INSERT INTO stage_cc_behavior (
        source_set,
        campaign_id,
        customer_id,

        prior_transaction_rows,
        prior_active_days,
        prior_quantity,
        prior_sales_value,
        prior_other_discount_magnitude,
        prior_coupon_discount_magnitude,
        prior_coupon_discounted_rows,

        active_days_30d,
        sales_30d,

        active_days_90d,
        sales_90d,

        last_purchase_before_campaign,
        days_since_last_purchase
    )
    SELECT
        q.source_set,
        q.campaign_id,
        q.customer_id,

        COALESCE(SUM(t.transaction_rows), 0),
        COUNT(t.transaction_date),
        COALESCE(SUM(t.quantity), 0),
        COALESCE(SUM(t.sales_value), 0),
        COALESCE(SUM(t.other_discount_magnitude), 0),
        COALESCE(SUM(t.coupon_discount_magnitude), 0),
        COALESCE(SUM(t.coupon_discounted_rows), 0),

        COUNT(
            CASE
                WHEN t.transaction_date >=
                     DATE_SUB(q.campaign_start_date, INTERVAL 30 DAY)
                THEN 1
            END
        ),

        COALESCE(
            SUM(
                CASE
                    WHEN t.transaction_date >=
                         DATE_SUB(q.campaign_start_date, INTERVAL 30 DAY)
                    THEN t.sales_value
                    ELSE 0
                END
            ),
            0
        ),

        COUNT(
            CASE
                WHEN t.transaction_date >=
                     DATE_SUB(q.campaign_start_date, INTERVAL 90 DAY)
                THEN 1
            END
        ),

        COALESCE(
            SUM(
                CASE
                    WHEN t.transaction_date >=
                         DATE_SUB(q.campaign_start_date, INTERVAL 90 DAY)
                    THEN t.sales_value
                    ELSE 0
                END
            ),
            0
        ),

        MAX(t.transaction_date),

        CASE
            WHEN MAX(t.transaction_date) IS NULL THEN NULL
            ELSE DATEDIFF(
                q.campaign_start_date,
                MAX(t.transaction_date)
            )
        END

    FROM tmp_cc_batch q

    LEFT JOIN stage_customer_daily_txn t
        ON q.customer_id = t.customer_id
       AND t.transaction_date < q.campaign_start_date

    GROUP BY
        q.source_set,
        q.campaign_id,
        q.customer_id,
        q.campaign_start_date;


    -- 10.2 exact prior unique items
    INSERT INTO stage_cc_unique_items (
        source_set,
        campaign_id,
        customer_id,
        prior_unique_items
    )
    SELECT
        q.source_set,
        q.campaign_id,
        q.customer_id,
        COUNT(f.item_id)
    FROM tmp_cc_batch q

    LEFT JOIN stage_customer_item_first_purchase f
        ON q.customer_id = f.customer_id
       AND f.first_purchase_date < q.campaign_start_date

    GROUP BY
        q.source_set,
        q.campaign_id,
        q.customer_id;


    -- 10.3 prior offer response
    INSERT INTO stage_cc_offer_history (
        source_set,
        campaign_id,
        customer_id,
        prior_offers_received,
        prior_offers_redeemed,
        prior_offer_redemption_rate
    )
    SELECT
        q.source_set,
        q.campaign_id,
        q.customer_id,

        COUNT(h.offer_id),

        COALESCE(SUM(h.redemption_status), 0),

        CAST(
            COALESCE(AVG(h.redemption_status), 0)
            AS DECIMAL(12,6)
        )

    FROM tmp_cc_batch q

    LEFT JOIN stage_train_offer_history h
        ON q.customer_id = h.customer_id
       AND h.campaign_start_date < q.campaign_start_date

    GROUP BY
        q.source_set,
        q.campaign_id,
        q.customer_id;


    UPDATE etl_04_progress
    SET
        next_seq = v_end_seq + 1,
        batches_completed = batches_completed + 1,
        last_batch_start = CAST(v_start_seq AS CHAR),
        last_batch_end = CAST(LEAST(v_end_seq, v_max_seq) AS CHAR),
        status =
            CASE
                WHEN v_end_seq >= v_max_seq THEN 'COMPLETE'
                ELSE 'RUNNING'
            END
    WHERE process_name = 'customer_campaign_features';

    COMMIT;

    DROP TEMPORARY TABLE IF EXISTS tmp_cc_batch;

    SELECT
        CASE
            WHEN v_end_seq >= v_max_seq THEN 'COMPLETE'
            ELSE 'PROCESSED'
        END AS status,
        v_actual_rows AS rows_processed,
        v_start_seq AS seq_start,
        LEAST(v_end_seq, v_max_seq) AS seq_end;

END$$

DELIMITER ;


-- ============================================================
-- 11. WRAPPER: RUN A FEW CUSTOMER-CAMPAIGN BATCHES PER CALL
-- ============================================================

DELIMITER $$

CREATE PROCEDURE run_customer_campaign_batches(
    IN p_batch_size INT,
    IN p_batches INT
)
proc: BEGIN

    DECLARE i INT DEFAULT 0;
    DECLARE v_status VARCHAR(20);

    IF p_batches IS NULL OR p_batches < 1 OR p_batches > 50 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'p_batches must be between 1 and 50';
    END IF;

    batch_loop: WHILE i < p_batches DO

        SELECT status
        INTO v_status
        FROM etl_04_progress
        WHERE process_name = 'customer_campaign_features';

        IF v_status = 'COMPLETE' THEN
            LEAVE batch_loop;
        END IF;

        CALL process_next_customer_campaign_batch(p_batch_size);

        SET i = i + 1;

    END WHILE;

    SELECT
        process_name,
        next_seq,
        batches_completed,
        status,
        last_batch_start,
        last_batch_end,
        updated_at
    FROM etl_04_progress
    WHERE process_name = 'customer_campaign_features';

END$$

DELIMITER ;


-- ============================================================
-- 12. OFFER-CATEGORY AFFINITY QUEUE/TABLE
--
-- This is genuinely offer-specific because coupon_id differs by offer.
-- ============================================================

CREATE TABLE stage_offer_category_affinity (
    source_set VARCHAR(10) NOT NULL,
    offer_id INT NOT NULL,
    matched_coupon_categories_180d INT NOT NULL,
    matched_category_sales_180d DECIMAL(20,2) NOT NULL,
    matched_category_txn_rows_180d BIGINT NOT NULL,
    PRIMARY KEY (source_set, offer_id)
);


CREATE TABLE stage_offer_affinity_queue (
    seq_id BIGINT NOT NULL AUTO_INCREMENT,
    source_set VARCHAR(10) NOT NULL,
    offer_id INT NOT NULL,
    PRIMARY KEY (seq_id),
    UNIQUE KEY uq_affinity_offer (source_set, offer_id)
);

INSERT INTO stage_offer_affinity_queue (
    source_set,
    offer_id
)
SELECT
    source_set,
    offer_id
FROM stage_offer_base
ORDER BY
    campaign_start_date,
    source_set,
    offer_id;


INSERT INTO etl_04_progress (
    process_name,
    next_date,
    next_seq,
    batches_completed,
    status
)
VALUES (
    'offer_affinity',
    NULL,
    1,
    0,
    'READY'
);


-- ============================================================
-- 13. ONE SMALL OFFER-AFFINITY BATCH
-- ============================================================

DELIMITER $$

CREATE PROCEDURE process_next_affinity_batch(
    IN p_batch_size INT
)
proc: BEGIN

    DECLARE v_start_seq BIGINT;
    DECLARE v_end_seq BIGINT;
    DECLARE v_max_seq BIGINT;
    DECLARE v_actual_rows INT DEFAULT 0;

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        DROP TEMPORARY TABLE IF EXISTS tmp_affinity_batch;
        RESIGNAL;
    END;

    IF p_batch_size IS NULL
       OR p_batch_size < 1
       OR p_batch_size > 2000 THEN

        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'p_batch_size must be between 1 and 2000';
    END IF;

    IF (
        SELECT status
        FROM etl_04_progress
        WHERE process_name = 'transaction_staging'
    ) <> 'COMPLETE' THEN

        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT =
                'Transaction staging is not COMPLETE yet.';
    END IF;

    SELECT next_seq
    INTO v_start_seq
    FROM etl_04_progress
    WHERE process_name = 'offer_affinity';

    SELECT MAX(seq_id)
    INTO v_max_seq
    FROM stage_offer_affinity_queue;

    IF v_start_seq IS NULL OR v_start_seq > v_max_seq THEN

        UPDATE etl_04_progress
        SET status = 'COMPLETE'
        WHERE process_name = 'offer_affinity';

        SELECT 'COMPLETE' AS status, 0 AS rows_processed;

        LEAVE proc;
    END IF;

    SET v_end_seq = v_start_seq + p_batch_size - 1;

    DROP TEMPORARY TABLE IF EXISTS tmp_affinity_batch;

    CREATE TEMPORARY TABLE tmp_affinity_batch (
        seq_id BIGINT NOT NULL,
        source_set VARCHAR(10) NOT NULL,
        offer_id INT NOT NULL,
        PRIMARY KEY (seq_id),
        INDEX idx_tmp_aff_offer (source_set, offer_id)
    );

    INSERT INTO tmp_affinity_batch (
        seq_id,
        source_set,
        offer_id
    )
    SELECT
        seq_id,
        source_set,
        offer_id
    FROM stage_offer_affinity_queue
    WHERE seq_id BETWEEN v_start_seq AND v_end_seq;

    SET v_actual_rows = ROW_COUNT();

    START TRANSACTION;

    INSERT INTO stage_offer_category_affinity (
        source_set,
        offer_id,
        matched_coupon_categories_180d,
        matched_category_sales_180d,
        matched_category_txn_rows_180d
    )
    SELECT
        b.source_set,
        b.offer_id,

        COUNT(DISTINCT s.category),

        COALESCE(SUM(s.sales_value), 0),

        COALESCE(SUM(s.transaction_rows), 0)

    FROM tmp_affinity_batch q

    JOIN stage_offer_base b
        ON q.source_set = b.source_set
       AND q.offer_id = b.offer_id

    LEFT JOIN stage_coupon_category_distinct bc
        ON b.coupon_id = bc.coupon_id

    LEFT JOIN stage_customer_category_day s
        ON b.customer_id = s.customer_id
       AND bc.category = s.category
       AND s.transaction_date < b.campaign_start_date
       AND s.transaction_date >=
           DATE_SUB(b.campaign_start_date, INTERVAL 180 DAY)

    GROUP BY
        b.source_set,
        b.offer_id;


    UPDATE etl_04_progress
    SET
        next_seq = v_end_seq + 1,
        batches_completed = batches_completed + 1,
        last_batch_start = CAST(v_start_seq AS CHAR),
        last_batch_end = CAST(LEAST(v_end_seq, v_max_seq) AS CHAR),
        status =
            CASE
                WHEN v_end_seq >= v_max_seq THEN 'COMPLETE'
                ELSE 'RUNNING'
            END
    WHERE process_name = 'offer_affinity';

    COMMIT;

    DROP TEMPORARY TABLE IF EXISTS tmp_affinity_batch;

    SELECT
        CASE
            WHEN v_end_seq >= v_max_seq THEN 'COMPLETE'
            ELSE 'PROCESSED'
        END AS status,
        v_actual_rows AS rows_processed,
        v_start_seq AS seq_start,
        LEAST(v_end_seq, v_max_seq) AS seq_end;

END$$

DELIMITER ;


-- ============================================================
-- 14. WRAPPER: RUN A FEW AFFINITY BATCHES PER CALL
-- ============================================================

DELIMITER $$

CREATE PROCEDURE run_affinity_batches(
    IN p_batch_size INT,
    IN p_batches INT
)
proc: BEGIN

    DECLARE i INT DEFAULT 0;
    DECLARE v_status VARCHAR(20);

    IF p_batches IS NULL OR p_batches < 1 OR p_batches > 50 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'p_batches must be between 1 and 50';
    END IF;

    batch_loop: WHILE i < p_batches DO

        SELECT status
        INTO v_status
        FROM etl_04_progress
        WHERE process_name = 'offer_affinity';

        IF v_status = 'COMPLETE' THEN
            LEAVE batch_loop;
        END IF;

        CALL process_next_affinity_batch(p_batch_size);

        SET i = i + 1;

    END WHILE;

    SELECT
        process_name,
        next_seq,
        batches_completed,
        status,
        last_batch_start,
        last_batch_end,
        updated_at
    FROM etl_04_progress
    WHERE process_name = 'offer_affinity';

END$$

DELIMITER ;


-- ============================================================
-- 15. HARD COMPLETENESS CHECK
--
-- Run after all three processes show COMPLETE.
-- ============================================================

DELIMITER $$

CREATE PROCEDURE assert_04_complete()
BEGIN

    DECLARE v_cc_expected BIGINT;
    DECLARE v_behavior BIGINT;
    DECLARE v_unique BIGINT;
    DECLARE v_history BIGINT;

    DECLARE v_offer_expected BIGINT;
    DECLARE v_affinity BIGINT;

    SELECT COUNT(*)
    INTO v_cc_expected
    FROM stage_customer_campaign_base;

    SELECT COUNT(*)
    INTO v_behavior
    FROM stage_cc_behavior;

    SELECT COUNT(*)
    INTO v_unique
    FROM stage_cc_unique_items;

    SELECT COUNT(*)
    INTO v_history
    FROM stage_cc_offer_history;

    SELECT COUNT(*)
    INTO v_offer_expected
    FROM stage_offer_base;

    SELECT COUNT(*)
    INTO v_affinity
    FROM stage_offer_category_affinity;

    IF v_behavior <> v_cc_expected
       OR v_unique <> v_cc_expected
       OR v_history <> v_cc_expected
       OR v_affinity <> v_offer_expected THEN

        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT =
                '04 staging is incomplete. Do not build mart_offer_features yet.';

    ELSE

        SELECT
            'PASS - all 04 staging tables are complete'
                AS validation_status,
            v_cc_expected AS customer_campaign_rows,
            v_offer_expected AS offer_rows;

    END IF;

END$$

DELIMITER ;


-- ============================================================
-- 16. FINAL MART BUILDER
--
-- This is created during setup but does nothing until you CALL it.
-- It refuses to run if staging is incomplete.
-- ============================================================

DROP PROCEDURE IF EXISTS build_mart_offer_features;

DELIMITER $$

CREATE PROCEDURE build_mart_offer_features()
BEGIN

    DECLARE v_cc_expected BIGINT;
    DECLARE v_behavior BIGINT;
    DECLARE v_unique BIGINT;
    DECLARE v_history BIGINT;
    DECLARE v_offer_expected BIGINT;
    DECLARE v_affinity BIGINT;

    SELECT COUNT(*) INTO v_cc_expected
    FROM stage_customer_campaign_base;

    SELECT COUNT(*) INTO v_behavior
    FROM stage_cc_behavior;

    SELECT COUNT(*) INTO v_unique
    FROM stage_cc_unique_items;

    SELECT COUNT(*) INTO v_history
    FROM stage_cc_offer_history;

    SELECT COUNT(*) INTO v_offer_expected
    FROM stage_offer_base;

    SELECT COUNT(*) INTO v_affinity
    FROM stage_offer_category_affinity;

    IF v_behavior <> v_cc_expected
       OR v_unique <> v_cc_expected
       OR v_history <> v_cc_expected
       OR v_affinity <> v_offer_expected THEN

        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT =
                'Staging incomplete. Run all batch processes to COMPLETE first.';

    ELSE

        DROP TABLE IF EXISTS mart_offer_features;

        CREATE TABLE mart_offer_features AS
        SELECT
            b.source_set,
            b.offer_id,
            b.campaign_id,
            b.coupon_id,
            b.customer_id,
            b.redemption_status,

            b.campaign_type,
            b.campaign_start_date,
            b.campaign_end_date,
            b.campaign_duration_days,

            COALESCE(b.eligible_item_count, 0)
                AS eligible_item_count,

            COALESCE(b.eligible_brand_count, 0)
                AS eligible_brand_count,

            COALESCE(b.eligible_category_count, 0)
                AS eligible_category_count,

            b.demographic_available,
            b.age_range,
            b.marital_status,
            b.rented,
            b.family_size,
            b.no_of_children,
            b.income_bracket,

            cb.prior_transaction_rows,
            cb.prior_active_days,
            cu.prior_unique_items,
            cb.prior_quantity,
            cb.prior_sales_value,
            cb.prior_other_discount_magnitude,
            cb.prior_coupon_discount_magnitude,
            cb.prior_coupon_discounted_rows,
            cb.active_days_30d,
            cb.sales_30d,
            cb.active_days_90d,
            cb.sales_90d,
            cb.days_since_last_purchase,

            a.matched_coupon_categories_180d,
            a.matched_category_sales_180d,
            a.matched_category_txn_rows_180d,

            CAST(
                CASE
                    WHEN COALESCE(b.eligible_category_count, 0) = 0
                        THEN 0
                    ELSE
                        a.matched_coupon_categories_180d
                        / b.eligible_category_count
                END
                AS DECIMAL(12,6)
            ) AS category_match_ratio_180d,

            oh.prior_offers_received,
            oh.prior_offers_redeemed,
            oh.prior_offer_redemption_rate

        FROM stage_offer_base b

        JOIN stage_cc_behavior cb
            ON b.source_set = cb.source_set
           AND b.campaign_id = cb.campaign_id
           AND b.customer_id = cb.customer_id

        JOIN stage_cc_unique_items cu
            ON b.source_set = cu.source_set
           AND b.campaign_id = cu.campaign_id
           AND b.customer_id = cu.customer_id

        JOIN stage_cc_offer_history oh
            ON b.source_set = oh.source_set
           AND b.campaign_id = oh.campaign_id
           AND b.customer_id = oh.customer_id

        JOIN stage_offer_category_affinity a
            ON b.source_set = a.source_set
           AND b.offer_id = a.offer_id;

        ALTER TABLE mart_offer_features
            ADD PRIMARY KEY (source_set, offer_id),
            ADD INDEX idx_mof_campaign (campaign_id),
            ADD INDEX idx_mof_customer (customer_id),
            ADD INDEX idx_mof_customer_campaign
                (customer_id, campaign_id);

        SELECT
            'mart_offer_features built successfully'
                AS status,
            COUNT(*) AS row_count
        FROM mart_offer_features;

    END IF;

END$$

DELIMITER ;


-- ============================================================
-- 17. FINAL SANITY CHECKS
--
-- Run only after mart_offer_features has been created.
-- ============================================================

-- SELECT
--     source_set,
--     COUNT(*) AS row_count
-- FROM mart_offer_features
-- GROUP BY source_set;
--
-- Expected:
-- train = 78,369
-- test  = 50,226
--
--
-- SELECT
--     COUNT(*) AS train_rows,
--     SUM(redemption_status) AS redemptions,
--     ROUND(100 * AVG(redemption_status), 4)
--         AS redemption_rate_pct
-- FROM mart_offer_features
-- WHERE source_set = 'train';
--
-- Expected:
-- train_rows = 78,369
-- redemptions = 729
-- redemption_rate_pct ≈ 0.9302
--
--
-- Leakage check:
-- SELECT
--     COUNT(*) AS leakage_violations
-- FROM stage_customer_campaign_base c
-- JOIN stage_cc_behavior b
--     ON c.source_set = b.source_set
--    AND c.campaign_id = b.campaign_id
--    AND c.customer_id = b.customer_id
-- WHERE b.last_purchase_before_campaign >= c.campaign_start_date;
--
-- Expected = 0
--
--
-- Missing offer check:
-- SELECT
--     (SELECT COUNT(*) FROM stage_offer_base)
--     -
--     (SELECT COUNT(*) FROM mart_offer_features)
--     AS missing_offer_rows;
--
-- Expected = 0
--
--
-- SELECT 'Offer feature mart built successfully.' AS status;



SELECT
    (SELECT COUNT(*) FROM offer_universe) AS offer_universe_rows,
    (SELECT COUNT(*) FROM stage_offer_base) AS stage_offer_base_rows,
    (SELECT COUNT(*) FROM stage_customer_campaign_base) AS customer_campaign_base_rows,
    (SELECT COUNT(*) FROM stage_customer_campaign_queue) AS customer_campaign_queue_rows,
    (SELECT COUNT(*) FROM stage_offer_affinity_queue) AS affinity_queue_rows;