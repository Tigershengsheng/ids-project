# Dataset attribution

data.csv is the unchanged UCI 697 CSV: Realinho et al. (2021), Predict Students' Dropout and Academic Success, DOI https://doi.org/10.24432/C5MC89, CC BY 4.0. Retrieved 5 November 2026. Exact SHA-256: 3ef126de5cefff26eb11fbb4237f1a1401cb64b488e2f1d598c23cedeb4c45ae.

4,424 student records, 36 predictors, one three-category Target. See docs/source-notes.md and results/variable-timing-audit.csv before interpreting fields or using the data for an early-warning question. No individual record is displayed in the presentation.

## Variables used in our analysis

| Column in data.csv | Type | Meaning | How we used it |
| --- | --- | --- | --- |
| Target | categorical (Dropout, Enrolled, Graduate) | The student's recorded academic status. | Outcome: Dropout = 1, Enrolled or Graduate = 0 |
| Age at enrollment | numeric, years (17–70) | The student's age when they enrolled. | Predictor, in tens of years |
| Admission grade | numeric, 0–200 (95–190 in our data) | The grade recorded when the student was admitted. | Predictor, in tens of points |
| Course | categorical, 17 courses | The degree programme the student enrolled in. | Predictor, as a factor |
| Gender | categorical (1 = male, 0 = female) | The student's gender as recorded in the dataset. | Not in the model; used only to compare errors between groups |

All other columns are left out of the model, mostly because they are recorded after enrolment (for example semester grades).
