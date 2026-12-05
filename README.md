# Student Dropout Warnings: How Accurate Are They, and Who Gets Missed?

Using 4,424 records from one Portuguese institution, we tested what age, admission grade and course could tell student-support staff at enrolment. The selected warning rule caught 187 of 285 recorded dropouts in the test set. Among recorded dropouts, it missed 64 of 144 female students and 34 of 141 male students.

## Team members

- Qiyuan Zhang (s2801288), Tigershengsheng
- Xinao Peng (s2972747), HarryPeng725
- Yongqi Xie (s2975845), ReiyumEe
- Yingche Liu (s2939665), yingcheliu0723

| Item | Files |
| --- | --- |
| RStudio project | [student-dropout-final.Rproj](student-dropout-final.Rproj) |
| Formal presentation | [HTML](presentation.html) · [Xaringan source](presentation.Rmd) |
| Talk and English rehearsal notes | [PowerPoint](output/powerpoint/Student_Dropout_Presentation.pptx) · [slides PDF](output/reading-pdfs/01_Presentation.pdf) · [script PDF](output/reading-pdfs/02_Speaker_Notes.pdf) |
| Report | [HTML](report.html) · [R Markdown](report.Rmd) |
| Investigation and code walkthrough | [HTML](investigation.html) · [R Markdown](investigation.Rmd) |
| Data and analysis | [data and attribution](data/README.md) · [analysis script](R/analysis.R) · [training-only cross-validation](R/training-course-cv.R) |
| Reproducibility | [render script](render_project.R) · [verification script](verify_project.R) · [verification results](results/verification.txt) |
| Course and submission checks | [requirements](docs/requirements-checklist.md) · [course map](docs/course-map.md) · [repository access](repository-status.md) |

Open the downloaded HTML in a browser. To reproduce the results, open `student-dropout-final.Rproj` in RStudio. If needed, run `source("R/install.R")`. Run the following from the project root:

```r
source("R/analysis.R")        # rebuild splits, fits, scores and intervals from data/data.csv
source("render_project.R")   # render the slides, report and investigation
source("verify_project.R")   # independently check results against the underlying records
```

## Check-in and team work

At the 6 November check-in, the tutor asked for an update on the team's progress. We received no specific feedback on the project content at that meeting.

Feedback from the 27 November check-in, as recorded by the team, and what we changed:

| Feedback | Response |
| --- | --- |
| The model was not explained clearly | Slide 5 shows the fitted model, interprets its coefficients and works through one prediction. Slide 6 compares it with a constant-risk benchmark. |
| "What a university can do" was too vague | Slide 12 reads the cutoff from adviser capacity, using the validation curve. |
| Missing values and outliers were not explained | Slide 3 and report section 2 state the checks, the coded unknowns and why we kept every record. |

Attendance at the check-in: Tiger, Harry, yingcheLiu and Reiyume.

The feedback also asked us to support model quality with data, explain core IDS concepts and introduce the model directly on a slide. The revised slides define the response and explanatory variables, explain a fitted coefficient and compare test AUC and Brier score with a constant-risk benchmark. The follow-up fits one additional entry variable at a time and compares candidates on the validation set. The original model still anchors the warning and group comparisons. Earlier project-kickoff materials and unused drafts are in [archive](archive/README.md).

`yingcheliu0723` contributed the report and exploratory Displaced comparison in [5201072](https://github.com/Tigershengsheng/ids-project/commit/52010729291c62865b81816630c45ba2e6679c2c). One member submits the two HTML files on Gradescope and adds the rest of the group. Every member completes their own peer evaluation.

## Sources

We obtained UCI dataset 697 from a data source provided by the teaching team.

Realinho et al., [UCI dataset 697](https://doi.org/10.24432/C5MC89), CC BY 4.0; [data descriptor](https://doi.org/10.3390/data7110146). The report describes AI assistance in code, source checks, writing and design. The [figure-review notes](docs/data-to-viz-review.md) trace the Quiz 7 recommendation. Figures and all numerical results are generated in R.
