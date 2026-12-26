-- =============================================================================
-- 01_data_exploration.sql
-- Project: E-commerce Conversion & Behaviour Analysis
-- Dialect: PostgreSQL 14+
-- Purpose: Set up the PostgreSQL table, load the cleaned dataset, verify row
--          counts, and perform initial structural exploration.
--
-- Dataset source:
--   UCI ML Repository - Online Shoppers Purchasing Intention Dataset (ID: 468)
--   Raw file (untouched):  data/raw/online_shoppers_intention.csv (12,330 x 18)
--   Cleaned file loaded:   data/processed/online_shoppers_cleaned.csv (12,330 x 28)
--
-- Note on SQL setup:
--   Create the database first in psql:
--     CREATE DATABASE ecommerce_conversion;
--     \c ecommerce_conversion
--   Then load the CSV from your repo root using psql's client-side \copy:
--     \copy ecommerce_sessions FROM 'data/processed/online_shoppers_cleaned.csv' WITH (FORMAT csv, HEADER true);
-- =============================================================================

DROP TABLE IF EXISTS ecommerce_sessions;

CREATE TABLE ecommerce_sessions (
    session_id                INTEGER PRIMARY KEY,
    administrative            INTEGER          NOT NULL,
    administrative_duration   DOUBLE PRECISION NOT NULL,
    informational             INTEGER          NOT NULL,
    informational_duration    DOUBLE PRECISION NOT NULL,
    product_related           INTEGER          NOT NULL,
    product_related_duration  DOUBLE PRECISION NOT NULL,
    bounce_rates              DOUBLE PRECISION NOT NULL,
    exit_rates                DOUBLE PRECISION NOT NULL,
    page_values               DOUBLE PRECISION NOT NULL,
    special_day               DOUBLE PRECISION NOT NULL,
    month                     VARCHAR(10)      NOT NULL,
    operating_systems         INTEGER          NOT NULL, -- anonymized categorical code
    browser                   INTEGER          NOT NULL, -- anonymized categorical code
    region                    INTEGER          NOT NULL, -- anonymized categorical code
    traffic_type              INTEGER          NOT NULL, -- anonymized categorical code
    visitor_type              VARCHAR(30)      NOT NULL,
    weekend                   BOOLEAN          NOT NULL,
    revenue                   BOOLEAN          NOT NULL,
    month_num                 INTEGER          NOT NULL,
    total_pages               INTEGER          NOT NULL,
    total_duration_sec        DOUBLE PRECISION NOT NULL,
    is_duplicate_extra        BOOLEAN          NOT NULL,
    has_zero_total_pages      BOOLEAN          NOT NULL,
    has_bounce_gt_exit        BOOLEAN          NOT NULL,
    is_duration_outlier_99p   BOOLEAN          NOT NULL,
    engagement_tier           VARCHAR(30)      NOT NULL,
    has_page_value            BOOLEAN          NOT NULL
);

-- -----------------------------------------------------------------------------
-- 1. Verify imported row count matches the raw UCI source (expected: 12,330)
-- -----------------------------------------------------------------------------
-- Business question: Did every source session import cleanly without truncation?
-- SQL logic: Compare COUNT(*) against the expected 12,330 rows.
SELECT
    COUNT(*) AS total_rows,
    COUNT(DISTINCT session_id) AS distinct_session_ids,
    CASE
        WHEN COUNT(*) = 12330 THEN 'PASS'
        ELSE 'FAIL - CHECK IMPORT'
    END AS row_count_check
FROM ecommerce_sessions;

-- -----------------------------------------------------------------------------
-- 2. Inspect a sample of records
-- -----------------------------------------------------------------------------
-- Business question: Do imported values look aligned with the CSV schema?
SELECT
    session_id,
    month,
    visitor_type,
    traffic_type,
    product_related,
    ROUND(product_related_duration::NUMERIC, 2) AS product_dur_sec,
    ROUND(bounce_rates::NUMERIC, 4)             AS bounce_rate,
    ROUND(exit_rates::NUMERIC, 4)               AS exit_rate,
    ROUND(page_values::NUMERIC, 2)              AS page_value,
    weekend,
    revenue
