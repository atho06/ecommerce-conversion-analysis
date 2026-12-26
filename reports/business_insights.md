# E-commerce Conversion & Behaviour Analysis — Business Insights Report

![E-commerce Conversion Dashboard](dashboard.png)

---

## 1. Executive Summary

Across **12,330 online shopping sessions** from the UCI Online Shoppers Purchasing Intention Dataset, **1,908 sessions ended in a purchase**—an overall conversion rate of **15.47%** (**84.53%** did not purchase).

Four patterns stand out across visitor segments, traffic channels, browsing behaviour, and observed months:

1. **New visitors convert markedly higher than returning visitors** (**24.91%** vs **13.93%**, $\chi^2 = 135.25$, $p < 10^{-29}$). Returning visitors still supply **77.04%** of total purchases (`1,470` of `1,908`) due to volume (`10,551` sessions), and the New > Returning gap persists *within* every major traffic channel examined.
2. **Traffic source concentration creates clear optimization focus:** among sources with ≥ 100 sessions, **TrafficType 2** is the primary engine (`3,913` sessions, **31.74%** of traffic, **44.39%** of all purchases, **21.65%** conversion). Conversely, **TrafficTypes 1, 3, and 13** account for **42.51%** of all sessions (`5,241`) but convert at only **5.83%–10.69%**.
3. **Browsing depth and low bounce rates strongly track conversion:** purchasing sessions view a **median of 32 pages** (`52.39` mean) and spend a **median of 1,252 seconds** (`~20.9 min`), compared with **18 pages** (`31.28` mean) and **588 seconds** (`~9.8 min`) for non-purchasing sessions. Conversion collapses from **18.59%–18.77%** when session bounce rate is ≤ 2% to **6.52%** at 2%–5% and **0.43%** at the 20% dataset cap.
4. **Late-year surge—with missing-month caveats:** **November** generates **24.31%** of sessions (`2,998`) and **39.83%** of all purchases (`760`) at a **25.35%** conversion rate—the peak of the 10 observed months. Because **January and April are absent** from the source data, full-year seasonality cannot be claimed.

> **Important:** This is an observational dataset with anonymized IDs and no controlled experiments. All findings describe **associations**, not proven causation.

---

## 2. Dataset Overview

| Attribute | Value |
|---|---|
| **Source** | UCI Machine Learning Repository — Online Shoppers Purchasing Intention Dataset (ID: 468) |
| **Raw file** | `data/raw/online_shoppers_intention.csv` (1,072,063 bytes; preserved untouched) |
| **Cleaned file** | `data/processed/online_shoppers_cleaned.csv` (`12,330` rows × `28` columns) |
| **Row grain** | One online shopping session (each from a distinct user per UCI documentation) |
| **Target variable** | `Revenue` (`TRUE` = purchase completed, `FALSE` = no purchase) |
| **Time coverage** | 10 months (`Feb`, `Mar`, `May`, `Jun`, `Jul`, `Aug`, `Sep`, `Oct`, `Nov`, `Dec`); **`Jan` & `Apr` absent** |
| **Anonymized codes** | `TrafficType` (1–20), `Region` (1–9), `OperatingSystems` (1–8), `Browser` (1–13) |

---

## 3. Methodology

1. **Inspection & Cleaning (Python `pandas`):** Verified schema, dimensions, missing/placeholder tokens, duplicates, ranges, logical consistency, and outliers. Standardized `'June'` → `'Jun'` and added non-destructive helper/QA flag columns (`month_num`, `total_pages`, `total_duration_sec`, `engagement_tier`, `is_duplicate_extra`, `has_zero_total_pages`, `has_bounce_gt_exit`, `is_duration_outlier_99p`, `has_page_value`).
2. **SQL Analytical Layer (`sql/01–06*.sql`):** Authored six modular PostgreSQL 14+ scripts using `GROUP BY`, `HAVING`, `CASE WHEN`, `NULLIF`, CTEs, `INNER JOIN`, `CROSS JOIN`, window functions (`SUM() OVER`, `RANK()`, `NTILE(4)`), and `PERCENTILE_CONT`. Query logic was verified against an in-memory SQLite database (`35/35` runnable queries passed with `0` errors; PostgreSQL-only syntax noted transparently—see Section 8).
3. **Excel Reporting & Dashboard (`excel/conversion_analysis.xlsx`):** Built a 6-sheet workbook (`Raw_Data`, `Cleaned_Data`, `KPI_Summary`, `Visitor_Analysis`, `Traffic_Analysis`, `Dashboard`) powered by live Excel formulas (`COUNTA`, `COUNTIF`, `COUNTIFS`, `AVERAGEIF`, `AVERAGEIFS`, `MEDIAN`, `IF`, `IFERROR`, `INDEX/MATCH`), conditional formatting, and 5 native Excel charts. Recalculated and audited in Microsoft Excel (Office 16) with **0 formula errors**.
4. **Statistical Sanity Checks (`scipy.stats`):** Used chi-square tests of independence for categorical associations and Mann–Whitney U tests for skewed continuous metrics (pages, durations, bounce/exit rates, page values).
5. **Cross-Tool Validation:** Reconciled row counts, KPIs, sensitivity totals, and key breakdowns across raw CSV, Python (`pandas`), SQL (`sqlite3`), and Excel.

