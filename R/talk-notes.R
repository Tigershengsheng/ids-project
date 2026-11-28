# Spoken English for both the main deck and the four-person rehearsal script.
# Source R/setup.R before calling this function from the project root.
talk_notes <- function() {
  model_comparison <- load_results()$model_extension$test
  read_result <- function(file) read.csv(file.path("results", file))
  metrics <- read_result("test-metrics.csv")
  comparison <- subset(metrics, Rule == "Enrolment model: threshold 0.50")
  baseline <- subset(metrics, Rule == "Always no warning")
  selected <- subset(metrics, Rule == "Enrolment model: validation rule")
  rate <- read_result("fairness-group-metrics.csv")
  alt <- read_result("fairness-threshold-05.csv")
  female <- subset(rate, gender == "Female")
  male <- subset(rate, gender == "Male")
  women50 <- subset(alt, gender == "Female")
  men50 <- subset(alt, gender == "Male")
  config <- jsonlite::read_json("results/frozen-configuration.json")
  validation <- subset(read_result("validation-thresholds.csv"), abs(threshold - config$threshold) < 1e-8)
  validation_dropouts <- sum(subset(read_result("split-counts.csv"),
                                   split == "Validation" & target == "Dropout")$n)
  # The stored gap runs male minus female. Reverse the sign and the interval ends together.
  gap <- subset(read_result("fairness-gaps.csv"), metric == "FNR")
  c(
    "Imagine it's enrolment week. A university has advisers who can offer students a check-in, but nobody has any marks for the new semester yet. Could the information on an enrolment form help those advisers decide whom to contact first? Each dot here stands for one student record from a Portuguese institution. Our question has two parts. How well could we flag later recorded dropout, and who would that warning miss?",

    "We looked at 4,424 records at the normal end of the programme, usually three years after entry, or four for Nursing. The institution recorded 1,421 dropouts. That includes some students who changed course or institution. Another 794 were still enrolled. We kept them, alongside graduates, as students with no recorded dropout at that point. They may have graduated later. So what could we actually have known about any of these students on enrolment day?",

    "In the training records, the median age was 22 for recorded dropouts and 19 for graduates. The line marks the median and the box covers the middle half. Age and grade both overlap across outcomes. I'll hand over to our second speaker to explain how we combine those inputs.",

    "We split the records into three groups. We fit the model on training data, make our choices on validation data, and measure performance on separate test records. So what exactly are we fitting?",

    "This is the actual logistic regression we fitted in R. The response is recorded dropout, coded zero or one. R estimates a coefficient for age, admission grade and each course relative to the reference. Here is what the fit predicts for a 20-year-old in the reference course with a grade of 130. The fitted equation gives about a 40 percent probability of recorded dropout. How well do scores like this rank the test students?",

    paste0(
      "AUC measures how well the scores rank recorded dropouts above other students. Our original model scored ",
      num(model_comparison$test_auc[2],3), ", compared with 0.5 when everyone got the same score. ",
      "Adding prior qualification scored ", num(model_comparison$test_auc[3],3),
      ". The interval for that change includes zero, and we had already seen results on these test records. So we treat it as exploratory. We use the highlighted original model for the rest of the talk. How did we choose when to warn?"
    ),

    paste0(
      "We chose the cutoff on the validation set. Our target was to flag at least seven in ten students with recorded dropout. Among the cutoffs that met it, we picked the one with the fewest false warnings. At 0.31, we flagged ",
      num(round(validation_dropouts * validation$Sensitivity)), " of ", num(validation_dropouts),
      " such students in validation. Then we froze the cutoff and evaluated it on a separate test set."
    ),

    paste0(
      "Now we kept the cutoff at 0.31 and used it on a separate test set. Of the ",
      num(selected$n), " test students, ", num(selected$TP + selected$FN), " had a recorded dropout. We warned ",
      num(selected$TP), " of those students, or ", pct(selected$Sensitivity), ", and missed ",
      num(selected$FN), ". That's the same measure we used on validation, with a new group of students. What would change if we used a higher cutoff on these same test students?"
    ),

    paste0(
      "Look at the first row. Never warning gets ", num(baseline$TN), " of ", num(baseline$n),
      " decisions right, or ", pct(baseline$Accuracy), ". It still catches zero dropouts. We care about who a warning reaches. ",
      "Compared with 0.50, 0.31 catches ", num(selected$TP - comparison$TP), " more dropouts and adds ",
      num(selected$FP - comparison$FP), " false warnings. Staff would need to handle ",
      num((selected$TP + selected$FP) - (comparison$TP + comparison$FP)),
      " extra check-ins. Even then, we miss ", num(selected$FN), " recorded dropouts. Who are they?"
    ),

    paste0(
      "Start with the denominators. These ",
      num(female$TP+female$FN),
      " women and ",
      num(male$TP+male$FN),
      " men all had a dropout recorded. The same rule missed ",
      num(female$FN),
      " women, or ",
      pct(female$FNR),
      ", and ",
      num(male$FN),
      " men, or ",
      pct(male$FNR),
      ". The gap was ",
      pp(-gap$estimate),
      ". We resampled the test records within each group, keeping the model and cutoff fixed. The 95% bootstrap interval for that gap ran from ",
      num(-100*gap$upper,1),
      " to ",
      num(-100*gap$lower,1),
      " points. What happens to the gap if we raise the cutoff?"
    ),

    paste0(
      "At 0.50, the gap shrinks to ",
      pp(women50$FNR-men50$FNR),
      ". Look where both markers went. The rule now misses ",
      pct(women50$FNR),
      " of the women and ",
      pct(men50$FNR),
      " of the men with a dropout record. Total misses rise from ",
      num(selected$FN),
      " to ",
      num(comparison$FN),
      ". If I looked only at the gap, I'd miss the main point. In both groups, someone who later had a dropout recorded was less likely to get a warning."
    ),

    "Before using a rule like this, I'd ask two questions. Does it hold up in the next intake, and can advisers follow up that many warnings? An adviser could use a warning to offer a conversation and check what the student needs. We measured a university record. Finding out whether that conversation actually helps students stay would take a study of the support itself. Thank you.",
    ""  # Slide 13 stays on screen for questions.
  )
}

