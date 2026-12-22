# Dubai Residential Market: an Investor's View

An end-to-end analysis of Dubai property sales (2015-2026) built for a retail investor deciding **where** and **when** to buy. Raw government open data went through PostgreSQL (staging, cleaning, analytics) into a five-page Power BI dashboard.

![Market overview](dashboard/Screenshots/p1_market_overview.png)

## What the analysis found

- **Prices fell, then recovered.** The ready-resale median was 11,413 AED/sqm in 2015, fell to 8,009 in 2020 and reached 14,591 in 2025.
- **The off-plan price gap narrowed.** Off-plan units sold about 10% above ready ones in 2015, 82% above in 2020 and 36% above in 2025, mostly because ready prices rose. It is a gap between new and resale stock, not a like-for-like premium.
- **Growth depends on the start year.** Median area growth is about 1.1% a year for 2015-2025 but 12.8% for 2020-2025, because 2020 was the low.
- **Area price levels differ by a factor of almost five.** Among 49 areas with 30+ sales in 2025, medians range from 6,772 (Al Warsan First) to 31,561 AED/sqm (Jumeirah First).
- **Supply is scheduled to arrive in a wave.** 23% of active projects with an end date are already past it (249 of 1,073). Planned completions peak in 2027 and 2028 (about 107,000 and 99,000 units).

## Dashboard pages

1. **Market Overview:** ready vs off-plan prices and the gap over time
2. **Where to Buy:** price level vs annual growth by area, with sample sizes and bulk share
3. **Off-plan vs Ready:** the price gap by unit size and by area
4. **Delivery Risk and Supply:** overdue projects, planned completions, supply pressure per area
5. **Method and Limitations:** rules, definitions and caveats

Screenshots are in [`dashboard/Screenshots/`](dashboard/Screenshots/) and a PDF export is in [`dashboard/`](dashboard/).

## How it was built

`Raw CSV files -> staging (all text, counts reconciled) -> clean (typed, suspect rows flagged, not deleted) -> analytics (reporting tables) -> Power BI (star model, DAX)`

Key decisions (all logged in the [decisions log](docs/cleaning_decisions.md)):

- Residential unit sales only; ready resale and off-plan are never pooled.
- Bulk and fixed-rate registrations are flagged and excluded, so a single batch cannot move an area's median.
- Medians of price per sqm, because prices are skewed; area figures need 30+ qualifying sales.
- Every dashboard measure was checked against a SQL query or a logged figure (see the [measure dictionary](docs/measure_dictionary.md)).

**Tools:** PostgreSQL, SQL, Power BI, DAX.

## Limitations

- Planned completion dates are developer estimates and often slip; unit counts are missing for many projects, so the supply pipeline is understated.
- Growth is past performance, not a forecast, and depends on the chosen window.
- Area medians can mix property types and product tiers.
- Metro and parking effects could not be tested (too few comparable areas).

## Explore the project

- [Decisions log](docs/cleaning_decisions.md): every cleaning and analysis decision, with the evidence
- [Analysis findings](docs/analysis_findings.md)
- [Measure dictionary](docs/measure_dictionary.md): every dashboard measure, its DAX and how it was verified
- [SQL scripts](sql/README.md): the numbered build, validation and analysis scripts
- [Data sources](data/README.md): where to download the data

## Repository structure

```
sql/        numbered build, validation and analysis scripts
docs/       decisions log, findings, measure dictionary
dashboard/  screenshots, PDF export and the Power BI theme file
data/       how to obtain the data (no raw data is included)
```

## Reproduce

1. Download the four Dubai Land Department datasets listed in [data/README.md](data/README.md).
2. Create a PostgreSQL database and run the scripts in `sql/` in numeric order (see [sql/README.md](sql/README.md); scripts ending in `v` are read-only validation checks). In `17c_create_reader_role.sql`, replace the password placeholder with your own.
3. Connect Power BI (Import mode) to the `analytics` schema with the read-only login and recreate the measures from the [measure dictionary](docs/measure_dictionary.md).

## Data and licence

Source: Dubai Land Department open data from the Data.Dubai portal ([data.dubai](https://data.dubai/en/)): Real Estate Transactions Details, Real Estate Projects and two lookup tables (dataset links in [data/README.md](data/README.md)), used under the Open Data Licence. This project is independent and is not affiliated with or endorsed by the Dubai Government or any Dubai Government entity. The data is provided as-is; this is an analysis, not investment advice. No developer names are used.

## Author

Mamoon Al Tawashi | [LinkedIn](https://www.linkedin.com/in/mamoon-al-tawashi/)
