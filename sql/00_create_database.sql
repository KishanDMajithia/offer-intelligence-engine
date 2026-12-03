-- ============================================================
-- 00_create_database.sql
-- Project: Digital Retail Offer Intelligence
-- Purpose: create database, source tables and useful indexes.
-- MySQL 8.x recommended.
-- ============================================================





DROP DATABASE IF EXISTS digital_offer_analytics;
CREATE DATABASE digital_offer_analytics
  CHARACTER SET utf8mb4
  COLLATE utf8mb4_0900_ai_ci;

USE digital_offer_analytics;

CREATE TABLE campaign_data (
    campaign_id   INT PRIMARY KEY,
    campaign_type VARCHAR(10) NOT NULL,
    start_date    DATE NOT NULL,
    end_date      DATE NOT NULL
);

-- Grain: one historical customer-coupon-campaign impression.
CREATE TABLE train (
    id                INT PRIMARY KEY,
    campaign_id       INT NOT NULL,
    coupon_id         INT NOT NULL,
    customer_id       INT NOT NULL,
    redemption_status TINYINT NOT NULL,
    INDEX idx_train_campaign (campaign_id),
    INDEX idx_train_coupon (coupon_id),
    INDEX idx_train_customer (customer_id),
    INDEX idx_train_customer_campaign (customer_id, campaign_id)
);

-- Grain: one future/test customer-coupon-campaign impression.
CREATE TABLE test (
    id          INT PRIMARY KEY,
    campaign_id INT NOT NULL,
    coupon_id   INT NOT NULL,
    customer_id INT NOT NULL,
    INDEX idx_test_campaign (campaign_id),
    INDEX idx_test_coupon (coupon_id),
    INDEX idx_test_customer (customer_id),
    INDEX idx_test_customer_campaign (customer_id, campaign_id)
);

-- Bridge: one row per valid coupon-item combination.
CREATE TABLE coupon_item_mapping (
    coupon_id INT NOT NULL,
    item_id   INT NOT NULL,
    PRIMARY KEY (coupon_id, item_id),
    INDEX idx_cim_item (item_id)
);

-- Keep labelled family fields as text; do not force false numeric meaning.
CREATE TABLE customer_demographics (
    customer_id    INT PRIMARY KEY,
    age_range      VARCHAR(20),
    marital_status VARCHAR(20),
    rented         TINYINT,
    family_size    VARCHAR(20),
    no_of_children VARCHAR(20),
    income_bracket INT
);

CREATE TABLE item_data (
    item_id    INT PRIMARY KEY,
    brand      INT,
    brand_type VARCHAR(30),
    category   VARCHAR(100),
    INDEX idx_item_brand (brand),
    INDEX idx_item_category (category),
    INDEX idx_item_brand_type (brand_type)
);

-- Source contains no transaction_id, so a surrogate key is created.
-- IMPORTANT: coupon_discount is not linked to coupon_id in this table.
CREATE TABLE customer_transaction_data (
    transaction_row_id BIGINT AUTO_INCREMENT PRIMARY KEY,
    transaction_date   DATE NOT NULL,
    customer_id        INT NOT NULL,
    item_id            INT NOT NULL,
    quantity           INT,
    selling_price      DECIMAL(14,2),
    other_discount     DECIMAL(14,2),
    coupon_discount    DECIMAL(14,2),
    INDEX idx_tx_customer_date (customer_id, transaction_date),
    INDEX idx_tx_customer_item_date (customer_id, item_id, transaction_date),
    INDEX idx_tx_item (item_id),
    INDEX idx_tx_date (transaction_date)
);

SELECT 'Database and source tables created.' AS status;
