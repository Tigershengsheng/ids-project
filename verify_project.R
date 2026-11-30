# Independent checks against raw rows and saved predictions, not a second analysis fit.
source("R/setup.R")
checks <- character()
check <- function(condition,label) {
  if(!isTRUE(condition)) stop("Verification failed: ",label)
  checks <<- c(checks,label)
}
near <- function(a,b,tol=1e-10) isTRUE(all.equal(as.numeric(a),as.numeric(b),tolerance=tol))
raw <- read.csv("data/data.csv",sep=";",check.names=FALSE,fileEncoding="UTF-8-BOM")
names(raw) <- trimws(names(raw))
membership <- read.csv("results/split-membership.csv")
p <- read.csv("results/test-predictions.csv")
metrics <- read.csv("results/test-metrics.csv",check.names=FALSE)
groups <- read.csv("results/fairness-group-metrics.csv")
gaps <- read.csv("results/fairness-gaps.csv")
bootstrap <- read.csv("results/bootstrap-gaps.csv")
r <- readRDS("results/analysis.rds")
models <- readRDS("results/fitted-models.rds")
check(file_sha256("data/data.csv")=="3ef126de5cefff26eb11fbb4237f1a1401cb64b488e2f1d598c23cedeb4c45ae","Raw file matches independently retrieved SHA-256")
check(nrow(raw)==4424 && ncol(raw)==37 && !anyNA(raw),"Raw dimensions and explicit missingness")
check(identical(sort(membership$row_id),seq_len(nrow(raw))) && !anyDuplicated(membership$row_id),"Every original student row retained exactly once in split membership")
check(length(intersect(membership$row_id[membership$split=="Training"],p$row_id))==0,"Training and test rows disjoint")
check(length(intersect(membership$row_id[membership$split=="Validation"],p$row_id))==0,"Validation and test rows disjoint")
check(setequal(p$row_id,membership$row_id[membership$split=="Test"]),"Predictions cover only and all test rows")
check(all(tapply(membership$split,membership$profile_id,function(x) length(unique(x)))==1),"Exact full-record profiles stay within one partition")
check(identical(as.character(raw$Target[p$row_id]),p$target),"Saved test labels match raw source row IDs")
y <- as.integer(raw$Target[p$row_id]=="Dropout")
gender <- ifelse(raw$Gender[p$row_id]==0,"Female","Male")
check(all(p$dropout==y) && all(p$gender==gender),"Binary endpoint and recorded-gender mapping")
check(sum(raw$Target=="Enrolled")==794 && sum(p$target=="Enrolled")==160,"Enrolled remains visible in the primary cohort and test sample")
term_names <- attr(terms(models$primary),"term.labels")
check(identical(term_names,c("age10","admission10","course")),"Primary formula contains only the three documented entry inputs")
check(!any(grepl("gender|semester|sem|debt|fee|scholar|attendance",names(coef(models$primary)),ignore.case=TRUE)),"No primary sensitive, post-enrolment, timing-uncertain or redundant input")
new_data <- function(ids) data.frame(age10=raw$`Age at enrollment`[ids]/10,
  admission10=raw$`Admission grade`[ids]/10,
  course=factor(as.character(raw$Course[ids]),levels=models$primary$xlevels$course))
X <- model.matrix(delete.response(terms(models$primary)),new_data(p$row_id),contrasts.arg=models$primary$contrasts)
manual_probability <- plogis(drop(X %*% coef(models$primary)))
check(max(abs(manual_probability-p$probability))<1e-12,"Saved probabilities match direct design-matrix/coefficient calculation")
check(all(p$flag==(p$probability>=r$threshold)) && all(p$flag_05==(p$probability>=.5)),"Saved warnings use the two stated thresholds")

