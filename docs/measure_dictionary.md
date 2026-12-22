# Measure dictionary: Dubai Real Estate Analysis

Power BI model (Import mode) over the `analytics` schema of a PostgreSQL database built from Dubai Land Department open data. Every measure lives in the `_Measures` table unless stated otherwise. Decision numbers (D..) refer to `cleaning_decisions.md`.

## How to read this document

- **Population:** residential unit sales, bulk and fixed-rate registrations excluded (D52, D58). `fact_sales[analysis_ok]` marks the rows used.
- **Segments:** "Ready resale" and "Off-plan sale" are never pooled.
- **Prices:** medians of price per sqm (`meter_sale_price`), because prices are skewed.
- **Blanks:** ratio measures return blank unless every input exists (a blank minus 1 would show -100%). Area medians return a value only when exactly one pre-aggregated area-year row is in scope and it has 30+ qualifying sales (D51, D64).
- **Shares:** recomputed from summed counts, never from averaging a stored percentage (D65). `percent_completed` and `pct_bulk` are on a 0-100 scale.
- **Verified against:** "SQL" means a PostgreSQL query on the analytics schema (appendix); "Log" means a figure recorded in `cleaning_decisions.md` or `analysis_findings.md`.
- **Pages:** P1 Market Overview, P2 Where to Buy, P3 Off-plan vs Ready, P4 Delivery Risk and Supply.

## 1. Citywide price measures (`fact_sales`)

| Measure | Answers | Used on | Verified against |
|---|---|---|---|
| `Transactions` | How many rows are in the sales fact table | Validation only | SQL row count: 1,386,564 |
| `Median ppsqm Ready` | Median price per sqm, ready resale units | P1 | SQL script 18 (citywide medians by year): 2015 11,413; 2020 8,009; 2025 14,591 |
| `Median ppsqm Off-plan` | Median price per sqm, off-plan units | P1 | SQL script 18: 2025 19,908 |
| `Price Gap %` | How far the off-plan median sits above the ready median | P1, P3 | SQL script 18: 2015 9.8%, 2020 81.8%, 2025 36.4%, 2026 27.1% |

```dax
Transactions = COUNTROWS(fact_sales)

Median ppsqm Ready =
CALCULATE(MEDIAN(fact_sales[meter_sale_price]),
    fact_sales[analysis_ok] = TRUE(), fact_sales[property_type] = "Unit",
    fact_sales[sales_segment] = "Ready resale")

Median ppsqm Off-plan =
CALCULATE(MEDIAN(fact_sales[meter_sale_price]),
    fact_sales[analysis_ok] = TRUE(), fact_sales[property_type] = "Unit",
    fact_sales[sales_segment] = "Off-plan sale")

Price Gap % =
VAR v_off = [Median ppsqm Off-plan]
VAR v_rdy = [Median ppsqm Ready]
RETURN IF(NOT ISBLANK(v_off) && NOT ISBLANK(v_rdy), DIVIDE(v_off, v_rdy) - 1)
```

Called a price gap, not a premium: new off-plan stock and resale stock are different products (D57).

## 2. Area price level and area gap (`area_year_price`)

`area_year_price` has no relationship to `dim_date`, so these measures read the selected years with `TREATAS` (D64).

| Measure | Answers | Used on | Verified against |
|---|---|---|---|
| `Area Median ppsqm Ready` | Ready median for one area in the selected year | P2, P3 | SQL reference query, 2025: Jumeirah First 31,561.25 ... Al Warsan First 6,772.31; 49 areas |
| `Area Median ppsqm Off-plan` | Off-plan median for one area | P3 | Log (findings Q3): 2025 gap by area |
| `Area Price Gap %` | Off-plan vs ready gap for one area (both segments 30+ sales) | P3 | Log: range -7% to +232% (D57, D67) |
| `Areas Compared` | Number of areas with a gap | P3 | Log: 43 areas (2025) |
| `Median Area Price Gap %` | Median of the area gaps | P3 | Log: about 45% (2025); dashboard 44.9% |
| `Areas Shown Ready` | Helper: areas with a ready median | Check only | 49 areas (2025) |