### Cross-Tool Validation Summary

| Metric | Raw CSV / Pandas | SQL Verification | Excel (`KPI_Summary`) | Match |
|---|---|---|---|---|
| Total Sessions | `12,330` | `12,330` | `12,330` | Exact |
| Purchasing Sessions | `1,908` | `1,908` | `1,908` | Exact |
| Non-Purchasing Sessions | `10,422` | `10,422` | `10,422` | Exact |
| Conversion Rate | `15.4745%` | `15.47%` | `15.4745%` | Exact |
| Avg Total Pages | `34.55` | `34.55` | `34.55` | Exact |
| Median Total Pages | `20.0` | — *(verified in pandas)* | `20.0` | Exact |
| Avg Session Duration (sec) | `1,310.04` | `1,310.04` | `1,310.04` | Exact |
| Avg Bounce Rate | `2.22%` | `2.22%` | `2.22%` | Exact |
| Avg Exit Rate | `4.31%` | `4.31%` | `4.31%` | Exact |
| Avg Page Values | `5.89` | `5.89` | `5.89` | Exact |
| Dedup Sensitivity (`N = 12,205`) | `15.63%` | `15.63%` | `15.63%` | Exact |

---

## 4. Data-Quality Observations

| Check | Result | Handling Decision & Rationale |
|---|---|---|
| **Missing / null / placeholder values** | `0` across all 18 raw columns | No imputation needed. |
| **Exact duplicate rows** | `125` extra rows (`76` repeating patterns, `201` total rows involved) | **Retained and flagged (`is_duplicate_extra`).** All 125 extra rows have `Revenue = FALSE`, `BounceRates = 0.20`, and only `1–2` pages viewed. Without a session timestamp or user ID, independent bounced visits naturally collapse into identical rows. Dropping them raises conversion by `+0.16 pp` (`15.47%` → `15.63%`), reported as a sensitivity check. |
| **Month spelling inconsistency** | `'June'` (4 chars) vs 3-char months (`'Feb'`, `'Mar'`, ...) | Standardized `'June'` → `'Jun'` in cleaned data & Excel; raw file untouched. |
| **Missing months** | `Jan` and `Apr` absent (10 months present) | Documented as a limitation; avoided full-year seasonality claims. |
| **Zero-page sessions** | `6` rows (`0` purchases, all `Returning_Visitor`) | Retained and flagged (`has_zero_total_pages`); likely tracking edge cases (`0.05%` of data). |
| **Positive page count, zero duration** | Admin: `135`; Info: `226`; Product: `717` (`683` of the `717` have `BounceRates = 0.20`) | Retained; consistent with single-page/instant-exit analytics tracking where time-on-last-page is recorded as `0`. |
| **`BounceRates > ExitRates`** | `175` rows (`19` purchases, max diff `0.0656`) | Retained and flagged (`has_bounce_gt_exit`); reflects page-level historical averages aggregated across a multi-page session in Google Analytics. |
| **Bounce / Exit rate cap** | Max value is exactly `0.20` (`700` bounce, `710` exit) | Preserved as provided and noted; do not compare raw scale blindly to uncapped 0–100% GA benchmarks. |
| **Extreme duration outliers** | `ProductRelated_Duration` p99 = `8,701 s` (`~2.4 h`); max = `63,974 s` (`~17.8 h`) | Retained and flagged (`is_duration_outlier_99p`); **medians** reported alongside means so long open tabs do not distort interpretation. |
| **Negative / out-of-range values** | `0` | Passed. |

---

## 5. Key Findings

