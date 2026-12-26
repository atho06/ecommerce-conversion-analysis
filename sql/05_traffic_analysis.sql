-- =============================================================================
-- 05_traffic_analysis.sql
-- Project: E-commerce Conversion & Behaviour Analysis
-- Dialect: PostgreSQL 14+
-- Purpose: Analyse session volume, purchase share, and conversion rate across
--          traffic sources (anonymized IDs), plus region, OS, and browser.
--          Volume thresholds prevent small-sample noise from distorting ranks.
-- =============================================================================

-- -----------------------------------------------------------------------------
-- 1. All 20 traffic sources with volume-tier flags
-- -----------------------------------------------------------------------------
-- Business question: How are sessions and purchases distributed across all
--                    anonymized traffic types?
SELECT
    traffic_type,
    COUNT(*)                                              AS sessions,
    ROUND(COUNT(*) * 100.0 / SUM(COUNT(*)) OVER (), 2)    AS session_share_pct,
    SUM(CASE WHEN revenue THEN 1 ELSE 0 END)              AS purchases,
    ROUND(SUM(CASE WHEN revenue THEN 1 ELSE 0 END) * 100.0 /
          SUM(SUM(CASE WHEN revenue THEN 1 ELSE 0 END)) OVER (), 2) AS purchase_share_pct,
    ROUND(SUM(CASE WHEN revenue THEN 1 ELSE 0 END) * 100.0 / NULLIF(COUNT(*), 0), 2) AS conversion_rate_pct,
    ROUND((AVG(bounce_rates) * 100)::NUMERIC, 2)          AS avg_bounce_pct,
    ROUND(AVG(page_values)::NUMERIC, 2)                   AS avg_page_values,
    CASE
        WHEN COUNT(*) >= 1000 THEN 'High Volume (>=1000)'
        WHEN COUNT(*) >= 100  THEN 'Mid Volume (100-999)'
        ELSE 'Low Volume (<100) - Caution'
    END AS volume_tier
FROM ecommerce_sessions
GROUP BY traffic_type
ORDER BY sessions DESC;

-- -----------------------------------------------------------------------------
-- 2. Fair comparison: Traffic sources with sufficient volume (>= 100 sessions)
-- -----------------------------------------------------------------------------
-- Business question: Among traffic sources with meaningful volume, which ones
--                    are associated with stronger vs weaker conversion?
-- SQL logic: HAVING filters out small-sample codes (e.g., TrafficType 16, n=3)
--            before ranking conversion performance.
SELECT
    traffic_type,
    COUNT(*)                                 AS sessions,
    SUM(CASE WHEN revenue THEN 1 ELSE 0 END) AS purchases,
    ROUND(SUM(CASE WHEN revenue THEN 1 ELSE 0 END) * 100.0 / NULLIF(COUNT(*), 0), 2) AS conversion_rate_pct,
    RANK() OVER (ORDER BY SUM(CASE WHEN revenue THEN 1 ELSE 0 END) * 1.0 / NULLIF(COUNT(*), 0) DESC) AS conv_rank,
    ROUND((AVG(bounce_rates) * 100)::NUMERIC, 2) AS avg_bounce_pct,
    ROUND(AVG(total_pages)::NUMERIC, 2)          AS avg_total_pages
FROM ecommerce_sessions
GROUP BY traffic_type
HAVING COUNT(*) >= 100
ORDER BY conversion_rate_pct DESC;