```dax
Area Median ppsqm Ready =
VAR sel_years = VALUES(dim_date[year])
VAR ay_rows =
    CALCULATETABLE(area_year_price,
        area_year_price[sales_segment] = "Ready resale",
        area_year_price[meets_min_sales] = TRUE(),
        TREATAS(sel_years, area_year_price[sale_year]))
RETURN IF(COUNTROWS(ay_rows) = 1, MAXX(ay_rows, area_year_price[median_ppsqm]))

Area Median ppsqm Off-plan =
VAR sel_years = VALUES(dim_date[year])
VAR ay_rows =
    CALCULATETABLE(area_year_price,
        area_year_price[sales_segment] = "Off-plan sale",
        area_year_price[meets_min_sales] = TRUE(),
        TREATAS(sel_years, area_year_price[sale_year]))
RETURN IF(COUNTROWS(ay_rows) = 1, MAXX(ay_rows, area_year_price[median_ppsqm]))

Area Price Gap % =
VAR v_off = [Area Median ppsqm Off-plan]
VAR v_rdy = [Area Median ppsqm Ready]
RETURN IF(NOT ISBLANK(v_off) && NOT ISBLANK(v_rdy), DIVIDE(v_off, v_rdy) - 1)

Areas Compared = COUNTX(VALUES(dim_area[area_id]), [Area Price Gap %])

Median Area Price Gap % =
VAR t = FILTER(
            ADDCOLUMNS(VALUES(dim_area[area_id]), "@gap", [Area Price Gap %]),
            NOT ISBLANK([@gap]))
RETURN IF(COUNTROWS(t) > 0, MEDIANX(t, [@gap]))

Areas Shown Ready =
COUNTROWS(FILTER(VALUES(dim_area[area_id]), NOT ISBLANK([Area Median ppsqm Ready])))
```

Why a one-row guard: medians cannot be averaged or summed, so a total row stays blank instead of showing a wrong "median of medians".

## 3. Sample size and bulk share (`area_year_price`)

| Measure | Answers | Used on | Verified against |
|---|---|---|---|
| `Ready Sales (qualifying)` | Ready sales after bulk exclusion | P1 card, P2, P4 | SQL: equals `fact_sales` analysis rows in every year 2015-2026 (2025: 36,657) |
| `Ready Bulk Excluded` | Ready sales removed as bulk | P2 (via share) | SQL: equals `fact_sales` bulk-flagged rows in every year 2015-2026 |
| `Ready Bulk Share %` | Share of ready sales removed as bulk | P2 table, tooltip | Al Hebiah First 2019: 53 / 105 / 66.5% |

```dax
Ready Sales (qualifying) =
CALCULATE(SUM(area_year_price[sales]),
    area_year_price[sales_segment] = "Ready resale",
    TREATAS(VALUES(dim_date[year]), area_year_price[sale_year]))

Ready Bulk Excluded =
CALCULATE(SUM(area_year_price[bulk_excluded]),
    area_year_price[sales_segment] = "Ready resale",
    TREATAS(VALUES(dim_date[year]), area_year_price[sale_year]))

Ready Bulk Share % =
DIVIDE([Ready Bulk Excluded], [Ready Sales (qualifying)] + [Ready Bulk Excluded])
```

These do not apply the 30-sale threshold, so an area hidden by the threshold still shows its sample size (D65).

## 4. Growth (CAGR) with a selectable window

Two disconnected tables drive the window. They have no relationships.

```dax
Start Year = SELECTCOLUMNS(GENERATESERIES(2015, 2024, 1), "Start Year", [Value])
End Year   = SELECTCOLUMNS(GENERATESERIES(2016, 2025, 1), "End Year", [Value])
```