# Recalculate threshold choice from validation rows and the saved training fit.
ids <- membership$row_id[membership$split=="Validation"]
vX <- model.matrix(delete.response(terms(models$primary)),new_data(ids),contrasts.arg=models$primary$contrasts)
vp <- plogis(drop(vX %*% coef(models$primary))); vy <- as.integer(raw$Target[ids]=="Dropout")
grid <- seq(.05,.80,.01)
sens <- sapply(grid,function(t) sum(vp>=t & vy==1)/sum(vy==1))
spec <- sapply(grid,function(t) sum(vp<t & vy==0)/sum(vy==0))
eligible <- which(sens>=.7)
best <- eligible[order(-spec[eligible],-grid[eligible])][1]
check(near(r$threshold,grid[best]),"Threshold maximises validation specificity subject to the pre-specified sensitivity target")
check(nrow(r$threshold_row)==1 && near(r$threshold_row$threshold,r$threshold),"Cached chosen-threshold row is unique")
check(!r$configuration$test_used_for_selection && !r$configuration$refit_after_validation,"Configuration records no test selection or validation refit")

# Independent confusion counts and alternative AUC calculation.
z <- c(TP=sum(y==1 & p$flag),FP=sum(y==0 & p$flag),FN=sum(y==1 & !p$flag),TN=sum(y==0 & !p$flag))
check(near(z,unlist(metrics[3,c("TP","FP","FN","TN")])) && sum(z)==nrow(p),"Primary confusion counts sum to the held-out sample")
pairwise_auc <- mean(outer(p$probability[y==1],p$probability[y==0],">") + .5*outer(p$probability[y==1],p$probability[y==0],"=="))
check(near(pairwise_auc,metrics$AUC[3]),"AUC agrees with independent positive-negative pair comparisons")
check(near(mean((p$probability-y)^2),metrics$Brier[3]),"Brier score agrees with direct probability error")
check(near(z["TP"]/(z["TP"]+z["FN"]),metrics$Sensitivity[3]) && near(z["TP"]/(z["TP"]+z["FP"]),metrics$PPV[3]),"Sensitivity and PPV have distinct correct denominators")

# Reconstruct the follow-up extension from original UCI codes and saved coefficients.
v_comparison <- read.csv("results/extension-validation.csv")
t_comparison <- read.csv("results/extension-test.csv")
check(identical(v_comparison$model[v_comparison$selected], "Previous qualification") &&
      identical(attr(terms(models$extended), "term.labels"), c(term_names, "previous_secondary")),
      "Selected extension adds only the prior qualification factor")
extension_probability <- function(ids) {
  d <- new_data(ids)
  d$previous_secondary <- factor(ifelse(raw$`Previous qualification`[ids] == 1L, "Secondary", "Other"),
                                 levels = models$extended$xlevels$previous_secondary)
  design <- model.matrix(delete.response(terms(models$extended)), d, contrasts.arg=models$extended$contrasts)
  plogis(drop(design %*% coef(models$extended)))
}
pair_auc <- function(probability, observed) {
  mean(outer(probability[observed == 1], probability[observed == 0], ">") +
         .5 * outer(probability[observed == 1], probability[observed == 0], "=="))
}
ve <- extension_probability(ids)
eligible_extension <- with(v_comparison, which(validation_auc > validation_auc[1] &
                                                validation_brier < validation_brier[1]))
check(identical(eligible_extension, which(v_comparison$selected)) &&
      near(pair_auc(ve, vy), v_comparison$validation_auc[eligible_extension]) &&
      near(mean((ve - vy)^2), v_comparison$validation_brier[eligible_extension]),
      "Prior qualification is the only candidate to improve both validation metrics")
te <- extension_probability(p$row_id)
training_response <- as.integer(raw$Target[membership$row_id[membership$split == "Training"]] == "Dropout")
baseline_probability <- mean(training_response)
check(near(t_comparison$test_auc, c(.5, pairwise_auc, pair_auc(te, y))) &&
      near(t_comparison$test_brier, c(mean((baseline_probability-y)^2),
                                    mean((p$probability-y)^2), mean((te-y)^2))),
      "Test AUC and Brier for both fitted models and the constant score match direct calculations")
