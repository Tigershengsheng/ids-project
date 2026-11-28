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
  source("R/speaker4.R", local = TRUE)
  s4 <- speaker4_numbers()
  reach <- s4$capacity
  c(
    "Imagine it's enrolment week. A university has advisers who can offer students a check-in, but nobody has any marks for the new semester yet. Could the information on an enrolment form help those advisers decide whom to contact first? Each dot here stands for one student record from a Portuguese institution. Our question has two parts. How well could we flag later recorded dropout, and who would that warning miss?",

    "We looked at 4,424 records at the normal end of the programme, usually three years after entry, or four for Nursing. The institution recorded 1,421 dropouts. That includes some students who changed course or institution. Another 794 were still enrolled. We kept them, alongside graduates, as students with no recorded dropout at that point. They may have graduated later. So what could we actually have known about any of these students on enrolment day?",

    "In the training records, the median age was 22 for recorded dropouts and 19 for graduates. The line marks the median and the box covers the middle half. Age and grade both overlap across outcomes. The dots are unusual but plausible, so we kept them, and no cells were empty. I'll hand over to our second speaker to explain how we combine those inputs.",

    "We split the records into three groups. We fit the model on training data, make our choices on validation data, and measure performance on separate test records. So what exactly are we fitting?",

    "The outcome is yes or no, so we used logistic regression, with only what a university knows on enrolment day. Each coefficient has a meaning. With the same grade and course, a student ten years older has about twice the odds of recorded dropout. Ten more grade points means about 16 percent lower odds. For a 20-year-old in the reference course with a grade of 130, the model gives about a 40 percent probability. How well do scores like this rank the test students?",

    paste0(
      "AUC measures how well the scores rank recorded dropouts above other students. Our original model scored ",
      num(model_comparison$test_auc[2],3), ", compared with 0.5 when everyone got the same score. ",
      "Adding prior qualification scored ", num(model_comparison$test_auc[3],3),
      ". The interval for that change includes zero, and we had already seen results on these test records. So we treat it as exploratory. We use the highlighted original model for the rest of the talk. How did we choose when to warn?"
    ),

    paste0(
      "The original model gives us a risk score. To decide when to warn, we used the validation set. We required the rule to warn at least seven in ten recorded dropouts, then chose the cutoff with the fewest false warnings. Seventy percent is our example, and a university would set its own. At 0.31, we warned ",
      num(round(validation_dropouts * validation$Sensitivity)), " of ", num(validation_dropouts),
      " recorded dropouts. How did that same cutoff do on another group?"
    ),

    paste0(
      "We kept 0.31 and switched from validation to test. This was a separate group. Of the ",
      num(selected$n), " test students, ", num(selected$TP + selected$FN), " had a recorded dropout. We warned ",
      num(selected$TP), " of them, or ", pct(selected$Sensitivity), ", and missed ",
      num(selected$FN), ". We can now compare different warning rules on these same test students."
    ),

    paste0(
      "Never warning looks reasonable if we only read the accuracy column. It gets ", pct(baseline$Accuracy),
      " right because most students had no recorded dropout. It catches zero dropouts. Lowering the cutoff from 0.50 to 0.31 warns ",
      num(selected$TP - comparison$TP), " more students with a dropout record, with ",
      num(selected$FP - comparison$FP), " extra false warnings. That's ",
      num((selected$TP + selected$FP) - (comparison$TP + comparison$FP)),
      " extra check-ins if we follow up every warning, and fewer than half of our warnings matched a recorded dropout. Who was still missed?"
    ),

    paste0(
      "To understand the ", num(selected$FN), " missed warnings, start with the students who had recorded dropout. Among women with a dropout record, we missed ",
      num(female$FN), " of ", num(female$TP+female$FN), ", about ", pct(female$FNR,0),
      ". For men it was ", num(male$FN), " of ", num(male$TP+male$FN), ", about ", pct(male$FNR,0),
      ". That's a gap of about ", num(-100*gap$estimate,0), " points, with a bootstrap interval from ",
      num(-100*gap$upper,1), " to ", num(-100*gap$lower,1),
      ". But there's another side. Among students with no dropout record, we falsely warned ",
      pct(male$FPR,0), " of men and ", pct(female$FPR,0),
      " of women. And on validation, the missed-dropout gap was only about ", num(100*s4$validation_gap,0),
      " points. Let's see what happens to each group if we raise the cutoff."
    ),

    paste0(
      "At 0.50 the gap shrinks from ", num(-100*gap$estimate,0), " points to ", num(100*(women50$FNR-men50$FNR),0),
      ". Both markers still move towards more misses. The total goes from ", num(selected$FN), " to ", num(comparison$FN),
      ". That's ", s4$more_missed_men, " more men and ", s4$more_missed_women,
      " more women with no warning. We need to look at the miss rate in each group as well as the gap between them."
    ),

    paste0(
      "So what would a university actually do with this? Start with one question: how many students can your advisers contact? Say it's ",
      round(1000*reach$WarningRate[2]), " in every 1,000. On validation, a cutoff of 0.40 reaches ", pct(reach$Sensitivity[2],0),
      " of recorded dropouts. Pick the same number at random and you'd expect about ", pct(reach$WarningRate[2],0),
      ". With more staff, our 0.31 rule contacts ", round(1000*reach$WarningRate[3]), " and reaches ", pct(reach$Sensitivity[3],0),
      ", and ", pct(s4$test_reach[3],0), " on the test set. Keep another way in for the students it misses, and recheck the gap in each cohort. Does that contact help anyone stay? That's the next study. Thank you."
    ),
    ""  # Slide 13 stays on screen for questions.
  )
}

