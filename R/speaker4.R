# Numbers and charts for slides 10 and 12 only. Nothing here fits a model,
# chooses a cutoff or writes to results/. Source R/setup.R first.
speaker4_numbers <- function() {
  read_result <- function(file) read.csv(file.path("results", file))
  cutoff <- jsonlite::read_json("results/frozen-configuration.json")$threshold
  rate <- read_result("fairness-group-metrics.csv")
  alt <- read_result("fairness-threshold-05.csv")
  at <- function(data, group) data[data$gender == group, ]

  # Score the validation rows with the saved primary fit.
  raw <- read.csv("data/data.csv", sep = ";", check.names = FALSE, fileEncoding = "UTF-8-BOM")
  split <- read.csv("results/split-membership.csv")
  rows <- raw[split$row_id[split$split == "Validation"], ]
  fit <- readRDS("results/fitted-models.rds")$primary
  probability <- predict(fit, type = "response", newdata = data.frame(
    age10 = rows[["Age at enrollment"]] / 10, admission10 = rows[["Admission grade"]] / 10,
    course = factor(as.character(rows$Course), levels = fit$xlevels$course)))
  dropout <- rows$Target == "Dropout"
  missed <- dropout & probability < cutoff
  validation <- lapply(c(Female = 0, Male = 1), function(code) {
    c(missed = sum(missed[rows$Gender == code]), dropouts = sum(dropout[rows$Gender == code]))
  })
  rate_variance <- function(x) unname(prod(c(x["missed"], x["dropouts"] - x["missed"])) / x["dropouts"]^3)
  miss_rate <- vapply(validation, function(x) unname(x["missed"] / x["dropouts"]), numeric(1))

  thresholds <- read_result("validation-thresholds.csv")
  pick <- function(x) thresholds[which.min(abs(thresholds$threshold - x)), ]
  capacity <- do.call(rbind, lapply(c(0.50, 0.40, cutoff), pick))
  # Recomputed rates must agree with the saved validation table.
  stopifnot(abs(mean(probability >= cutoff) - pick(cutoff)$WarningRate) < 1e-8,
            abs(1 - mean(missed[dropout]) - pick(cutoff)$Sensitivity) < 1e-8)

  test <- read_result("test-predictions.csv")
  test_reach <- vapply(capacity$threshold, function(x)
    mean(test$probability[test$dropout == 1] >= x - 1e-8), numeric(1))
  list(cutoff = cutoff, female = at(rate, "Female"), male = at(rate, "Male"),
       more_missed_women = at(alt, "Female")$FN - at(rate, "Female")$FN,
       more_missed_men = at(alt, "Male")$FN - at(rate, "Male")$FN,
       validation = validation,
       validation_gap = miss_rate[["Female"]] - miss_rate[["Male"]],
       # Normal-approximation interval, the same method as the report.
       validation_ci = miss_rate[["Female"]] - miss_rate[["Male"]] +
         c(-1.96, 1.96) * sqrt(rate_variance(validation$Female) + rate_variance(validation$Male)),
       test_contact = vapply(capacity$threshold, function(x) mean(test$probability >= x - 1e-8), numeric(1)),
       thresholds = thresholds, capacity = capacity, test_reach = test_reach)
}

speaker4_figures <- function(s) {
  suppressPackageStartupMessages(library(ggplot2))
  ink <- "#172D30"; muted <- "#445B59"; teal <- "#086764"; purple <- "#694D87"; line <- "#CACCC2"
  percent <- scales::label_percent(accuracy = 1)
  base <- theme_minimal(base_size = 20, base_family = "sans") +
    theme(text = element_text(colour = ink), axis.title = element_text(size = 17),
          axis.text = element_text(colour = muted, size = 15), panel.grid.minor = element_blank(),
          panel.grid.major = element_line(colour = line, linewidth = 0.3),
          plot.margin = margin(8, 15, 5, 10))
  save_chart <- function(name, chart, width, height) {
    stem <- file.path("figures", paste0("talk-", name))
    ggsave(paste0(stem, ".png"), chart, width = width, height = height, dpi = 155, bg = "#FFFFFF")
    ggsave(paste0(stem, ".pdf"), chart, width = width, height = height,
           device = grDevices::pdf, useDingbats = FALSE, bg = "#FFFFFF")
  }

  row <- function(g, label) data.frame(gender = label, error = c("Missed", "Falsely warned"),
    n = c(g$FN, g$FP), total = c(g$FN + g$TP, g$FP + g$TN))
  errors <- rbind(row(s$female, "Female"), row(s$male, "Male"))
  errors$error <- factor(errors$error, levels = c("Missed", "Falsely warned"),
    labels = c("Missed: share of students with recorded dropout",
               "Falsely warned: share of students without recorded dropout"))
  errors$gender <- factor(errors$gender, levels = c("Male", "Female"))
  chart <- ggplot(errors, aes(n / total, gender, fill = gender)) +
    geom_col(width = 0.6) +
    geom_text(aes(label = sprintf("%s  (%d / %d)", pct(n / total), n, total)),
              hjust = 0, nudge_x = 0.012, size = 6.2, colour = ink) +
    facet_wrap(~error, ncol = 1) +
    scale_fill_manual(values = c(Female = purple, Male = teal), guide = "none") +
    scale_x_continuous(limits = c(0, 0.72), breaks = c(0, .2, .4, .6), labels = percent, expand = c(0, 0)) +
    labs(x = NULL, y = NULL) + base +
    theme(panel.grid.major.y = element_blank(), axis.text.y = element_text(size = 17),
          strip.text = element_text(colour = ink, size = 17, face = "bold", hjust = 0))
  save_chart("errors", chart, 11, 3.75)

  points <- s$capacity
  focus <- points[which.min(abs(points$threshold - 0.40)), ]
  x <- 1000 * focus$WarningRate
  points$label <- paste("cutoff", num(points$threshold, 2))
  curve <- ggplot(s$thresholds, aes(WarningRate * 1000, Sensitivity)) +
    annotate("segment", x = 0, y = 0, xend = 1000, yend = 1, linetype = "longdash", colour = muted) +
    geom_line(colour = teal, linewidth = 1.3) +
    annotate("segment", x = x, xend = x, y = focus$WarningRate, yend = focus$Sensitivity,
             colour = purple, linewidth = 1.3, arrow = grid::arrow(length = grid::unit(0.13, "in"))) +
    annotate("point", x = x, y = focus$WarningRate, size = 3.6, shape = 21, fill = "#FFFFFF",
             colour = purple, stroke = 1.4) +
    geom_point(data = points, size = 4, colour = teal) +
    geom_text(data = points, aes(label = label), hjust = 1, nudge_x = -20, nudge_y = 0.035,
              size = 5, colour = ink) +
    annotate("label", x = x + 22, y = 0.375, hjust = 0, size = 5.6, colour = purple, fill = "#FFFFFF",
             linewidth = 0, fontface = "bold",
             label = sprintf("%d contacts: %s, not %s", as.integer(round(x)),
                             pct(focus$Sensitivity, 0), pct(focus$WarningRate, 0))) +
    annotate("text", x = 610, y = 0.52, label = "contacted at random", colour = muted, size = 5.2, hjust = 0) +
    scale_x_continuous(limits = c(0, 1000), breaks = seq(0, 1000, 250)) +
    scale_y_continuous(limits = c(0, 1), labels = percent) +
    labs(x = "Students contacted per 1,000 entrants", y = "Recorded dropouts reached") + base
  save_chart("capacity", curve, 8.4, 4.6)
  invisible(NULL)
}