### A. Overall Conversion Performance
- **Observed finding:** `1,908` purchasing sessions out of `12,330` (**15.47%**); `10,422` non-purchasing (**84.53%**). Excluding the `125` repeated bounce patterns gives **15.63%** (`1,908 / 12,205`).
- **Context:** `15.47%` is noticeably higher than typical open-web e-commerce benchmarks (often 1%–4%). Because UCI does not disclose the sampling procedure for this specific retailer dataset, the baseline should be interpreted within this dataset rather than assumed universal.

### B. Visitor Segments (`New_Visitor` vs `Returning_Visitor`)
| Visitor Type | Sessions | Session Share | Purchases | Purchase Share | Conv. Rate | Avg Pages | Avg Dur (s) | Avg Bounce |
|---|---:|---:|---:|---:|---:|---:|---:|---:|
| `Returning_Visitor` | 10,551 | 85.57% | 1,470 | 77.04% | **13.93%** | 36.90 | 1,405.71 | 2.48% |
| `New_Visitor` | 1,694 | 13.74% | 422 | 22.12% | **24.91%** | 20.94 | 747.54 | 0.53% |
| `Other` | 85 | 0.69% | 16 | 0.84% | 18.82% | 14.12 | 644.79 | 3.86% |

- **Observed finding:** New visitors convert **1.79×** as often as returning visitors (`24.91%` vs `13.93%`, $p < 10^{-29}$), despite viewing **43% fewer pages** on average (`20.94` vs `36.90`) and spending **47% less time** (`748 s` vs `1,406 s`).
- **Confounding check (channel mix):** **55.25%** of New Visitor sessions (`936 / 1,694`) arrive via high-converting **TrafficType 2**, vs **28.11%** (`2,966 / 10,551`) of Returning Visitors. However, **even within every top 6 traffic source**, New Visitors still convert higher than Returning Visitors (e.g., TrafficType 2: `25.43%` vs `20.50%`; TrafficType 3: `17.86%` vs `8.08%`; TrafficType 4: `33.33%` vs `13.61%`).
- **Weekend interaction:** Returning visitors convert **higher on weekends** (`16.50%` vs `13.18%` on weekdays), while New visitors convert **lower on weekends** (`21.92%` vs `26.09%` on weekdays).
- **Possible explanations:** Returning visitors may include repeat comparison-shoppers, wish-list browsers, or cookie-based non-converting visits (order tracking/support), whereas New visitors arriving via high-intent channels may enter closer to a purchase decision. Cookie clearing/device switching can also misclassify returning buyers as new.

### C. Traffic Source Performance (Filtered at ≥ 100 Sessions)
> Low-volume codes such as `TrafficType 16` (`33.33%`, `n = 3`) and `TrafficType 7` (`30.00%`, `n = 40`) are excluded from top rankings to avoid small-sample noise.

| TrafficType | Sessions | Session Share | Purchases | Purchase Share | Conv. Rate | vs Site Avg (pp) | Avg Bounce |
|---:|---:|---:|---:|---:|---:|---:|---:|
| **8** | 343 | 2.78% | 95 | 4.98% | **27.70%** | +12.23 | 1.15% |
| **20** | 198 | 1.61% | 50 | 2.62% | **25.25%** | +9.78 | 2.75% |
| **2** | **3,913** | **31.74%** | **847** | **44.39%** | **21.65%** | +6.17 | 0.85% |
| **5** | 260 | 2.11% | 56 | 2.94% | **21.54%** | +6.06 | 0.95% |
| **10** | 450 | 3.65% | 90 | 4.72% | **20.00%** | +4.53 | 1.66% |
| **11** | 247 | 2.00% | 47 | 2.46% | **19.03%** | +3.55 | 2.22% |
| **4** | 1,069 | 8.67% | 165 | 8.65% | 15.43% | −0.04 | 1.63% |
| **6** | 444 | 3.60% | 53 | 2.78% | 11.94% | −3.54 | 2.21% |
| **1** | 2,451 | 19.88% | 262 | 13.73% | **10.69%** | −4.79 | 3.23% |
| **3** | 2,052 | 16.64% | 180 | 9.43% | **8.77%** | −6.70 | 3.33% |
| **13** | 738 | 5.99% | 43 | 2.25% | **5.83%** | −9.65 | **4.87%** |

