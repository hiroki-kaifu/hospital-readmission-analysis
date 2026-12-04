# Targeting Post-Discharge Outreach for Diabetic Inpatients

> **Bottom line (to be written in Week 4):** *Placeholder for the decision memo's conclusion: which patients a health insurer's care-management team should call after discharge, the expected readmissions avoided and net benefit under stated assumptions, and the key limitations.*

## Business question

Among adult diabetic inpatients discharged alive and not to hospice, which patients should a health insurer's care-management team prioritize for a nurse follow-up phone call when nurse capacity is limited, and what net benefit can be expected under explicit cost and effectiveness assumptions?

See [`docs/project_goal.md`](docs/project_goal.md) for scope, design decisions, and assumptions.

## Approach

1. **SQL (DuckDB):** load and model the data, build the analysis cohort, compute descriptive 30-day readmission metrics.
2. **Prediction:** logistic regression (main) vs. a simple-rule baseline, with gradient boosting as a comparison; evaluated by AUC, calibration, and capacity-based targeting.
3. **Decision analysis:** expected readmissions avoided and net benefit for the top *k*% of discharges, with sensitivity analysis.
4. **Causal question (secondary):** association between HbA1c testing and readmission after confounder adjustment, compared with Strack et al. (2014).

## Data

UCI Machine Learning Repository, *Diabetes 130-US Hospitals for Years 1999–2008* (dataset id 296).
Companion paper: Strack B. et al. (2014). Impact of HbA1c Measurement on Hospital Readmission Rates: Analysis of 70,000 Clinical Database Patient Records. *BioMed Research International*. doi:10.1155/2014/781670

Raw files are not committed. To reproduce:

1. Download the dataset from the UCI repository page.
2. Place `diabetic_data.csv` and `IDS_mapping.csv` in `data/raw/`.

The data cover 1999–2008; this project is a methods demonstration, not a statement about current care.

## Repository structure

```
data/raw/          original UCI files (not tracked)
data/processed/    derived files (not tracked)
sql/               SQL scripts, run in numbered order
scripts/           helper scripts (e.g. run_sql.py)
notebooks/         analysis notebooks, numbered by step
reports/figures/   figures used in the memo and README
docs/              project goal and decision memo
```

## Setup

```bash
python -m venv .venv
.venv\Scripts\activate        # Windows
pip install -r requirements.txt
python scripts/run_sql.py     # builds data/readmission.duckdb from the raw files
```

## Cohort

| Step | Rows |
|---|---|
| All encounters | 101,766 |
| First encounter per patient | 71,518 |
| Excluding death / hospice discharges (final cohort) | 69,973 |

30-day readmission rate in the cohort: 8.97% (6,277 / 69,973).
Strack et al. (2014) applied the same two steps in the same order and report 69,984 encounters; the small difference (11 encounters) is not yet explained. One candidate: the raw file has no dates, so "first encounter" is approximated by the lowest `encounter_id`.