null_loglik <- sum(dbinom(training_response, size=1, prob=baseline_probability, log=TRUE))
check(near(v_comparison$train_pseudo_r2[c(1,eligible_extension)],
           1 - c(as.numeric(logLik(models$primary)), as.numeric(logLik(models$extended))) / null_loglik),
      "Training pseudo-R-squared agrees with the null and fitted log-likelihood ratio")

# Replay the two cutoffs on exactly the same students. The talk reports
# female minus male, while the stored bootstrap differences use the opposite order.
missed_by_group <- function(cutoff) {
  dropout_rows <- y == 1
  tapply(p$probability[dropout_rows] < cutoff, gender[dropout_rows], sum)
}
group_dropout_n <- table(gender[y == 1])
selected_misses <- missed_by_group(r$threshold)
half_misses <- missed_by_group(0.50)
check(near(group_dropout_n[c("Female", "Male")], c(144, 141)) &&
      near(selected_misses[c("Female", "Male")], c(64, 34)) &&
      near(half_misses[c("Female", "Male")], c(113, 92)),
      "Both cutoffs use the same dropout denominators and reproduce the four plotted counts")
gap_pp <- function(misses) {
  rates <- misses / as.numeric(group_dropout_n[names(misses)])
  100 * unname(rates["Female"] - rates["Male"])
}
check(near(round(c(gap_pp(selected_misses), gap_pp(half_misses)), 1), c(20.3, 13.2)) &&
      sum(selected_misses) == 98 && sum(half_misses) == 205,
      "Displayed differences are calculated before rounding, and totals match the two group counts")
check(near(round(100 * quantile(-bootstrap$FNR, c(.025, .975)), 1), c(9.5, 30.7)),
      "The plotted interval is for the female-minus-male gap under the fixed warning rule")
source("R/training-course-cv.R")
course_cv_check <- training_course_cv()
check(sum(course_cv_check$folds$n) == r$configuration$training_n &&
      near(round(course_cv_check$average[, "AUC"], 3), c(.668, .702)) &&
      near(round(pairwise_auc, 3), .718),
      "Training-only five-fold AUC and original-model test AUC are reproduced separately")

for(g in c("Female","Male")) {
  q <- which(gender==g); row <- groups[groups$gender==g,]
  tp <- sum(y[q]==1 & p$flag[q]); fp <- sum(y[q]==0 & p$flag[q]); fn <- sum(y[q]==1 & !p$flag[q]); tn <- sum(y[q]==0 & !p$flag[q])
  check(near(c(tp,fp,fn,tn),unlist(row[c("TP","FP","FN","TN")])),paste(g,"confusion counts independently match raw-row evaluation"))
  expected <- c((tp+fp)/length(q),fp/(fp+tn),fn/(tp+fn),tp/(tp+fp),fn/(fn+tn))
  check(near(expected,unlist(row[c("WarningRate","FPR","FNR","PPV","FOR")])),paste(g,"all three fairness criteria use the stated conditioning groups"))
  check(near(row$FOR,1-row$NPV),paste(g,"sufficiency includes the unflagged prediction stratum"))
}
check(nrow(bootstrap)==5000 && all(is.finite(as.matrix(bootstrap))),"Bootstrap contains 5,000 estimable gap replicates")
for(metric in c("WarningRate","FPR","FNR","PPV","FOR")) {
  row <- gaps[gaps$metric==metric,]
  estimate <- groups[groups$gender=="Male",metric]-groups[groups$gender=="Female",metric]
  interval <- quantile(bootstrap[[metric]],c(.025,.975),names=FALSE)
  check(near(estimate,row$estimate) && near(interval,c(row$lower,row$upper)),paste(metric,"gap direction and percentile interval agree with exports"))
}
check(identical(r$data_sha256,file_sha256("data/data.csv")) && identical(r$analysis_sha256,file_sha256("R/analysis.R")) &&
      identical(r$plan_sha256,file_sha256("docs/analysis-plan.md")),"Cached analysis fingerprints match current data, R source and plan")