- **Observed finding:** Conversion varies significantly across sources ($\chi^2 = 353.61$, $p < 10^{-69}$). **TrafficType 2** combines high volume with high conversion, producing **44.39%** of all purchases. **Types 8, 20, 5, and 10** show strong conversion rates (20.0%–27.7%) on moderate volume. Meanwhile, **Types 1, 3, and 13** represent **42.51%** of all traffic (`5,241` sessions) at markedly elevated bounce rates (`3.23%–4.87%`) and below-average conversion.
- **Technical & regional context:** Across larger OS segments, `OS 2` (`6,601` sessions, `17.50%`) and `OS 4` (`478`, `17.78%`) convert higher than `OS 3` (`2,555`, `10.49%`, bounce `3.31%`). Major browsers (`Browser 2`: `15.36%`, `Browser 1`: `14.83%`) are near average, while `Browser 3` (`105` sessions) converts at only `4.76%` with a `3.76%` bounce rate. Regional conversion spans a relatively narrow band from `12.90%` (`Region 8`) to `16.83%` (`Region 9`).

### D. Browsing Behaviour & Engagement Tiers
| Metric | Non-Purchasing (`n = 10,422`) | Purchasing (`n = 1,908`) |
|---|---:|---:|
| Avg Administrative pages / duration | `2.12` / `73.7 s` | `3.39` / `119.5 s` |
| Avg Informational pages / duration | `0.45` / `30.2 s` | `0.79` / `57.6 s` |
| Avg Product-Related pages / duration | `28.71` / `1,070.0 s` | `48.21` / `1,876.2 s` |
| Avg Total pages / **Median Total pages** | `31.28` / **`18.0`** | `52.39` / **`32.0`** |
| Avg Total duration / **Median Total duration** | `1,174 s` / **`588 s`** | `2,053 s` / **`1,252 s`** |
| Avg Bounce Rate / Avg Exit Rate | `2.53%` / `4.74%` | `0.51%` / `1.96%` |
| Avg `PageValues` / `% with PageValues > 0` | `1.98` / `11.44%` | `27.26` / `80.61%` |

*(All continuous differences are highly significant via Mann–Whitney U, $p < 10^{-60}$.)*

- **Engagement tier progression:** `Low (0–5 pages)` converts at **3.25%** (`67 / 2,059`), `Medium (6–20)` at **12.36%** (`518 / 4,192`), `High (21–50)` at **19.41%** (`713 / 3,674`), and `Very High (51+)` at **25.36%** (`610 / 2,405`).
- **Duration quartiles (`NTILE(4)`):** Conversion climbs monotonically from **4.64%** (Q1: `0–184 s`) to **12.68%** (Q2: `184–599 s`), **20.90%** (Q3: `599–1,464 s`), and **23.69%** (Q4: `1,464–63,974 s`).
- **Bounce-rate cliff:** `0%` bounce (`18.77%`, `n = 5,518`) and `0.01%–2%` (`18.59%`, `n = 4,115`) perform nearly identically; conversion drops nearly **3×** at `2.01%–5%` (**6.52%**, `n = 1,381`), `2.27%` at `5.01%–19.99%`, and **0.43%** at the `20%` cap (`3 / 700`).
- **Why `PageValues` must NOT be treated as a cause:** `PageValues > 0` sessions convert at **56.34%** (`1,538 / 2,730`) vs **3.85%** for `PageValues = 0` (`370 / 9,600`). However, Google Analytics computes `PageValues` *from completed transactions*—so high `PageValues` reflects proximity to checkout/purchase rather than an independent lever the business can directly "turn up."

### E. Time-Based Patterns (10 Observed Months)
- **Peak volume vs peak conversion:** `May` leads in traffic (`3,364` sessions, **27.28%**) but converts at only **10.85%** (`365` purchases). `Nov` is #2 in traffic (`2,998` sessions, **24.31%**) and #1 in conversion (**25.35%**, **760 purchases — 39.83% of total**). `Oct` (`20.95%`), `Sep` (`19.20%`), and `Aug` (`17.55%`) form a strong late-summer/autumn ramp. `Feb` is lowest (`1.63%`, `3 / 184`).
- **Weekend lift:** Weekend sessions convert at **17.40%** (`499 / 2,868`) vs **14.89%** on weekdays (`1,409 / 9,462`, $\chi^2 = 10.39$, $p = 0.0013$).
- **`SpecialDay` confounding check:** Sessions near special days (`SpecialDay > 0`) convert lower (**3.38%–8.26%**) than normal days (**16.53%**). Critically, **100% of `SpecialDay > 0` rows occur in `Feb` (`79` rows, `2.53%`) and `May` (`1,172` rows, `6.40%`)**—consistent with Valentine's Day / Mother's Day gift-browsing spikes during lower-converting months, not evidence that holidays inherently hurt conversion.

