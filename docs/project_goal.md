# Project Goal — Hospital Readmission Analysis

*Status: agreed 2026-12-04 (perspective added same day). Revisit only if a decision below turns out to be infeasible.*

## Decision question

Among adult diabetic inpatients who are discharged alive and not to hospice, **which patients should a health insurer's care-management team prioritize for a nurse follow-up phone call after discharge, when nurse capacity limits outreach to a fixed share of discharges**, and what net benefit can the insurer expect under explicit cost and effectiveness assumptions?

## Perspective

- **Primary: health insurer (payer).** The insurer pays for readmissions, so the value of avoiding one readmission is the avoided readmission cost. The insurer also pays for the calls.
- **Comparison (one row in the sensitivity table, plus a short note): hospital.** Show how the same targeting rule looks for (a) a hospital under a value-based contract (readmissions are a cost) and (b) a fee-for-service hospital (a readmission can be revenue, so net benefit may be near zero or negative). This illustrates how payment incentives change the decision; it is not a second recommendation.

## Key design decisions

| Decision | Choice | Why |
|---|---|---|
| Intervention assumed | Nurse follow-up phone call within a few days of discharge | Low, simple per-patient cost; easy to state as one assumption |
| How the target group is chosen | **Primary:** capacity-based — call the top *k*% of discharges ranked by predicted risk (k ≈ 10–20%). **Secondary check:** cost break-even threshold | Care-management teams work within a fixed staffing budget; break-even shows whether low-risk patients inside the top *k*% are worth calling |
| Baseline to beat | A simple rule (e.g., "≥1 prior inpatient visit") | The business question is whether a model prevents more readmissions than what could be done without one |
| Unit of analysis | First encounter per patient (`patient_nbr`) | Avoids leakage; verify against Strack et al. (2014) |
| Outcome | `readmitted == "<30"` → 1; `">30"` and `"NO"` → 0 | 30-day readmission is the standard quality metric |

## Supporting questions

1. **Descriptive (SQL):** How does the 30-day readmission rate vary by prior utilization, admission source, discharge disposition, age, and primary diagnosis group?
2. **Predictive:** Does logistic regression rank patients well enough (AUC, calibration) to beat the simple-rule baseline at the chosen capacity *k*? Gradient boosting is a comparison only.
3. **Causal (secondary, timeboxed to 3–4 days):** After confounder adjustment, is HbA1c testing associated with 30-day readmission? Compare with Strack et al. (2014) and state what an observational design cannot establish. This goes in the memo as a hypothesis for further study, not as a recommendation.

## Assumptions (not estimable from this dataset)

These come from literature and are reported as ranges with a sensitivity analysis, never as single point estimates:

- Cost per follow-up call (borne by the insurer): **TBD (source needed)**
- Insurer's cost of one readmission: **TBD (source needed)**
- Relative reduction in readmission risk from the call: **TBD (source needed); report a range**
- For the hospital comparison row only: net revenue/cost of a readmission under fee-for-service vs. value-based payment: **TBD (source needed)**

## Known data limitations

- Data cover 1999–2008: this is a methods demonstration, not a statement about current care.
- Readmissions are likely captured only within the participating hospitals, so the rate may be underestimated (to be checked in the paper).
- The data are hospital clinical records, not insurer claims. An insurer may not have every feature (e.g., lab tests) at discharge time; note this in the memo and, if time allows, check whether the model holds up using only claims-like features.
- Diabetes is not an HRRP-scored condition; HRRP is background only.

## Definition of done

- One-page decision memo addressed to an insurer's care-management lead: target group (top *k*%), expected readmissions avoided and net benefit under stated assumptions, sensitivity range (including the hospital comparison row), limitations.
- GitHub repo: README opens with the memo's conclusion, followed by SQL scripts and notebooks.
- 2–3 resume bullets (question → method → result), with results stated as estimates under assumptions.

## Non-goals

Deployment; dashboard (Power BI deferred); claims about current care; HRRP penalty calculations; elaborate ICD-code feature engineering (Strack's diagnosis groups suffice); more than two model types; a full second analysis from the hospital perspective.

## Timeline (about 4 weeks)

| Week | Focus | Output |
|---|---|---|
| 1 (Dec 7–13) | Load data into DuckDB (file-backed), table design with IDS_mapping, cohort filters, descriptive readmission metrics in SQL | SQL scripts + cohort table + descriptive summary |
| 2 (Dec 14–20) | Logistic regression, simple-rule baseline, GBM comparison; AUC and calibration | Modeling notebook |
| 3 (Dec 21–27) | Capacity analysis (top *k*%), break-even check, sensitivity (incl. hospital row); HbA1c analysis (≤4 days) | Decision analysis + causal notebooks |
| 4 (Dec 28–Jan 3) | Memo, README, resume bullets; buffer | Final deliverables |
