-- =============================================================================
-- 03_conversion_analysis.sql
-- Project: E-commerce Conversion & Behaviour Analysis
-- Dialect: PostgreSQL 14+
-- Purpose: Measure overall KPIs and evaluate how purchasing conversion varies
--          across months, weekends vs weekdays, and SpecialDay proximity.
-- =============================================================================

-- -----------------------------------------------------------------------------
-- 1. Overall conversion KPIs
-- -----------------------------------------------------------------------------
-- Business question: How many visitors actually make purchases overall?
-- SQL logic: Conditional aggregation counts purchasing vs non-purchasing
--            sessions and computes conversion rate safely with NULLIF.
SELECT
    COUNT(*)                                                                  AS total_sessions,
    SUM(CASE WHEN revenue THEN 1 ELSE 0 END)                                  AS purchasing_sessions,
    SUM(CASE WHEN NOT revenue THEN 1 ELSE 0 END)                              AS non_purchasing_sessions,
    ROUND(SUM(CASE WHEN revenue THEN 1 ELSE 0 END) * 100.0 / NULLIF(COUNT(*), 0), 2) AS conversion_rate_pct,
    ROUND(SUM(CASE WHEN NOT revenue THEN 1 ELSE 0 END) * 100.0 / NULLIF(COUNT(*), 0), 2) AS non_conversion_rate_pct,
    ROUND(AVG(total_pages)::NUMERIC, 2)                                       AS avg_total_pages,
    ROUND(AVG(total_duration_sec)::NUMERIC, 2)                                AS avg_total_duration_sec,
    ROUND((AVG(bounce_rates) * 100)::NUMERIC, 2)                              AS avg_bounce_rate_pct,
    ROUND((AVG(exit_rates) * 100)::NUMERIC, 2)                                AS avg_exit_rate_pct,
    ROUND(AVG(page_values)::NUMERIC, 2)                                       AS avg_page_values
FROM ecommerce_sessions;

-- -----------------------------------------------------------------------------
-- 2. Monthly session volume, purchase share, and conversion rate
-- -----------------------------------------------------------------------------
-- Business question: How does purchasing activity vary across observed months?
-- Note: Jan and Apr are absent in the source dataset, so full-year seasonality
--       cannot be concluded from these 10 months alone.
WITH monthly AS (
    SELECT
        month_num,
        month,
        COUNT(*)                                 AS sessions,
        SUM(CASE WHEN revenue THEN 1 ELSE 0 END) AS purchases,
        ROUND(AVG(total_pages)::NUMERIC, 2)      AS avg_pages,
        ROUND((AVG(bounce_rates) * 100)::NUMERIC, 2) AS avg_bounce_pct,
        ROUND(AVG(page_values)::NUMERIC, 2)      AS avg_page_values
    FROM ecommerce_sessions
    GROUP BY month_num, month
)
SELECT
    month_num,
    month,
    sessions,
    ROUND(sessions * 100.0 / SUM(sessions) OVER (), 2)    AS session_share_pct,
    purchases,
    ROUND(purchases * 100.0 / SUM(purchases) OVER (), 2)  AS purchase_share_pct,
    ROUND(purchases * 100.0 / NULLIF(sessions, 0), 2)     AS conversion_rate_pct,
    RANK() OVER (ORDER BY purchases * 1.0 / NULLIF(sessions, 0) DESC) AS conv_rate_rank,
    avg_pages,
    avg_bounce_pct,
    avg_page_values
FROM monthly
ORDER BY month_num;

-- -----------------------------------------------------------------------------
-- 3. Weekend vs weekday performance
-- -----------------------------------------------------------------------------
-- Business question: Do weekend shoppers convert differently from weekday ones?
SELECT
    CASE WHEN weekend THEN 'Weekend' ELSE 'Weekday' END AS day_type,
    COUNT(*)                                            AS sessions,
    ROUND(COUNT(*) * 100.0 / SUM(COUNT(*)) OVER (), 2)  AS session_share_pct,
    SUM(CASE WHEN revenue THEN 1 ELSE 0 END)            AS purchases,
    ROUND(SUM(CASE WHEN revenue THEN 1 ELSE 0 END) * 100.0 / NULLIF(COUNT(*), 0), 2) AS conversion_rate_pct,
    ROUND(AVG(total_pages)::NUMERIC, 2)                 AS avg_total_pages,
    ROUND(AVG(total_duration_sec)::NUMERIC, 2)          AS avg_duration_sec,
    ROUND((AVG(bounce_rates) * 100)::NUMERIC, 2)        AS avg_bounce_pct,
    ROUND((AVG(exit_rates) * 100)::NUMERIC, 2)          AS avg_exit_pct
FROM ecommerce_sessions
GROUP BY weekend
ORDER BY weekend;

-- -----------------------------------------------------------------------------
-- 4. SpecialDay proximity analysis (and confounding check by month)
-- -----------------------------------------------------------------------------
-- Business question: Are sessions near special shopping days associated with
--                    higher or lower conversion rates?
SELECT
    special_day,
    COUNT(*)                                            AS sessions,
    ROUND(COUNT(*) * 100.0 / SUM(COUNT(*)) OVER (), 2)  AS session_share_pct,
    SUM(CASE WHEN revenue THEN 1 ELSE 0 END)            AS purchases,
    ROUND(SUM(CASE WHEN revenue THEN 1 ELSE 0 END) * 100.0 / NULLIF(COUNT(*), 0), 2) AS conversion_rate_pct,
    ROUND((AVG(bounce_rates) * 100)::NUMERIC, 2)        AS avg_bounce_pct
FROM ecommerce_sessions
GROUP BY special_day
ORDER BY special_day;

-- Confounding check: Which months contain SpecialDay > 0?
-- Insight: Every SpecialDay > 0 session occurs in Feb or May (lower-converting months).
SELECT
    month,
    CASE WHEN special_day > 0 THEN 'Near Special Day (>0)' ELSE 'Regular Day (0)' END AS day_context,
    COUNT(*)                                 AS sessions,
    SUM(CASE WHEN revenue THEN 1 ELSE 0 END) AS purchases,
    ROUND(SUM(CASE WHEN revenue THEN 1 ELSE 0 END) * 100.0 / NULLIF(COUNT(*), 0), 2) AS conversion_rate_pct
FROM ecommerce_sessions
WHERE month IN ('Feb', 'May')
GROUP BY month, CASE WHEN special_day > 0 THEN 'Near Special Day (>0)' ELSE 'Regular Day (0)' END
ORDER BY month, day_context;