---

## 6. Business Recommendations (For Further Investigation)

Each recommendation is tied directly to an observed finding and framed as a **testable hypothesis**, since this dataset is anonymized and observational.

| Priority | Observed Finding | Recommended Investigation / Experiment |
|---|---|---|
| **1. High** | `TrafficType 1` (`10.69%`), `3` (`8.77%`), and `13` (`5.83%`) bring **42.5% of traffic** (`5,241` sessions) with high bounce rates (`3.2%–4.9%`). | **First, de-anonymize channel labels internally.** Audit landing-page relevance, page load speed, and audience targeting on Types 1, 3, and 13 before changing ad spend. Even lifting those 3 sources from `9.25%` combined toward the `15.47%` site average represents a major upside opportunity worth A/B testing. |
| **2. High** | `TrafficType 2` drives **44.4% of purchases** at **21.65%**, and `Types 8, 20, 5, 10` convert at **20.0%–27.7%** on moderate volume (`198–450` sessions each). | Check **marginal acquisition cost (CAC) and scalability** for Types 2, 8, 20, 5, and 10. Do *not* blindly shift budget solely on conversion rate—validate return on ad spend (ROAS) and available audience headroom first. |
| **3. Medium** | `Returning_Visitor` accounts for **85.6% of sessions** but converts at **13.93%** vs **24.91%** for `New_Visitor` (gap holds inside top 6 channels and widens on weekdays: `13.18%` vs `16.50%` weekends). | Segment internal returning users by purpose (support/order lookup vs product browsing) using authenticated user IDs. Test targeted weekday cart-recovery or saved-item reminders for high-intent returning browsers (21+ pages, `0%–2%` bounce). |
| **4. Medium** | Conversion collapses once session bounce rate crosses **~2%** (`18.6%` → `6.5%`), and `OS 3` (`2,555` sessions) lags at `10.49%` vs `OS 2` (`17.50%`). | Run **UX/performance QA on `OS 3` and `Browser 3`** (once de-anonymized—e.g., checking mobile layout, checkout flow, or script errors) and test landing-page entry improvements targeting first-screen engagement. |
| **5. Low–Med** | `Nov` captures **39.8% of purchases** (`25.35%` conv.), while `May` has the highest traffic (`3,364`) but only `10.85%` conversion (`SpecialDay` gift browsing concentrated in `Feb` and `May`). | Pair internal marketing-calendar & order-value data across a **full 12 months (including Jan & Apr)** to distinguish genuine seasonal intent from promotional timing or stock availability, and test gift-guide / urgency UX in May. |

---

## 7. Limitations

1. **No causality:** Observational session summaries cannot prove that increasing pages viewed, time on site, or shifting channels *causes* more purchases.
2. **Anonymized identifiers:** `TrafficType`, `Region`, `OperatingSystems`, and `Browser` lack real-world labels, preventing direct operational mapping until joined with internal analytics metadata.
3. **No order value / revenue amount / margin:** `Revenue` is binary (`TRUE`/`FALSE`), so we measure **conversion rate**, not Average Order Value (AOV), gross margin, or ROAS.
4. **Incomplete calendar year:** `January` and `April` are absent from the source dataset.
5. **No `user_id` or timestamp:** Prevents cohort retention analysis, multi-session attribution, and definitive deduplication of the `125` repeated bounce patterns.
6. **Dataset-specific scaling & baseline:** `BounceRates` and `ExitRates` are capped at `0.20`, and `15.47%` conversion is higher than typical retail web averages.
7. **Tooling environment disclosure:** PostgreSQL server was not installed in the local build environment. All 6 SQL scripts are written in standard PostgreSQL 14+ syntax, and their analytical logic (`35/35` runnable queries, excluding DDL and PostgreSQL-only `PERCENTILE_CONT`) was executed and reconciled against SQLite (`sqlite3`) and `pandas`.

---

## 8. Conclusion

Conversion in this dataset is strongly concentrated in **engaged, low-bounce visits** (especially > 5 product pages and ≤ 2% bounce rate), **high-converting traffic channels** (led by `TrafficType 2` by scale and `Type 8` by rate), **New Visitors**, and **late-year peak traffic (`Nov`)**. Equally important, disciplined data-quality checks—retaining repeated bounce rows, flagging missing months, checking channel-mix confounding, and separating post-hoc `PageValues` from causal levers—keep the conclusions honest and decision-ready.
