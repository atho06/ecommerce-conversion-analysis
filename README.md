# E-commerce Conversion & Behaviour Analysis

A portfolio-ready data analytics project investigating what visitor segments, traffic sources, browsing behaviours, and time periods are associated with online purchase conversion across **12,330 e-commerce sessions**.

![E-commerce Conversion Dashboard](reports/dashboard.png)

---

## Project Snapshot

| KPI / Attribute | Result |
|---|---|
| **Dataset** | [UCI Online Shoppers Purchasing Intention Dataset (ID: 468)](https://archive.ics.uci.edu/dataset/468/online+shoppers+purchasing+intention+dataset) |
| **Total Sessions** | **12,330** (`12,205` excluding `125` repeated bounce patterns — sensitivity checked) |
| **Purchasing Sessions** | **1,908** (**15.47%** conversion rate) |
| **Non-Purchasing Sessions** | **10,422** (**84.53%**) |
| **Avg / Median Total Pages** | **34.55 / 20.0** pages per session |
| **Avg / Median Duration** | **1,310 s / 680 s** |
| **Observed Calendar** | **10 months** (`Feb`, `Mar`, `May`–`Dec`; `Jan` & `Apr` absent in source) |
| **Tools Used** | PostgreSQL SQL scripts (verified via SQLite & pandas), Microsoft Excel (Office 16), Python (`pandas`, `scipy`, `openpyxl`), Git/GitHub |

---

## Business Questions Answered

1. How many visitors actually make a purchase?
2. Which visitor segments convert better—and does that hold across channels?
3. Which traffic sources drive both volume and strong conversion rates?
4. How do browsing depth, duration, bounce rate, exit rate, and `PageValues` differ between purchasing and non-purchasing sessions?
5. How does purchasing activity vary across observed months, weekends vs weekdays, and `SpecialDay` proximity?
6. What testable actions should the business investigate next?

---

## Key Findings at a Glance

- **Visitor Gap:** `New_Visitor` converts at **24.91%** (`422 / 1,694`) vs **13.93%** for `Returning_Visitor` (`1,470 / 10,551`), even though returning visitors still drive **77.04%** of total purchases (`1,470 / 1,908`). The New > Returning gap persists inside every top-6 traffic channel.
- **Traffic Concentration:** `TrafficType 2` drives **31.74%** of sessions (`3,913`) and **44.39%** of all purchases (`847`) at **21.65%** conversion. Among mid-volume sources (≥ 100 sessions), `Type 8` (`27.70%`) and `Type 20` (`25.25%`) stand out. By contrast, `Types 1, 3, and 13` account for **42.51%** of sessions at only **5.83%–10.69%** conversion.
- **Bounce-Rate Cliff:** Sessions with `0%–2%` bounce rate convert at **18.59%–18.77%**, dropping nearly **3×** to **6.52%** at `2.01%–5%` and **0.43%** at the `20%` dataset cap.
- **Engagement Depth:** Purchasing sessions browse a **median of 32 pages** (`52.39` avg) vs **18 pages** (`31.28` avg) for non-purchasing sessions.
- **Peak Month:** **November** generates **24.31%** of sessions and **39.83%** of all purchases (`25.35%` conversion rate). Full-year seasonality cannot be claimed because `Jan` and `Apr` are absent.
- **Data-Quality Integrity:** `0` missing values; `125` exact duplicate extra rows were **retained and flagged** (all `Revenue = FALSE`, `BounceRates = 0.20`, `1–2` pages—likely distinct bounced visits with no session ID/timestamp).

Full analysis, statistical tests, recommendations, and limitations are documented in [reports/business_insights.md](reports/business_insights.md).

---

## Repository Structure

```text
ecommerce-conversion-analysis/
│
├── data/
│   ├── raw/
│   │   └── online_shoppers_intention.csv      # Untouched original UCI CSV (12,330 x 18)
│   └── processed/
│       └── online_shoppers_cleaned.csv        # Standardized + QA flags (12,330 x 28)
│
├── sql/
│   ├── 01_data_exploration.sql                # Schema, \copy load, row checks, profiling
│   ├── 02_data_quality_checks.sql             # NULLs, duplicates, sensitivity, outliers
│   ├── 03_conversion_analysis.sql             # Overall KPIs, monthly, weekend, SpecialDay
│   ├── 04_visitor_analysis.sql                # Visitor segments & confounding cross-tabs
│   ├── 05_traffic_analysis.sql                # Traffic sources (HAVING >= 100), region/OS/browser
│   └── 06_behaviour_analysis.sql              # Purchasing vs non-purchasing, NTILE, bounce buckets
│
├── excel/
│   └── conversion_analysis.xlsx               # 6-sheet formula workbook + live dashboard
│
├── reports/
│   ├── dashboard.png                          # Exported executive Excel dashboard
│   └── business_insights.md                   # Complete analytical report & recommendations
│
├── README.md
└── .gitignore
```

---

## Data Dictionary (Original 18 UCI Columns)

| Column | Analytical Type | Description |
|---|---|---|
| `Administrative` | Numerical (discrete) | Number of administrative pages visited (account/checkout-admin). |
| `Administrative_Duration` | Numerical (continuous) | Total seconds spent on administrative pages. |
| `Informational` | Numerical (discrete) | Number of informational pages visited (shipping, policy, contact). |
| `Informational_Duration` | Numerical (continuous) | Total seconds spent on informational pages. |
| `ProductRelated` | Numerical (discrete) | Number of product-related pages visited. |
| `ProductRelated_Duration` | Numerical (continuous) | Total seconds spent on product-related pages (`max = 63,973.5 s` / `~17.8 h`). |
| `BounceRates` | Numerical (rate) | Avg Google Analytics bounce rate of pages visited (capped at `0.20` in source). |
| `ExitRates` | Numerical (rate) | Avg Google Analytics exit rate of pages visited (capped at `0.20` in source). |
| `PageValues` | Numerical (metric) | Avg GA page value prior to a transaction (**post-hoc metric — not causal**). |
| `SpecialDay` | Numerical (0–1) | Closeness to a special shopping day (`0` = none; `1` = closest). Appears only in `Feb` & `May`. |
| `Month` | Categorical | Month of session (`June` standardized to `Jun` in cleaned data; `Jan` & `Apr` absent). |
| `OperatingSystems` | Categorical (code) | Anonymized OS ID (`1`–`8`). Labels not provided. |
| `Browser` | Categorical (code) | Anonymized browser ID (`1`–`13`). Labels not provided. |
| `Region` | Categorical (code) | Anonymized region ID (`1`–`9`). Labels not provided. |
| `TrafficType` | Categorical (code) | Anonymized traffic source ID (`1`–`20`). Labels not provided. |
| `VisitorType` | Categorical | `Returning_Visitor`, `New_Visitor`, or `Other`. |
| `Weekend` | Boolean | `TRUE` if session occurred on a weekend, else `FALSE`. |
| `Revenue` | Boolean (Target) | `TRUE` if session ended in a purchase, else `FALSE`. |

*Derived columns added in `data/processed/online_shoppers_cleaned.csv`:* `session_id`, `month_num`, `total_pages`, `total_duration_sec`, `engagement_tier`, `is_duplicate_extra`, `has_zero_total_pages`, `has_bounce_gt_exit`, `is_duration_outlier_99p`, `has_page_value`.

---

## Excel Workbook Overview (`excel/conversion_analysis.xlsx`)

1. **`Raw_Data`** — Untouched `12,330 × 18` UCI dataset with AutoFilter and frozen headers.
2. **`Cleaned_Data`** — Excel Table (`CleanedSessions`) with standardized month codes and live Excel formulas for derived fields (`total_pages`, `total_duration_sec`, `engagement_tier`, `day_type`, `revenue_label`, `has_page_value`).
3. **`KPI_Summary`** — Dynamic KPIs (`COUNTA`, `COUNTIF`, `COUNTIFS`, `AVERAGE`, `MEDIAN`, `AVERAGEIF`, `IFERROR`), deduplication sensitivity check, interactive `INDEX/MATCH` month lookup, monthly trend, weekend split, purchasing vs non-purchasing comparison, and engagement tiers.
4. **`Visitor_Analysis`** — Visitor-type summary plus cross-tabs (`VisitorType × Day Type`, `VisitorType × Top 6 Traffic Sources`, `VisitorType × Engagement Tier`).
5. **`Traffic_Analysis`** — All 20 anonymized traffic sources with volume-tier flags, site-average comparisons, sorted `>= 100` sessions chart table, and Region / OS / Browser breakdowns.
6. **`Dashboard`** — Executive one-page dashboard featuring 5 KPI cards, 5 native Excel charts, and key takeaways/caveats (active tab on open; **0 formula errors** verified in Microsoft Excel).

---

## How to Reproduce (PostgreSQL)

```bash
# 1. Create the database in psql
createdb ecommerce_conversion

# 2. Run the setup & exploration script (includes CREATE TABLE + instructions for \copy)
psql -d ecommerce_conversion -f sql/01_data_exploration.sql
```

Load `data/processed/online_shoppers_cleaned.csv` via `psql`:

```sql
\copy ecommerce_sessions FROM 'data/processed/online_shoppers_cleaned.csv' WITH (FORMAT csv, HEADER true);
```

Then run scripts `02` through `06`:

```bash
psql -d ecommerce_conversion -f sql/02_data_quality_checks.sql
psql -d ecommerce_conversion -f sql/03_conversion_analysis.sql
psql -d ecommerce_conversion -f sql/04_visitor_analysis.sql
psql -d ecommerce_conversion -f sql/05_traffic_analysis.sql
psql -d ecommerce_conversion -f sql/06_behaviour_analysis.sql
```

> **Environment disclosure:** PostgreSQL server was not installed in the machine where this repository was assembled. All 6 SQL scripts follow standard PostgreSQL 14+ syntax, and their analytical logic (`35/35` runnable queries, excluding DDL and PostgreSQL-only `PERCENTILE_CONT`) was executed and cross-validated via SQLite (`sqlite3`) and `pandas`, matching Microsoft Excel (`conversion_analysis.xlsx`) exactly.

---

## Limitations

- Associations observed in this dataset do **not** imply causation (notably `PageValues`, which is derived from completed transactions).
- Anonymized codes (`TrafficType`, `Region`, `OperatingSystems`, `Browser`) have no label lookup tables.
- Binary `Revenue` target contains no order value, margin, or ad-spend data (so AOV and ROAS cannot be computed).
- `January` and `April` are missing from the source data.
- No `user_id` or timestamp is provided, preventing cohort tracking and definitive duplicate resolution.

---

## 60-Second Interview Summary

> *"I analysed 12,330 e-commerce sessions from the UCI Online Shoppers dataset using SQL, Microsoft Excel, and Python to identify behavioural, visitor, traffic, and monthly patterns associated with purchase conversion (15.47% overall). Before analysing, I ran systematic data-quality checks—flagging 125 exact duplicate bounce rows rather than silently deleting them, noting a 0.16 pp sensitivity delta, standardizing month labels, and calling out missing months (Jan & Apr) and post-hoc metric leakage in `PageValues`. Key findings: New Visitors converted nearly 1.8× higher than Returning Visitors (24.91% vs 13.93%) even within the same major traffic channels; TrafficType 2 drove 44.4% of purchases while Types 1, 3, and 13 brought 42.5% of traffic at below-average conversion; and conversion dropped sharply once session bounce rate exceeded 2%. I cross-validated every KPI across raw data, pandas, SQL, and a 6-sheet Excel workbook with a formula-driven dashboard (0 formula errors) and turned the findings into testable recommendations instead of causal claims."*
