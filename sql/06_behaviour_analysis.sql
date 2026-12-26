-- =============================================================================
-- 06_behaviour_analysis.sql
-- Project: E-commerce Conversion & Behaviour Analysis
-- Dialect: PostgreSQL 14+
-- Purpose: Compare browsing intensity, page types, durations, bounce/exit rates,
--          and PageValues between purchasing and non-purchasing sessions.
--          Note: Associations observed here do NOT prove causation.
-- =============================================================================

-- -----------------------------------------------------------------------------
-- 1. Purchasing vs Non-Purchasing browsing profile (averages)
-- -----------------------------------------------------------------------------
-- Business question: How do browsing patterns differ between sessions that end
--                    in a purchase and those that do not?
SELECT
    CASE WHEN revenue THEN 'Purchasing' ELSE 'Non-Purchasing' END AS session_outcome,
    COUNT(*)                                                      AS sessions,
    ROUND(AVG(administrative)::NUMERIC, 2)                        AS avg_admin_pages,
    ROUND(AVG(administrative_duration)::NUMERIC, 2)               AS avg_admin_dur_sec,
    ROUND(AVG(informational)::NUMERIC, 2)                         AS avg_info_pages,
    ROUND(AVG(informational_duration)::NUMERIC, 2)                AS avg_info_dur_sec,
    ROUND(AVG(product_related)::NUMERIC, 2)                       AS avg_prod_pages,
    ROUND(AVG(product_related_duration)::NUMERIC, 2)              AS avg_prod_dur_sec,
    ROUND(AVG(total_pages)::NUMERIC, 2)                           AS avg_total_pages,
    ROUND(AVG(total_duration_sec)::NUMERIC, 2)                    AS avg_total_dur_sec,
    ROUND((AVG(bounce_rates) * 100)::NUMERIC, 2)                  AS avg_bounce_pct,
    ROUND((AVG(exit_rates) * 100)::NUMERIC, 2)                    AS avg_exit_pct,
    ROUND(AVG(page_values)::NUMERIC, 2)                           AS avg_page_values
FROM ecommerce_sessions
GROUP BY revenue
ORDER BY revenue DESC;

-- -----------------------------------------------------------------------------
-- 2. Median comparison (PostgreSQL ordered-set aggregate)
-- -----------------------------------------------------------------------------
-- Business question: Because durations and page counts are right-skewed, what
--                    does a "typical" (median) purchasing vs non-purchasing
--                    session look like?
-- Note: PERCENTILE_CONT is standard PostgreSQL syntax.
SELECT
    CASE WHEN revenue THEN 'Purchasing' ELSE 'Non-Purchasing' END AS session_outcome,
    PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY total_pages)             AS median_total_pages,
    ROUND(PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY total_duration_sec)::NUMERIC, 2) AS median_total_dur_sec,
    ROUND(PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY product_related)::NUMERIC, 2)    AS median_prod_pages,
    ROUND(PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY page_values)::NUMERIC, 2)        AS median_page_values
FROM ecommerce_sessions
GROUP BY revenue
ORDER BY revenue DESC;

-- -----------------------------------------------------------------------------
-- 3. Engagement tier analysis (grouped by total page views)
-- -----------------------------------------------------------------------------
-- Business question: How does conversion rate change as total page views rise?
SELECT
    engagement_tier,
    COUNT(*)                                              AS sessions,
    ROUND(COUNT(*) * 100.0 / SUM(COUNT(*)) OVER (), 2)    AS session_share_pct,
    SUM(CASE WHEN revenue THEN 1 ELSE 0 END)              AS purchases,
    ROUND(SUM(CASE WHEN revenue THEN 1 ELSE 0 END) * 100.0 /
          SUM(SUM(CASE WHEN revenue THEN 1 ELSE 0 END)) OVER (), 2) AS purchase_share_pct,
    ROUND(SUM(CASE WHEN revenue THEN 1 ELSE 0 END) * 100.0 / NULLIF(COUNT(*), 0), 2) AS conversion_rate_pct,
    ROUND((AVG(bounce_rates) * 100)::NUMERIC, 2)          AS avg_bounce_pct,
    ROUND((AVG(exit_rates) * 100)::NUMERIC, 2)            AS avg_exit_pct