| Measure | Answers | Used on | Verified against |
|---|---|---|---|
| `Selected Start Year` / `Selected End Year` | The chosen window (defaults 2015 and 2025 if nothing is selected) | P2 | Dashboard opens on 2020-2025 |
| `Area CAGR %` | Steady yearly growth of an area's ready median between two years | P2 | SQL growth query (appendix) |
| `Median Area CAGR %` | Median of the area growth rates | P2 card | SQL: 2020-2025 median 12.8% (D56: about 13%) |
| `Min Area CAGR %` / `Max Area CAGR %` | Lowest and highest area growth | P2 cards | SQL: 8.1% and 20.0% (2020-2025) |
| `Areas With Growth` | Areas with 30+ sales in both years | P2 card | SQL: 26 areas (2020-2025) |
| `Scatter Title` | Dynamic title of the scatter chart | P2 | Visual check |

```dax
Selected Start Year = SELECTEDVALUE('Start Year'[Start Year], 2015)
Selected End Year   = SELECTEDVALUE('End Year'[End Year], 2025)

Area CAGR % =
VAR y0 = [Selected Start Year]
VAR y1 = [Selected End Year]
VAR rows0 = CALCULATETABLE(area_year_price,
    area_year_price[sales_segment] = "Ready resale",
    area_year_price[meets_min_sales] = TRUE(), area_year_price[sale_year] = y0)
VAR rows1 = CALCULATETABLE(area_year_price,
    area_year_price[sales_segment] = "Ready resale",
    area_year_price[meets_min_sales] = TRUE(), area_year_price[sale_year] = y1)
VAR p0 = IF(COUNTROWS(rows0) = 1, MAXX(rows0, area_year_price[median_ppsqm]))
VAR p1 = IF(COUNTROWS(rows1) = 1, MAXX(rows1, area_year_price[median_ppsqm]))
VAR n = y1 - y0
RETURN IF(n > 0 && NOT ISBLANK(p0) && NOT ISBLANK(p1) && p0 > 0,
          DIVIDE(p1, p0) ^ (1 / n) - 1)

Median Area CAGR % =
VAR t = FILTER(
            ADDCOLUMNS(VALUES(dim_area[area_id]), "@cagr", [Area CAGR %]),
            NOT ISBLANK([@cagr]))
RETURN IF(COUNTROWS(t) > 0, MEDIANX(t, [@cagr]))

Min Area CAGR %   = MINX(VALUES(dim_area[area_id]), [Area CAGR %])
Max Area CAGR %   = MAXX(VALUES(dim_area[area_id]), [Area CAGR %])
Areas With Growth = COUNTX(VALUES(dim_area[area_id]), [Area CAGR %])

Scatter Title =
"Price per sqm in " & SELECTEDVALUE(dim_date[year], "selected years")
    & " vs annual growth " & [Selected Start Year] & "-" & [Selected End Year]
```

The window matters: median area growth is about 1.1% a year for 2015-2025 (20 areas) but 12.8% for 2020-2025 (26 areas), because 2020 was the low (D56, D66). 2026 is excluded because it is a partial year.

## 5. Price gap by unit size (`fact_sales`)

| Measure | Answers | Used on | Verified against |
|---|---|---|---|
| `Ready Units Sold` | Ready resale units sold (analysis rows) | P3 table and tooltips | SQL bedrooms query: 4 bedrooms 290; 5 bedrooms 66 |
| `Off-plan Units Sold` | Off-plan units sold (analysis rows) | P3 table and tooltips | SQL bedrooms query: 4 bedrooms 713; 5 bedrooms 80 |
| `Price Gap % (min 30 sales)` | Price gap, only where both segments have 30+ sales | P3 bedrooms chart | Dashboard: 42%, 36%, 41%, 38%, 69%, 180% (0-5 bedrooms), 6+ not shown (D69) |

