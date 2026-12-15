# USC Parking Citation Analysis

ECON 460 final project, Fall 2026. Replication materials for **When Are USC Parking Lots Most Likely to Record a Citation?**

We predict whether at least one citation is recorded in a particular lot and hour. This is a location-hour outcome, not an individual driver's ticket risk. The final sample covers 11 University Park locations and 56,798 lot-date-hour observations.

**Calibration analysis:** [R/08_calibration.R](R/08_calibration.R) generates a replacement calibration plot and observation-level test predictions using the weighted-lasso specification from R/06. This is a newly generated analysis, not the historical ten-penalty-grid fit.

## How to run

Download with **Code → Download ZIP**, extract, and set the R/RStudio working directory to the repository root. Install packages once:

```r
install.packages(c("data.table", "ggplot2", "glmnet", "randomForest", "ranger", "rpart"))
source("run_all.R")
```

Alternatively run `Rscript run_all.R` from the repository root. The runner starts from the supplied hourly panels when the private raw CSV is absent; it rebuilds the panels first when the raw file is present. Use `Rscript run_all.R --from-raw` to require raw-data rebuilding.

Windows uses one worker; supported Unix-like systems use four. Model specifications and seeds are retained. Bootstrap fitting can take substantial time. Package/platform differences may affect numerical results.

## Scripts and execution order

| Script | Purpose |
| --- | --- |
| [01_build_panel.R](R/01_build_panel.R) | Optional raw processing: select lots, teaching dates and hours, exclude event lot-days, build complete panels. |
| [02_make_model_data.R](R/02_make_model_data.R) | Prepare main and events-kept modeling datasets. |
| [03_preliminary_charts.R](R/03_preliminary_charts.R) | Historical-share charts and tables. |
| [04_compare_methods.R](R/04_compare_methods.R) | Compare six unweighted methods. |
| [06_recency_weights.R](R/06_recency_weights.R) | Choose half-lives on Spring 2026; evaluate weighted/unweighted models on Fall 2026. |
| [05_predictions.R](R/05_predictions.R) | Weighted lasso hourly estimates, 500-date bootstrap intervals and event-day robustness. |
| [07_predictions_dow.R](R/07_predictions_dow.R) | Additional predictions by location, weekday and hour. |
| [08_calibration.R](R/08_calibration.R) | Replacement calibration analysis, test predictions, grouped rates and figure. |

## Connection to the report

| Report item | Source |
| --- | --- |
| Table 1 | `R/06_recency_weights.R`; `outputs/model_results/tables/recency_test_summary.csv`. |
| Figure 1 | `R/05_predictions.R`; `outputs/model_results/tables/predictions_lot_hour.csv`. |
| Figure 2 | Royal Street estimates and interval bounds in the same predictions table. |
| Figure 3 | Replacement analysis: `R/08_calibration.R`; `outputs/model_results/figures/6_calibration.png` and `outputs/model_results/tables/calibration_bins.csv`. |
| Event-day robustness | `R/05_predictions.R`; `outputs/model_results/tables/robustness_events_kept.csv`. |

Figure styling in the report may differ from upstream charts; these paths identify the underlying estimates. `3_downey_way_predicted.png` is a Downey Way hourly prediction chart, not the report's calibration Figure 3.

The selected lasso uses a 182.5-day half-life. Its committed mean Fall 2026 deviance is 0.6473 and AUC is 0.7601. Random forest has a slightly higher AUC; lasso was chosen on deviance. Fall 2026 was used for method selection and is not an untouched final evaluation after selection.

## Calibration outputs

Run `Rscript R/08_calibration.R` from the repository root, or run the complete pipeline. The script trains on earlier semesters and evaluates Fall 2026 using a 182.5-day half-life, date-grouped ten-fold CV and the default glmnet lambda path. It saves test predictions, per-lot deviance, fit settings, calibration groups, session information, fitting warnings and `6_calibration.png`.

Verified replacement results: mean lot deviance 0.6473364, mean prediction 13.8616%, observed share 13.7147%, 10,682 test rows. In the 30-40% group, 951 observations have mean prediction 35.3759% and observed share 41.0095%. There are 83 observations at or above 50%. These counts differ from the historical report figure; update that figure and its numerical discussion together when adopting this replacement.

## Data and documentation

- `data/interim/`: supplied location-date-hour panels.
- `data/processed/`: main and robustness modeling datasets.
- `outputs/`: committed upstream tables and charts; rerunning scripts overwrites corresponding outputs.
- [Data dictionary](docs/DATA_DICTIONARY.md).
- [Methods notes](docs/methods_comparison.md).
- [Output definitions](outputs/model_results/EXPLANATION.md).

The raw export contains license plates and account IDs and is not distributed. To rebuild from raw data, place it at `data/raw/usc_parking_tickets_20261113.csv`. Do not commit that file. Published data are aggregated by location, date and hour.

The historical calendar is defined in `R/01_build_panel.R`. Earlier dates use school-level calendars. The code does not exclude Veterans Day on November 11, 2024, although a separate historical university calendar lists that holiday. This fork preserves the original sample rather than silently changing report estimates.

## Provenance and team

This submission-oriented fork retains the history of [Lena Wang's original repository](https://github.com/lenawang1299-tech/usc-parking-citations). Upstream credits identify Fangyu Liu for data collection and Lena Wang for the initial pipeline and modeling code. This fork organizes replication materials under Erin Zhang's account.

Report team: Erin Zhang, Lena Wang, Fangyu Liu, Richard Li and Jackson Cong.

Changes concern documentation, execution order, missing-raw-data handling and Windows worker counts. Model specifications are unchanged. Archived slides in reports/ and the future-app plan are retained for provenance but are not needed to run or submit the analysis. Use R/, data/, run_all.R and this README as the core replication materials.