FROM ecommerce_sessions
GROUP BY engagement_tier
ORDER BY MIN(total_pages);

-- -----------------------------------------------------------------------------
-- 4. Product-related duration quartiles (NTILE window function)
-- -----------------------------------------------------------------------------
-- Business question: Across 4 equal-sized time-spent buckets, how does
--                    conversion rate scale with product-page duration?
WITH quartiles AS (
    SELECT
        revenue,
        product_related_duration,
        bounce_rates,
        NTILE(4) OVER (ORDER BY product_related_duration) AS dur_quartile
    FROM ecommerce_sessions
)
SELECT
    dur_quartile,
    COUNT(*)                                         AS sessions,
    ROUND(MIN(product_related_duration)::NUMERIC, 2) AS min_dur_sec,
    ROUND(MAX(product_related_duration)::NUMERIC, 2) AS max_dur_sec,
    SUM(CASE WHEN revenue THEN 1 ELSE 0 END)         AS purchases,
    ROUND(SUM(CASE WHEN revenue THEN 1 ELSE 0 END) * 100.0 / NULLIF(COUNT(*), 0), 2) AS conversion_rate_pct,
    ROUND((AVG(bounce_rates) * 100)::NUMERIC, 2)     AS avg_bounce_pct
FROM quartiles
GROUP BY dur_quartile
ORDER BY dur_quartile;

-- -----------------------------------------------------------------------------
-- 5. Bounce rate buckets and conversion
-- -----------------------------------------------------------------------------
-- Business question: How sharply does conversion drop when session bounce rate
--                    rises?
SELECT
    CASE
        WHEN bounce_rates = 0     THEN '0% (No Bounce)'
        WHEN bounce_rates <= 0.02 THEN '0.01% - 2%'
        WHEN bounce_rates <= 0.05 THEN '2.01% - 5%'
        WHEN bounce_rates < 0.20  THEN '5.01% - 19.99%'
        ELSE '20% (Dataset Cap)'
    END AS bounce_bucket,
    COUNT(*)                                 AS sessions,
    SUM(CASE WHEN revenue THEN 1 ELSE 0 END) AS purchases,
    ROUND(SUM(CASE WHEN revenue THEN 1 ELSE 0 END) * 100.0 / NULLIF(COUNT(*), 0), 2) AS conversion_rate_pct
FROM ecommerce_sessions
GROUP BY bounce_bucket
ORDER BY MIN(bounce_rates);

-- -----------------------------------------------------------------------------
-- 6. PageValues > 0 association check (IMPORTANT: NOT causal!)
-- -----------------------------------------------------------------------------
-- Business question: How strongly is positive PageValues associated with
--                    completed purchases?
-- Caveat: Google Analytics computes PageValues using completed transactions,
--         so this reflects post-hoc association rather than a causal driver.
SELECT
    CASE WHEN page_values > 0 THEN 'PageValues > 0' ELSE 'PageValues = 0' END AS page_value_group,
    COUNT(*)                                              AS sessions,
    ROUND(COUNT(*) * 100.0 / SUM(COUNT(*)) OVER (), 2)    AS session_share_pct,
    SUM(CASE WHEN revenue THEN 1 ELSE 0 END)              AS purchases,
    ROUND(SUM(CASE WHEN revenue THEN 1 ELSE 0 END) * 100.0 /
          SUM(SUM(CASE WHEN revenue THEN 1 ELSE 0 END)) OVER (), 2) AS purchase_share_pct,
    ROUND(SUM(CASE WHEN revenue THEN 1 ELSE 0 END) * 100.0 / NULLIF(COUNT(*), 0), 2) AS conversion_rate_pct
FROM ecommerce_sessions
GROUP BY CASE WHEN page_values > 0 THEN 'PageValues > 0' ELSE 'PageValues = 0' END
ORDER BY page_value_group DESC;