html <- paste(readLines("presentation.html",encoding="UTF-8",warn=FALSE),collapse="\n")
chosen_found <- sum(vy == 1 & vp >= r$threshold)
validation_fraction <- sprintf("%d / %d", chosen_found, sum(vy == 1))
check(grepl(validation_fraction, html, fixed = TRUE),
      "The validation figure caption shows the pooled numerator and denominator recomputed from scores")
check(grepl("187",html,fixed=TRUE) && grepl("44.4%",html,fixed=TRUE) && grepl("0.31",html,fixed=TRUE),"Rendered slide content includes the verified primary results")
report_html <- paste(readLines("report.html", encoding="UTF-8", warn=FALSE), collapse="\n")
performance_table <- regmatches(html, regexpr(
  "(?s)&lt;table class=&quot;compare-table performance-table&quot;&gt;.*?&lt;/table&gt;", html, perl=TRUE))
check(grepl("Our logistic regression model", html, fixed=TRUE) &&
      grepl("Response:", html, fixed=TRUE) && grepl("Explanatory:", html, fixed=TRUE) &&
      length(performance_table)==1 &&
      lengths(regmatches(performance_table, gregexpr("&lt;tr", performance_table, fixed=TRUE)))==3 &&
      grepl("Same risk for everyone", performance_table, fixed=TRUE) &&
      grepl("Original · used for warnings", performance_table, fixed=TRUE) &&
      all(vapply(sprintf("%.3f", t_comparison$test_auc[1:2]), function(value) {
        grepl(value, performance_table, fixed=TRUE)
      }, logical(1))) &&
      all(vapply(sprintf("%.3f", t_comparison$test_auc[2:3]), function(value) {
        grepl(value, report_html, fixed=TRUE)
      }, logical(1))), "The slide compares the original model with the constant score and the report retains the exploratory result")
source_text <- paste(readLines("presentation.Rmd", warn=FALSE), collapse="\n")
check(grepl("warning\\s*=\\s*FALSE",source_text) && grepl("echo\\s*=\\s*FALSE",source_text),
      "Presentation source hides analysis code and routine plotting warnings")
# Data-quality and stability figures quoted in the report and slides.
train_rows <- raw[membership$row_id[membership$split == "Training"], ]
iqr_flags <- function(x) {
  q <- quantile(x, c(.25, .75)); fence <- 1.5 * diff(q)
  sum(x < q[1] - fence | x > q[2] + fence)
}
check(near(c(iqr_flags(train_rows$`Age at enrollment`), iqr_flags(train_rows$`Admission grade`)), c(255, 54)) &&
      near(range(train_rows$`Age at enrollment`), c(17, 70)) && near(range(train_rows$`Admission grade`), c(95, 190)),
      "Training outlier counts and ranges match the report")
v_gender <- ifelse(raw$Gender[ids] == 0, "Female", "Male")
v_missed <- tapply(vp[vy == 1] < r$threshold, v_gender[vy == 1], sum)
v_total <- table(v_gender[vy == 1])
check(near(v_missed[c("Female", "Male")], c(45, 39)) && near(v_total[c("Female", "Male")], c(144, 140)),
      "Validation missed-dropout counts by recorded gender match the report and slide 10")
curve <- training_course_cv(compare_age_curve = TRUE)$comparison
curve_mean <- aggregate(AUC ~ model, curve, mean)
check(near(round(curve_mean$AUC[grepl("squared age", curve_mean$model)], 3), .712),
      "Training-only squared-age comparison matches the report")
check(grepl("Validity and reliability", report_html, fixed=TRUE) && grepl("Ethics", report_html, fixed=TRUE) &&
      grepl("45/144", report_html, fixed=TRUE) && grepl("45.7%", html, fixed=TRUE),
      "Report and slides contain the data-quality, stability and precision statements")
writeLines(c(paste(length(checks),"independent checks passed"),checks),"results/verification.txt")
jsonlite::write_json(list(checks_passed=length(checks),checks=checks),"results/verification.json",pretty=TRUE,auto_unbox=TRUE)
cat(length(checks),"independent checks passed.\n")
