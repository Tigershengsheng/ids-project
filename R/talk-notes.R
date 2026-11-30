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
    "Imagine it's enrolment week. Advisers can offer students a check-in, but there are no marks yet. Could the enrolment form tell them who to contact first? Each dot is one student record from a Portuguese institution. How well can we flag later recorded dropout, and who does the warning miss?",

    "We have 4,424 records at the normal end of the course, usually three years, or four for Nursing. 1,421 were recorded as dropouts, including some who changed course or institution. 794 were still enrolled. We count them as no recorded dropout at that point. So what does a university know on enrolment day?",

    "In training data, the median age was 22 for dropouts and 19 for graduates. But age and grade overlap a lot. On data quality, no cells were empty, and the outlying dots are unusual but plausible, so we kept every record. Neither variable is enough alone, so we combine them in a model.",

    "We split students into three groups: training to fit the model, validation to make choices, and test to check it on students it has never seen.",

    "The outcome is yes or no, so we use logistic regression. It turns age, admission grade and course, all known on enrolment day, into a probability of dropout. We read the coefficients as odds. Same grade and course, ten years older: about twice the odds. Ten more grade points: about 16 percent lower odds. So a 20-year-old with a grade of 130 in the reference course gets about a 40 percent probability.",

    paste0(
      "Does it rank students well? Test AUC is ", num(model_comparison$test_auc[2],3),
      ". Pick one dropout and one other student, and the model scores the dropout higher about seven times in ten. A constant score gets 0.5. ",
      "Adding prior qualification gave ", num(model_comparison$test_auc[3],3),
      ", but the interval for that change includes zero, so we keep the original model. When should it warn?"
    ),

    paste0(
      "Now every student has a score, and we warn at or above a cutoff. On validation, we wanted to warn at least seven in ten recorded dropouts with the fewest false warnings. That gives a cutoff of 0.31, which warned ",
      num(round(validation_dropouts * validation$Sensitivity)), " of ", num(validation_dropouts),
      ". Seventy percent is our example. A university would set its own."
    ),

    paste0(
      "We kept 0.31 fixed and moved to the separate test set. There, ", num(selected$TP + selected$FN), " of ", num(selected$n),
      " students had a recorded dropout. We warned ", num(selected$TP), ", or ", pct(selected$Sensitivity),
      ", and missed ", num(selected$FN), ". That's about two in three caught."
    ),

    paste0(
      "Is that good? Never warning is ", pct(baseline$Accuracy),
      " accurate but catches nobody, so accuracy alone misleads. Compared with 0.50, our cutoff catches ",
      num(selected$TP - comparison$TP), " more dropouts but adds ",
      num(selected$FP - comparison$FP), " false warnings. That's ",
      num((selected$TP + selected$FP) - (comparison$TP + comparison$FP)),
      " extra check-ins, and fewer than half of our warnings matched a recorded dropout. So who were the ", num(selected$FN), " we missed?"
    ),

    paste0(
      "Among women with a dropout record, we missed ",
      num(female$FN), " of ", num(female$TP+female$FN), ", about ", pct(female$FNR,0),
      ". Among men, ", num(male$FN), " of ", num(male$TP+male$FN), ", about ", pct(male$FNR,0),
      ". That's a ", num(-100*gap$estimate,0), "-point gap. But the other error goes the other way. Without a dropout record, we falsely warned about half the men, ",
      pct(male$FPR,0), ", and a third of the women, ", pct(female$FPR,0),
      ". And on validation, the same rule's gap was only about ", num(100*s4$validation_gap,0),
      " points, so I wouldn't build policy on ", num(-100*gap$estimate,0), ". Could a higher cutoff close the gap?"
    ),

    paste0(
      "At 0.50, the gap shrinks from ", num(-100*gap$estimate,0), " points to ", num(100*(women50$FNR-men50$FNR),0),
      ". Fairer? But total misses jump from ", num(selected$FN), " to ", num(comparison$FN),
      ": ", s4$more_missed_men, " more men and ", s4$more_missed_women,
      " more women with no warning. The gap shrank only because both groups got worse, men even more."
    ),

    paste0(
      "So what can a university do? Three steps. One, start from staff time. If advisers can contact ",
      round(1000*reach$WarningRate[2]), " of every 1,000 new students, picking at random reaches about ", pct(reach$WarningRate[2],0),
      " of recorded dropouts. Our scores reach ", pct(reach$Sensitivity[2],0), " on validation and ", pct(s4$test_reach[2],0),
      " on test. Same staff, many more students. Two, keep another route to support for the students we miss. Three, recheck the gap in every new intake. A warning can tell a university who to call first. Whether the call helps is the next thing to find out. Thank you."
    ),
    ""  # Slide 13 stays on screen for questions.
  )
}