FROM ecommerce_sessions
ORDER BY session_id
LIMIT 10;

-- -----------------------------------------------------------------------------
-- 3. Cardinality of categorical and anonymized code columns
-- -----------------------------------------------------------------------------
-- Business question: How many distinct categories exist in each grouping column?
-- Note: operating_systems, browser, region, and traffic_type are integer codes,
--       NOT quantitative measurements.
SELECT
    COUNT(DISTINCT month)             AS distinct_months,
    COUNT(DISTINCT visitor_type)      AS distinct_visitor_types,
    COUNT(DISTINCT weekend)           AS distinct_weekend_flags,
    COUNT(DISTINCT operating_systems) AS distinct_os_codes,
    COUNT(DISTINCT browser)           AS distinct_browser_codes,
    COUNT(DISTINCT region)            AS distinct_region_codes,
    COUNT(DISTINCT traffic_type)      AS distinct_traffic_codes,
    COUNT(DISTINCT special_day)       AS distinct_special_day_values,
    COUNT(DISTINCT revenue)           AS distinct_revenue_flags
FROM ecommerce_sessions;

-- -----------------------------------------------------------------------------
-- 4. Target variable (revenue) distribution
-- -----------------------------------------------------------------------------
-- Business question: How balanced are purchasing vs non-purchasing sessions?
SELECT
    revenue,
    COUNT(*) AS sessions,
    ROUND(COUNT(*) * 100.0 / SUM(COUNT(*)) OVER (), 2) AS share_pct
FROM ecommerce_sessions
GROUP BY revenue
ORDER BY revenue DESC;

-- -----------------------------------------------------------------------------
-- 5. Summary ranges for key numerical metrics
-- -----------------------------------------------------------------------------
-- Business question: What are the min, average, and max values across core
--                    browsing and Google Analytics metrics?
SELECT
    'administrative' AS metric,
    MIN(administrative) AS min_val,
    ROUND(AVG(administrative)::NUMERIC, 2) AS avg_val,
    MAX(administrative) AS max_val
FROM ecommerce_sessions
UNION ALL
SELECT 'informational', MIN(informational), ROUND(AVG(informational)::NUMERIC, 2), MAX(informational)
FROM ecommerce_sessions
UNION ALL
SELECT 'product_related', MIN(product_related), ROUND(AVG(product_related)::NUMERIC, 2), MAX(product_related)
FROM ecommerce_sessions
UNION ALL
SELECT 'product_related_duration_sec', ROUND(MIN(product_related_duration)::NUMERIC, 2), ROUND(AVG(product_related_duration)::NUMERIC, 2), ROUND(MAX(product_related_duration)::NUMERIC, 2)
FROM ecommerce_sessions
UNION ALL
SELECT 'bounce_rates', ROUND(MIN(bounce_rates)::NUMERIC, 4), ROUND(AVG(bounce_rates)::NUMERIC, 4), ROUND(MAX(bounce_rates)::NUMERIC, 4)
FROM ecommerce_sessions
UNION ALL
SELECT 'exit_rates', ROUND(MIN(exit_rates)::NUMERIC, 4), ROUND(AVG(exit_rates)::NUMERIC, 4), ROUND(MAX(exit_rates)::NUMERIC, 4)
FROM ecommerce_sessions
UNION ALL
SELECT 'page_values', ROUND(MIN(page_values)::NUMERIC, 2), ROUND(AVG(page_values)::NUMERIC, 2), ROUND(MAX(page_values)::NUMERIC, 2)
FROM ecommerce_sessions;

-- -----------------------------------------------------------------------------
-- 6. Calendar coverage check (which months are present?)
-- -----------------------------------------------------------------------------
-- Business question: Does the dataset cover a full 12-month calendar year?
-- Expected finding: Only 10 months appear; Jan and Apr are absent.
SELECT
    month_num,
    month,
    COUNT(*) AS sessions
FROM ecommerce_sessions
GROUP BY month_num, month
ORDER BY month_num;
