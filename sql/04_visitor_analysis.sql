-- =============================================================================
-- 04_visitor_analysis.sql
-- Project: E-commerce Conversion & Behaviour Analysis
-- Dialect: PostgreSQL 14+
-- Purpose: Compare conversion rates, browsing patterns, traffic mix, and
--          monthly share across New, Returning, and Other visitor segments.
-- =============================================================================

-- -----------------------------------------------------------------------------
-- 1. Conversion rate and browsing patterns by visitor type
-- -----------------------------------------------------------------------------
-- Business question: Which visitor segments convert better, and how do their
--                    browsing habits differ?
SELECT
    visitor_type,
    COUNT(*)                                              AS sessions,
    ROUND(COUNT(*) * 100.0 / SUM(COUNT(*)) OVER (), 2)    AS session_share_pct,
    SUM(CASE WHEN revenue THEN 1 ELSE 0 END)              AS purchases,
    ROUND(SUM(CASE WHEN revenue THEN 1 ELSE 0 END) * 100.0 /
          SUM(SUM(CASE WHEN revenue THEN 1 ELSE 0 END)) OVER (), 2) AS purchase_share_pct,
    ROUND(SUM(CASE WHEN revenue THEN 1 ELSE 0 END) * 100.0 / NULLIF(COUNT(*), 0), 2) AS conversion_rate_pct,
    ROUND(AVG(total_pages)::NUMERIC, 2)                   AS avg_total_pages,
    ROUND(AVG(total_duration_sec)::NUMERIC, 2)            AS avg_duration_sec,
    ROUND((AVG(bounce_rates) * 100)::NUMERIC, 2)          AS avg_bounce_pct,
    ROUND((AVG(exit_rates) * 100)::NUMERIC, 2)            AS avg_exit_pct,
    ROUND(AVG(page_values)::NUMERIC, 2)                   AS avg_page_values
FROM ecommerce_sessions
GROUP BY visitor_type
ORDER BY sessions DESC;

-- -----------------------------------------------------------------------------
-- 2. Visitor type x Weekend conversion comparison
-- -----------------------------------------------------------------------------
-- Business question: Does the weekend conversion lift hold for both New and
--                    Returning visitors?
SELECT
    visitor_type,
    CASE WHEN weekend THEN 'Weekend' ELSE 'Weekday' END AS day_type,
    COUNT(*)                                            AS sessions,
    SUM(CASE WHEN revenue THEN 1 ELSE 0 END)            AS purchases,
    ROUND(SUM(CASE WHEN revenue THEN 1 ELSE 0 END) * 100.0 / NULLIF(COUNT(*), 0), 2) AS conversion_rate_pct
FROM ecommerce_sessions
WHERE visitor_type IN ('New_Visitor', 'Returning_Visitor')
GROUP BY visitor_type, weekend
ORDER BY visitor_type, weekend;

-- -----------------------------------------------------------------------------
-- 3. Visitor type x Top 6 Traffic Types (checking for channel-mix confounding)
-- -----------------------------------------------------------------------------
-- Business question: Do New Visitors convert higher simply because they arrive
--                    from better traffic sources, or within the same sources too?
WITH top_traffic AS (
    SELECT traffic_type
    FROM ecommerce_sessions
    GROUP BY traffic_type
    ORDER BY COUNT(*) DESC
    LIMIT 6
)
SELECT
    s.traffic_type,
    s.visitor_type,
    COUNT(*)                                 AS sessions,
    SUM(CASE WHEN s.revenue THEN 1 ELSE 0 END) AS purchases,
    ROUND(SUM(CASE WHEN s.revenue THEN 1 ELSE 0 END) * 100.0 / NULLIF(COUNT(*), 0), 2) AS conversion_rate_pct
FROM ecommerce_sessions s
INNER JOIN top_traffic t
    ON s.traffic_type = t.traffic_type
WHERE s.visitor_type IN ('New_Visitor', 'Returning_Visitor')
GROUP BY s.traffic_type, s.visitor_type
ORDER BY s.traffic_type, s.visitor_type;

-- -----------------------------------------------------------------------------
-- 4. Monthly visitor composition and conversion by visitor type
-- -----------------------------------------------------------------------------
-- Business question: How does the share of New vs Returning visitors shift
--                    across the 10 observed months?
SELECT
    month_num,
    month,
    COUNT(*) AS total_sessions,
    ROUND(SUM(CASE WHEN visitor_type = 'New_Visitor' THEN 1 ELSE 0 END) * 100.0 / COUNT(*), 2)       AS new_share_pct,
    ROUND(SUM(CASE WHEN visitor_type = 'Returning_Visitor' THEN 1 ELSE 0 END) * 100.0 / COUNT(*), 2) AS returning_share_pct,
    ROUND(SUM(CASE WHEN visitor_type = 'Other' THEN 1 ELSE 0 END) * 100.0 / COUNT(*), 2)             AS other_share_pct,
    ROUND(SUM(CASE WHEN visitor_type = 'New_Visitor' AND revenue THEN 1 ELSE 0 END) * 100.0 /
          NULLIF(SUM(CASE WHEN visitor_type = 'New_Visitor' THEN 1 ELSE 0 END), 0), 2)               AS new_conv_pct,
    ROUND(SUM(CASE WHEN visitor_type = 'Returning_Visitor' AND revenue THEN 1 ELSE 0 END) * 100.0 /
          NULLIF(SUM(CASE WHEN visitor_type = 'Returning_Visitor' THEN 1 ELSE 0 END), 0), 2)         AS returning_conv_pct
FROM ecommerce_sessions
GROUP BY month_num, month
ORDER BY month_num;

-- -----------------------------------------------------------------------------
-- 5. Practical business segmentation (Visitor Type x Engagement Tier)
-- -----------------------------------------------------------------------------
-- Business question: Which combined visitor-and-engagement segments drive the
--                    largest share of completed purchases?
SELECT
    visitor_type,
    engagement_tier,
    COUNT(*)                                 AS sessions,
    SUM(CASE WHEN revenue THEN 1 ELSE 0 END) AS purchases,
    ROUND(SUM(CASE WHEN revenue THEN 1 ELSE 0 END) * 100.0 / NULLIF(COUNT(*), 0), 2) AS conversion_rate_pct,
    ROUND((AVG(bounce_rates) * 100)::NUMERIC, 2) AS avg_bounce_pct
FROM ecommerce_sessions
WHERE visitor_type IN ('New_Visitor', 'Returning_Visitor')
GROUP BY visitor_type, engagement_tier
HAVING COUNT(*) >= 50
ORDER BY conversion_rate_pct DESC;