```dax
Ready Units Sold =
CALCULATE(COUNTROWS(fact_sales), fact_sales[analysis_ok] = TRUE(),
    fact_sales[property_type] = "Unit", fact_sales[sales_segment] = "Ready resale")

Off-plan Units Sold =
CALCULATE(COUNTROWS(fact_sales), fact_sales[analysis_ok] = TRUE(),
    fact_sales[property_type] = "Unit", fact_sales[sales_segment] = "Off-plan sale")

Price Gap % (min 30 sales) =
IF([Ready Units Sold] >= 30 && [Off-plan Units Sold] >= 30, [Price Gap %])
```

## 6. Delivery risk and supply (`project_delivery`)

`dim_area` filters `dim_project`, which is one-to-one with `project_delivery`. Calculated column in `project_delivery`:

```dax
End Year = YEAR(project_delivery[end_date])
```

| Measure | Answers | Used on | Verified against |
|---|---|---|---|
| `Overdue Projects` | Unfinished projects past their planned end date | P4 | Log (D62): 276 |
| `Overdue Units` | Units in those projects | P4 | Log (D62): 65,346 |
| `Active Projects With End Date` | Denominator for the overdue share | P4 | Log (D62): 1,073 |
| `Active Overdue Share %` | Share of active projects past their planned end | P4 | Log (D62): 23.2% (249 of 1,073) |
| `Median % Complete of Overdue Active` | How far along overdue active projects are | P4 | Log (D62): 68.3 |
| `Planned Units Due` | Planned units of unfinished projects not yet overdue | P4 chart | Log (D60): 2026 19,493; 2027 106,668; 2028 98,865; 2029 62,142 |
| `Units Due By 2028` | Planned units due by the end of 2028 | P4 table | Log (D63) |
| `Supply Pressure` | Units due by 2028 per ready resale sale (areas with 30+ sales) | P4 table | Log (D63): Nad Al Shiba First 35.2, Wadi Al Safa 5 19.4; Wadi Al Safa 3 and Madinat Al Mataar about 1 higher after bulk rule v2 |

```dax
Overdue Projects = CALCULATE(COUNTROWS(project_delivery), project_delivery[is_overdue] = TRUE())

Overdue Units = CALCULATE(SUM(project_delivery[no_of_units]), project_delivery[is_overdue] = TRUE())

Active Projects With End Date =
CALCULATE(COUNTROWS(project_delivery), project_delivery[project_status] = "ACTIVE",
    NOT ISBLANK(project_delivery[end_date]))

Active Overdue Share % =
DIVIDE(CALCULATE([Overdue Projects], project_delivery[project_status] = "ACTIVE"),
       [Active Projects With End Date])

Median % Complete of Overdue Active =
CALCULATE(MEDIAN(project_delivery[percent_completed]),
    project_delivery[is_overdue] = TRUE(), project_delivery[project_status] = "ACTIVE")

Planned Units Due =
CALCULATE(SUM(project_delivery[no_of_units]),
    project_delivery[project_status] IN {"ACTIVE", "NOT_STARTED", "PENDING", "CONDITIONAL_ACTIVATING"},
    project_delivery[is_overdue] = FALSE())

Units Due By 2028 =
CALCULATE([Planned Units Due],
    project_delivery[end_date] > DATE(2000, 1, 1),
    project_delivery[end_date] <= DATE(2028, 12, 31))

Supply Pressure =
VAR sales = [Ready Sales (qualifying)]
VAR due = [Units Due By 2028]
RETURN IF(sales >= 30 && NOT ISBLANK(due), DIVIDE(due, sales))
```

Overdue projects are reported separately from the not-yet-due pipeline (D68). Unit counts are missing for 17% of active, 17% of not-started and 59% of pending projects, so planned units are understated (D60).

## 7. Validation measures

One row-count measure per loaded table (`Row_count_<table>`), used to reconcile Power BI with the database: `fact_sales` 1,386,564; `dim_area` 258; `dim_project` 3,474; `project_delivery` 3,189; `dim_date` 25,203; `area_year_price` 1,546.

