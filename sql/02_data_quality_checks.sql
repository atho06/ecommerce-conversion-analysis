-- =============================================================================
-- 02_data_quality_checks.sql
-- Project: E-commerce Conversion & Behaviour Analysis
-- Dialect: PostgreSQL 14+
-- Purpose: Systematic data-quality validation covering NULLs, exact duplicates,
--          logical anomalies, negative values, outliers, and deduplication
--          sensitivity. No rows are deleted silently.
-- =============================================================================

-- -----------------------------------------------------------------------------
-- 1. NULL value audit across all analytical columns
-- -----------------------------------------------------------------------------
-- Business question: Are there any missing values that could bias aggregates?
SELECT
    SUM(CASE WHEN administrative IS NULL THEN 1 ELSE 0 END)           AS null_admin,
    SUM(CASE WHEN administrative_duration IS NULL THEN 1 ELSE 0 END)  AS null_admin_dur,
    SUM(CASE WHEN informational IS NULL THEN 1 ELSE 0 END)            AS null_info,
    SUM(CASE WHEN informational_duration IS NULL THEN 1 ELSE 0 END)   AS null_info_dur,
    SUM(CASE WHEN product_related IS NULL THEN 1 ELSE 0 END)          AS null_prod,
    SUM(CASE WHEN product_related_duration IS NULL THEN 1 ELSE 0 END) AS null_prod_dur,
    SUM(CASE WHEN bounce_rates IS NULL THEN 1 ELSE 0 END)             AS null_bounce,
    SUM(CASE WHEN exit_rates IS NULL THEN 1 ELSE 0 END)               AS null_exit,
    SUM(CASE WHEN page_values IS NULL THEN 1 ELSE 0 END)              AS null_page_val,
    SUM(CASE WHEN special_day IS NULL THEN 1 ELSE 0 END)              AS null_special_day,
    SUM(CASE WHEN month IS NULL OR TRIM(month) = '' THEN 1 ELSE 0 END) AS null_month,
    SUM(CASE WHEN visitor_type IS NULL OR TRIM(visitor_type) = '' THEN 1 ELSE 0 END) AS null_visitor_type,
    SUM(CASE WHEN weekend IS NULL THEN 1 ELSE 0 END)                  AS null_weekend,
    SUM(CASE WHEN revenue IS NULL THEN 1 ELSE 0 END)                  AS null_revenue
FROM ecommerce_sessions;

-- -----------------------------------------------------------------------------
-- 2. Negative value check (counts, durations, rates must be >= 0)
-- -----------------------------------------------------------------------------
-- Business question: Are there any physically impossible negative numbers?
SELECT
    SUM(CASE WHEN administrative < 0 THEN 1 ELSE 0 END)           AS neg_admin,
    SUM(CASE WHEN administrative_duration < 0 THEN 1 ELSE 0 END)  AS neg_admin_dur,
    SUM(CASE WHEN informational < 0 THEN 1 ELSE 0 END)            AS neg_info,
    SUM(CASE WHEN informational_duration < 0 THEN 1 ELSE 0 END)   AS neg_info_dur,
    SUM(CASE WHEN product_related < 0 THEN 1 ELSE 0 END)          AS neg_prod,
    SUM(CASE WHEN product_related_duration < 0 THEN 1 ELSE 0 END) AS neg_prod_dur,
    SUM(CASE WHEN bounce_rates < 0 OR bounce_rates > 1 THEN 1 ELSE 0 END) AS invalid_bounce,
    SUM(CASE WHEN exit_rates < 0 OR exit_rates > 1 THEN 1 ELSE 0 END)     AS invalid_exit,
    SUM(CASE WHEN page_values < 0 THEN 1 ELSE 0 END)              AS neg_page_val,
    SUM(CASE WHEN special_day < 0 OR special_day > 1 THEN 1 ELSE 0 END)   AS invalid_special_day
FROM ecommerce_sessions;

-- -----------------------------------------------------------------------------
-- 3. Exact duplicate pattern detection (ignoring synthetic session_id)
-- -----------------------------------------------------------------------------
-- Business question: How many rows share identical feature values across all
--                    18 original columns?
WITH dup_groups AS (
    SELECT
        administrative, administrative_duration,
        informational, informational_duration,
        product_related, product_related_duration,
        bounce_rates, exit_rates, page_values, special_day,
        month, operating_systems, browser, region, traffic_type,
        visitor_type, weekend, revenue,
        COUNT(*) AS occurrences
    FROM ecommerce_sessions
    GROUP BY
        administrative, administrative_duration,
        informational, informational_duration,
        product_related, product_related_duration,
        bounce_rates, exit_rates, page_values, special_day,
        month, operating_systems, browser, region, traffic_type,
        visitor_type, weekend, revenue
    HAVING COUNT(*) > 1
)
SELECT
    COUNT(*)                  AS repeating_patterns,
    SUM(occurrences)          AS total_rows_in_dup_groups,
    SUM(occurrences - 1)      AS extra_duplicate_rows
