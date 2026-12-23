# SQL scripts

PostgreSQL scripts, run in numeric order. Naming:

- `NN_...` is a main step.
- A `v` suffix (for example `09v`) is a validation script that only reads data and checks the step before it.
- A letter suffix (for example `11b`, `17c`) is a follow-up or side step added after the main step with that number.

Before running 17c_create_reader_role.sql, replace the password placeholder with your own.

Comments that state expected values (for example row counts in the validation scripts) describe the database at that step. Later steps change some figures; for example, the bulk-registration rule is rebuilt in 17d.

| Script | Purpose |
|---|---|
| `01_create_staging_queries` | Create the staging tables and load the raw files as text |
| `02_row_count_checks` | Reconcile loaded row counts with the source files |
| `03_profile_keys_and_formats` | Profile keys and value formats |
| `04_profile_columns` | Profile blanks and categories per column |
| `05_profile_numbers_and_dates` | Profile numeric ranges and date ranges |
| `06_profile_batch4` | Further profiling of remaining columns [check] |
| `07_feasibility_checks` | Check whether the planned questions can be answered with the data |
| `08_cleaning_prechecks` | Checks before building the clean layer |
| `08b_investigate_duplicates` | Investigate duplicate records |
| `09_build_clean_dimensions` | Build the clean dimension tables |
| `09v_validate_clean_dimensions` | Validate the clean dimensions |
| `10_calibrate_thresholds` | Set data-driven thresholds for suspect values |
| `11_build_clean_transactions` | Build the clean transactions table (suspect rows flagged, not deleted) |
| `11b_test_lto_mirror` | Test of a data relationship found in the transactions [check] |
| `11v_validate_clean_transactions` | Validate the clean transactions |
| `12_add_residential_flag` | Add the residential flag |
| `12v_checks` | Checks for the residential flag |
| `13_build_analytics_layer` | Build the first analytics layer |
| `13v_validate_analytics` | Validate the analytics layer |
| `14_analysis_q1_q3` | Analysis for the first three questions (price levels, growth, off-plan gap) |
| `15_robustness_and_remaining_questions` | Robustness checks and the remaining questions |
| `16_pace_pipeline_bulk` | Delivery pace and pipeline analysis, and the first look at bulk registrations [check] |
| `17_finalize_analytics_layer` | Finalize the analytics layer |
| `17b_update_dim_area` | Update the area dimension (names) |
| `17bv_check_dim_area` | Check the area dimension |
| `17c_create_reader_role` | Create the read-only login used by Power BI |
| `17cv_check_marsa` | Spot check of one area [check] |
| `17d_rebuild_bulk_rule` | Rebuild the bulk-registration rule (version 2) |
| `17dv_validate_bulk_v2` | Validate bulk rule version 2 |
| `17e_check_small_bulk_days` | Check small bulk days [check] |
| `17v_validate_final_layer` | Validate the final analytics layer |
| `18_final_reference_queries` | Reference queries for the final figures |
| `19_area_year_price_with_bulk_share` | Build the area-year price table with bulk share |
| `19v_validate` | Validate the area-year price table |
