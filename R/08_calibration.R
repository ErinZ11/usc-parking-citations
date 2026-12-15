# Replacement calibration analysis for report Figure 3.
# Run from the repository root: Rscript R/08_calibration.R
# Uses the R/06 weighted-lasso specification and glmnet default lambda path,
# rather than the historical report's separate ten-value grid.
library(data.table)
library(glmnet)
library(ggplot2)
tab_dir <- "outputs/model_results/tables"
fig_dir <- "outputs/model_results/figures"
for (p in c(tab_dir, fig_dir)) dir.create(p, recursive = TRUE, showWarnings = FALSE)
d <- fread("data/processed/model_data.csv")
d[, `:=`(date = as.IDate(date), hour_f = factor(hour),
  weekday = factor(weekday, levels = c("Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun")),
  semester = factor(semester, levels = c("fall", "spring")))]
lots <- c("McCarthy Way", "Downey Way", "Figueroa St.", "Royal St.", "Shrine",
          "Lot 2", "Jefferson St.", "Flower St.", "Lot V", "37th Place", "Grand Ave.")
half_life <- 182.5
xmat <- function(z) model.matrix(~ hour_f * weekday * semester, data = z)[, -1]
fit_info <- list()
warnings_seen <- character()
pred <- rbindlist(lapply(lots, function(l) {
  cat("Calibrating:", l, "\n"); flush.console()
  tr <- d[lot == l & split == "train"]
  te <- d[lot == l & split == "test"]
  stopifnot(nrow(tr) > 0, nrow(te) > 0, max(tr$date) < min(te$date))
  w <- 0.5 ^ (as.numeric(max(tr$date) - tr$date) / half_life)
  w <- w / mean(w)
  set.seed(460)
  days <- unique(tr$date)
  folds <- sample(rep(1:10, length.out = length(days)))[match(tr$date, days)]
  cv <- withCallingHandlers(
    cv.glmnet(xmat(tr), tr$any_ticket, family = "binomial", weights = w,
              type.measure = "deviance", foldid = folds),
    warning = function(e) {
      warnings_seen <<- c(warnings_seen, paste(l, conditionMessage(e), sep = ": "))
      invokeRestart("muffleWarning")
    })
  p <- as.numeric(predict(cv, xmat(te), s = "lambda.min", type = "response"))
  stopifnot(length(p) == nrow(te), all(is.finite(p)), all(p >= 0 & p <= 1))
  fit_info[[l]] <<- data.table(lot = l, seed = 460L, half_life = half_life,
    lambda_min = cv$lambda.min, lambda_values_fitted = length(cv$lambda),
    training_rows = nrow(tr), test_rows = nrow(te))
  data.table(lot = l, date = te$date, hour = te$hour,
             any_ticket = te$any_ticket, prediction = p)
}))
stopifnot(nrow(pred) == sum(d$split == "test"),
          !anyDuplicated(pred[, .(lot, date, hour)]))
# Equal-lot average deviance, matching the report's scoring convention.
scores <- pred[, {
  p <- pmin(pmax(prediction, 0.001), 0.999)
  .(deviance = -2 * mean(any_ticket * log(p) + (1-any_ticket) * log(1-p)))
}, by = lot]
summary <- data.table(mean_lot_deviance = mean(scores$deviance),
  mean_prediction = mean(pred$prediction), observed_share = mean(pred$any_ticket),
  test_rows = nrow(pred), lots = uniqueN(pred$lot))
# Pool unweighted test observations across lots for calibration.
pred[, bin := cut(prediction, breaks = c(0, .05, .1, .2, .3, .4, .5, 1),
  labels = c("0-5%", "5-10%", "10-20%", "20-30%", "30-40%", "40-50%", "50-100%"),
  include.lowest = TRUE, right = FALSE)]
stopifnot(!anyNA(pred$bin))
bins <- pred[, .(n = .N, predicted = mean(prediction), observed = mean(any_ticket)), by = bin]
setorder(bins, bin)
stopifnot(sum(bins$n) == nrow(pred))
fwrite(pred, file.path(tab_dir, "calibration_predictions.csv"))
fwrite(scores, file.path(tab_dir, "calibration_by_lot.csv"))
fwrite(rbindlist(fit_info), file.path(tab_dir, "calibration_fit_settings.csv"))
fwrite(summary, file.path(tab_dir, "calibration_summary.csv"))
fwrite(bins, file.path(tab_dir, "calibration_bins.csv"))
writeLines(capture.output(sessionInfo()), file.path(tab_dir, "calibration_session_info.txt"))
writeLines(if (length(warnings_seen)) warnings_seen else "No fitting warnings.",
           file.path(tab_dir, "calibration_fit_warnings.txt"))
upper <- min(1, max(.6, ceiling(max(bins$predicted, bins$observed) * 10) / 10 + .05))
p <- ggplot(bins, aes(predicted, observed)) +
  geom_abline(slope = 1, intercept = 0, linetype = "dashed", colour = "grey50") +
  geom_line(colour = "#315b8a", linewidth = .5) +
  geom_point(colour = "#315b8a", size = 3) +
  geom_text(aes(label = n), vjust = -1, size = 3.2) +
  scale_x_continuous(labels = function(z) paste0(round(100*z), "%")) +
  scale_y_continuous(labels = function(z) paste0(round(100*z), "%")) +
  coord_equal(xlim = c(0, upper), ylim = c(0, upper)) +
  labs(title = "Calibration on Fall 2026", x = "Mean predicted probability",
       y = "Observed share with a citation",
       caption = "Recency-weighted lasso; labels show test observations in each group.") +
  theme_minimal(base_size = 12) + theme(panel.grid.minor = element_blank())
ggsave(file.path(fig_dir, "6_calibration.png"), p, width = 7, height = 5.5, dpi = 200)
print(summary)
print(bins)
if (length(warnings_seen)) message("Fitting warnings were recorded in calibration_fit_warnings.txt.")