FROM dup_groups;

-- -----------------------------------------------------------------------------
-- 4. Inspect what the 125 extra duplicate rows look like
-- -----------------------------------------------------------------------------
-- Business question: Are duplicate rows random errors, or legitimate bounced
--                    sessions that look identical due to no user/timestamp ID?
SELECT
    COUNT(*) AS extra_duplicate_rows,
    SUM(CASE WHEN revenue THEN 1 ELSE 0 END) AS purchasing_dups,
    SUM(CASE WHEN bounce_rates = 0.2 THEN 1 ELSE 0 END) AS bounce_at_cap_dups,
    SUM(CASE WHEN total_pages <= 2 THEN 1 ELSE 0 END) AS low_page_dups,
    SUM(CASE WHEN visitor_type = 'Returning_Visitor' THEN 1 ELSE 0 END) AS returning_dups
FROM ecommerce_sessions
WHERE is_duplicate_extra = TRUE;

-- -----------------------------------------------------------------------------
-- 5. Sensitivity check: Conversion rate with vs without exact duplicates
-- -----------------------------------------------------------------------------
-- Business question: How much does excluding the 125 repeated bounce rows
--                    change the overall conversion rate?
-- Interpretation: Keeping all 12,330 sessions is our primary basis because
--                 identical 1-page bounces occur naturally without a timestamp.
SELECT
    'All sessions (primary)' AS dataset_scope,
    COUNT(*) AS sessions,
    SUM(CASE WHEN revenue THEN 1 ELSE 0 END) AS purchases,
    ROUND(SUM(CASE WHEN revenue THEN 1 ELSE 0 END) * 100.0 / NULLIF(COUNT(*), 0), 2) AS conversion_rate_pct
FROM ecommerce_sessions
UNION ALL
SELECT
    'Deduplicated (sensitivity)' AS dataset_scope,
    COUNT(*) AS sessions,
    SUM(CASE WHEN revenue THEN 1 ELSE 0 END) AS purchases,
    ROUND(SUM(CASE WHEN revenue THEN 1 ELSE 0 END) * 100.0 / NULLIF(COUNT(*), 0), 2) AS conversion_rate_pct
FROM ecommerce_sessions
WHERE is_duplicate_extra = FALSE;

-- -----------------------------------------------------------------------------
-- 6. Logical consistency anomalies summary
-- -----------------------------------------------------------------------------
-- Business question: Are there page-count vs duration mismatches, zero-page
--                    sessions, or sessions where BounceRates > ExitRates?
SELECT
    SUM(CASE WHEN total_pages = 0 THEN 1 ELSE 0 END)                                AS zero_total_pages,
    SUM(CASE WHEN administrative > 0 AND administrative_duration = 0 THEN 1 ELSE 0 END) AS admin_pages_zero_dur,
    SUM(CASE WHEN informational > 0 AND informational_duration = 0 THEN 1 ELSE 0 END)   AS info_pages_zero_dur,
    SUM(CASE WHEN product_related > 0 AND product_related_duration = 0 THEN 1 ELSE 0 END) AS prod_pages_zero_dur,
    SUM(CASE WHEN bounce_rates > exit_rates THEN 1 ELSE 0 END)                      AS bounce_gt_exit,
    SUM(CASE WHEN bounce_rates = 0.2 THEN 1 ELSE 0 END)                             AS bounce_capped_at_0_2,
    SUM(CASE WHEN exit_rates = 0.2 THEN 1 ELSE 0 END)                               AS exit_capped_at_0_2
FROM ecommerce_sessions;

-- -----------------------------------------------------------------------------
-- 7. Top 10 longest product-browsing durations (outlier inspection)
-- -----------------------------------------------------------------------------
-- Business question: What do extreme product-related duration records look like?
-- Note: Extreme durations are retained (flagged via is_duration_outlier_99p)
--       and complemented with median reporting so outliers do not skew insights.
SELECT
    session_id,
    month,
    visitor_type,
    product_related,
    ROUND(product_related_duration::NUMERIC, 2)        AS prod_dur_sec,
    ROUND((product_related_duration / 3600.0)::NUMERIC, 2) AS prod_dur_hours,
    ROUND(page_values::NUMERIC, 2)                     AS page_values,
    revenue
FROM ecommerce_sessions
ORDER BY product_related_duration DESC
LIMIT 10;

-- -----------------------------------------------------------------------------
-- 8. Categorical value validation
-- -----------------------------------------------------------------------------
-- Business question: Are there unexpected labels or trailing whitespace in
--                    text category columns? (Raw 'June' was standardized to 'Jun'.)
SELECT 'visitor_type' AS column_name, visitor_type AS value, COUNT(*) AS sessions
FROM ecommerce_sessions
GROUP BY visitor_type
UNION ALL
SELECT 'month', month, COUNT(*)
FROM ecommerce_sessions
GROUP BY month
ORDER BY column_name, sessions DESC;
