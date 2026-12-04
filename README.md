# Targeting Post-Discharge Outreach for Diabetic Inpatients

An analysis of ~70,000 diabetic inpatients from 130 U.S. hospitals (1999–2008), asking:

> **Which patients should a health insurer's care-management team call after discharge, when nurses can reach only a limited share of patients — and what is that worth?**

## Key findings

*To be written once the analysis is complete (Week 4).*

## Approach

| Step | Notebook |
|---|---|
| Check data structure, keys, missing values, and code lookups; build the analysis cohort | [`01_data_checks.ipynb`](notebooks/01_data_checks.ipynb) |
| Describe 30-day readmission rates across patient groups | *planned* |
| Predict 30-day readmission (logistic regression vs. a simple rule; gradient boosting for comparison) | *planned* |
| Estimate readmissions avoided and net benefit for the top *k*% of discharges | *planned* |
| Association between HbA1c testing and readmission (secondary) | *planned* |

Scope, design decisions, and assumptions: [`docs/project_goal.md`](docs/project_goal.md).

## Analysis cohort

| Step | Rows |
|---|---|
| All encounters | 101,766 |
| First encounter per patient | 71,518 |
| Excluding death / hospice discharges (final cohort) | 69,973 |

30-day readmission rate: **8.97%** (6,277 of 69,973). Strack et al. (2014) applied the same two steps and report 69,984 encounters; the small difference is not yet explained.

## Data caveats

- Readmissions to hospitals outside the source database are not captured, so readmission rates are likely underestimated.
- The file has no dates; a patient's "first" encounter is approximated by the lowest `encounter_id`.
- Data are from 1999–2008. This is a methods demonstration, not a statement about current care.
- Results are associations from observational data unless stated otherwise.

## Tools

DuckDB (SQL) · Python (pandas, scikit-learn, statsmodels, matplotlib) · Jupyter

AI assistance (Claude) was used for code review, debugging, and editing.

## Reproduce

1. Download the [Diabetes 130-US Hospitals for Years 1999–2008](https://archive.ics.uci.edu/dataset/296/diabetes+130-us+hospitals+for+years+1999-2008) dataset from the UCI Machine Learning Repository and place `diabetic_data.csv` and `IDS_mapping.csv` in `data/raw/`.
2. Install dependencies and load the data:
   ```bash
   pip install -r requirements.txt
   python scripts/load_data.py
   ```
3. Run the notebooks in `notebooks/` in order.

The data is not included in this repository.

Companion paper: Strack B. et al. (2014). Impact of HbA1c Measurement on Hospital Readmission Rates: Analysis of 70,000 Clinical Database Patient Records. *BioMed Research International*. doi:10.1155/2014/781670

## Repository structure

```
data/raw/        # UCI CSVs (not tracked)
scripts/         # load_data.py: loads CSVs into readmission.duckdb
notebooks/       # 01 data checks and cohort, later analysis notebooks
figures/         # exported charts
reports/         # one-page memo
docs/            # project goal and design decisions
```