-- -----------------------------------------------------------------------------
-- 3. Comparing traffic source conversion against the overall baseline (15.47%)
-- -----------------------------------------------------------------------------
-- Business question: Which high-volume sources underperform or outperform the
--                    site-wide average, and how many sessions are affected?
WITH baseline AS (
    SELECT AVG(CASE WHEN revenue THEN 1.0 ELSE 0.0 END) AS site_conv_rate
    FROM ecommerce_sessions
),
traffic_stats AS (
    SELECT
        traffic_type,
        COUNT(*)                                 AS sessions,
        SUM(CASE WHEN revenue THEN 1 ELSE 0 END) AS purchases,
        AVG(CASE WHEN revenue THEN 1.0 ELSE 0.0 END) AS conv_rate
    FROM ecommerce_sessions
    GROUP BY traffic_type
    HAVING COUNT(*) >= 100
)
SELECT
    t.traffic_type,
    t.sessions,
    t.purchases,
    ROUND((t.conv_rate * 100)::NUMERIC, 2) AS conv_rate_pct,
    ROUND((b.site_conv_rate * 100)::NUMERIC, 2) AS site_avg_pct,
    ROUND(((t.conv_rate - b.site_conv_rate) * 100)::NUMERIC, 2) AS diff_vs_avg_pp,
    CASE
        WHEN t.conv_rate >= b.site_conv_rate THEN 'Above Average'
        ELSE 'Below Average'
    END AS performance_band
FROM traffic_stats t
CROSS JOIN baseline b
ORDER BY diff_vs_avg_pp DESC;

-- -----------------------------------------------------------------------------
-- 4. Regional performance (anonymized Region codes 1-9)
-- -----------------------------------------------------------------------------
-- Business question: Does conversion vary meaningfully across regions?
SELECT
    region,
    COUNT(*)                                              AS sessions,
    ROUND(COUNT(*) * 100.0 / SUM(COUNT(*)) OVER (), 2)    AS session_share_pct,
    SUM(CASE WHEN revenue THEN 1 ELSE 0 END)              AS purchases,
    ROUND(SUM(CASE WHEN revenue THEN 1 ELSE 0 END) * 100.0 / NULLIF(COUNT(*), 0), 2) AS conversion_rate_pct,
    ROUND(AVG(page_values)::NUMERIC, 2)                   AS avg_page_values
FROM ecommerce_sessions
GROUP BY region
ORDER BY sessions DESC;

-- -----------------------------------------------------------------------------
-- 5. Operating System comparison (codes with >= 50 sessions highlighted)
-- -----------------------------------------------------------------------------
-- Business question: Are there notable conversion gaps across operating systems?
SELECT
    operating_systems,
    COUNT(*)                                              AS sessions,
    ROUND(COUNT(*) * 100.0 / SUM(COUNT(*)) OVER (), 2)    AS session_share_pct,
    SUM(CASE WHEN revenue THEN 1 ELSE 0 END)              AS purchases,
    ROUND(SUM(CASE WHEN revenue THEN 1 ELSE 0 END) * 100.0 / NULLIF(COUNT(*), 0), 2) AS conversion_rate_pct,
    ROUND((AVG(bounce_rates) * 100)::NUMERIC, 2)          AS avg_bounce_pct,
    ROUND(AVG(total_pages)::NUMERIC, 2)                   AS avg_total_pages
FROM ecommerce_sessions
GROUP BY operating_systems
ORDER BY sessions DESC;

-- -----------------------------------------------------------------------------
-- 6. Browser comparison (filtering >= 100 sessions for reliable comparison)
-- -----------------------------------------------------------------------------
-- Business question: Among widely used browsers, are any associated with
--                    unusually low conversion or elevated bounce rates?
SELECT
    browser,
    COUNT(*)                                 AS sessions,
    SUM(CASE WHEN revenue THEN 1 ELSE 0 END) AS purchases,
    ROUND(SUM(CASE WHEN revenue THEN 1 ELSE 0 END) * 100.0 / NULLIF(COUNT(*), 0), 2) AS conversion_rate_pct,
    ROUND((AVG(bounce_rates) * 100)::NUMERIC, 2) AS avg_bounce_pct,
    ROUND((AVG(exit_rates) * 100)::NUMERIC, 2)   AS avg_exit_pct
FROM ecommerce_sessions
GROUP BY browser
HAVING COUNT(*) >= 100
ORDER BY sessions DESC;