## Appendix: verification queries

**A. Sales and bulk-excluded rows, `area_year_price` vs `fact_sales`, by year** (all years match):

```sql
WITH apy AS (
    SELECT sale_year, SUM(sales) AS apy_sales, SUM(bulk_excluded) AS apy_bulk
    FROM analytics.area_year_price
    WHERE sales_segment = 'Ready resale' AND sale_year BETWEEN 2015 AND 2026
    GROUP BY sale_year),
fs AS (
    SELECT sale_year,
           COUNT(*) FILTER (WHERE analysis_ok) AS fs_ok,
           COUNT(*) FILTER (WHERE bulk_flag)   AS fs_bulk
    FROM analytics.fact_sales
    WHERE sales_segment = 'Ready resale' AND property_type = 'Unit'
      AND property_usage = 'Residential'
    GROUP BY sale_year)
SELECT apy.sale_year, apy_sales, fs_ok, apy_bulk, fs_bulk,
       ROUND(100.0 * apy_bulk / NULLIF(apy_sales + apy_bulk, 0), 1) AS bulk_share_pct
FROM apy JOIN fs USING (sale_year)
ORDER BY 1;
```

**B. Area growth for three windows:**

```sql
WITH w(y0, y1) AS (VALUES (2015, 2025), (2020, 2025), (2021, 2025)),
g AS (
    SELECT w.y0, w.y1, a0.area_id,
           POWER(a1.median_ppsqm / a0.median_ppsqm,
                 (1.0 / (w.y1 - w.y0))::float8) - 1 AS cagr
    FROM w
    JOIN analytics.area_year_price a0
      ON a0.sale_year = w.y0 AND a0.sales_segment = 'Ready resale' AND a0.meets_min_sales
    JOIN analytics.area_year_price a1
      ON a1.area_id = a0.area_id AND a1.sale_year = w.y1
     AND a1.sales_segment = 'Ready resale' AND a1.meets_min_sales)
SELECT y0, y1, COUNT(*) AS areas,
       ROUND((100 * PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY cagr))::numeric, 1) AS median_pct,
       ROUND((100 * MIN(cagr))::numeric, 1) AS min_pct,
       ROUND((100 * MAX(cagr))::numeric, 1) AS max_pct
FROM g GROUP BY y0, y1 ORDER BY y0, y1;
```

**C. Unit-size check for 4 and 5 bedrooms (2025):**

```sql
SELECT bedrooms, sales_segment, property_sub_type, COUNT(*) AS n,
       ROUND(PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY meter_sale_price)::numeric, 0) AS median_ppsqm
FROM analytics.fact_sales
WHERE sale_year = 2025 AND analysis_ok AND property_type = 'Unit'
  AND bedrooms IN (4, 5) AND sales_segment IN ('Ready resale', 'Off-plan sale')
GROUP BY 1, 2, 3
ORDER BY 1, 2, 4 DESC;
```

**D. Area median recomputed from the fact table** (used to confirm that two areas share the same 2025 median, 10,282.78, by coincidence):

```sql
WITH m AS (
    SELECT f.area_id, COUNT(*) AS n,
           PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY f.meter_sale_price) AS median_fact
    FROM analytics.fact_sales f
    WHERE f.sale_year = 2025 AND f.analysis_ok
      AND f.sales_segment = 'Ready resale' AND f.property_type = 'Unit'
    GROUP BY f.area_id)
SELECT a.area_name, m.n, ROUND(m.median_fact::numeric, 2) AS median_from_fact,
       ROUND(p.median_ppsqm::numeric, 2) AS median_in_area_year_price, p.sales
FROM m
JOIN analytics.dim_area a USING (area_id)
JOIN analytics.area_year_price p
  ON p.area_id = m.area_id AND p.sale_year = 2025 AND p.sales_segment = 'Ready resale'
WHERE a.area_name IN ('Al Hebiah First', 'Al Safouh Second');
```
