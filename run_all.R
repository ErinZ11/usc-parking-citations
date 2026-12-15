# Run from the repository root: Rscript run_all.R
# Uses supplied panels unless the private raw CSV is present.
args <- commandArgs(trailingOnly = TRUE)
required <- c("data.table", "ggplot2", "glmnet", "randomForest", "ranger", "rpart")
missing <- required[!vapply(required, requireNamespace, logical(1), quietly = TRUE)]
if (length(missing)) stop("Install required packages first: ", paste(missing, collapse = ", "))
if (!dir.exists("R")) stop("Run this script from the repository root.")
raw_file <- "data/raw/usc_parking_tickets_20261113.csv"
has_raw <- file.exists(raw_file)
if ("--from-raw" %in% args && !has_raw) stop("Missing private raw CSV: ", raw_file)
steps <- c("R/02_make_model_data.R", "R/03_preliminary_charts.R",
           "R/04_compare_methods.R", "R/06_recency_weights.R",
           "R/05_predictions.R", "R/07_predictions_dow.R", "R/08_calibration.R")
if (has_raw) {
  steps <- c("R/01_build_panel.R", steps)
} else {
  panels <- c("data/interim/panel_main.csv", "data/interim/panel_events_kept.csv")
  if (!all(file.exists(panels))) stop("Missing supplied panels. Restore data/interim/ or provide the raw CSV.")
  message("Raw CSV is not included. Starting from the supplied hourly panels.")
}
rscript <- file.path(R.home("bin"), if (.Platform$OS.type == "windows") "Rscript.exe" else "Rscript")
for (s in steps) {
  message("Running ", s)
  status <- system2(rscript, shQuote(s))
  if (status != 0) stop("Step failed: ", s)
}
message("Analysis completed, including replacement calibration outputs from R/08_calibration.R.")
