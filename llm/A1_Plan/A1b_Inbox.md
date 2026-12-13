# Inbox - DiseaseCurves

> Read §1 and §2 at the start of every session. Read §3.1-3.3 only when your task touches them. Parked issues are in `A1c_Backlog.md`, not read at session start.

## 1. Summary

**Where we are:** 2026-12-13 — `llm/` set up; migration to the A4a layout (`Q7`) started: steps 1-5 of 12 done, next is step 6 in `Z_Notes/2026-12-13_migration_plan.md`. Pipeline never run; simulated data only. Open questions for André in §3.1.

**Open:** Q: 11 · Plan: 0 · Code: 0 · Backlog: 0

| Step | Name | Status | Last change | Open items |
|---|---|---|---|---|
| S1 | Data preparation | draft | 2026-12-13 | Q1 |
| S2 | Exploratory analysis | draft | 2026-12-13 | — |
| S3 | Phenomenological models | draft | 2026-12-13 | — |
| S4 | ODE model (latent severity) | draft | 2026-12-13 | Q11 |
| S5 | Bayesian estimation | draft | 2026-12-13 | Q2, Q3 |
| S6 | Full mechanistic model | draft | 2026-12-13 | Q4, Q5, Q6, Q10 |

Project-wide: Q7, Q8, Q9.

**Status:** `draft` (being discussed in A1a) · `approved` (André; ready to build) · `implemented` (code committed; reviewed in §3.3) · `dropped` (reason in A1a). The code for S1-S6 already exists; `draft` means André has not approved the plan for it.

## 2. Requests

<!-- André: add as `* R<n> (YYYY-MM-DD): …` -->

## 3. Open issues

### 3.1 Questions

> Q1-Q5 come from reading the code while setting up `llm/` on 2026-12-13. Nothing was run, and this was not a full code review.

* Q1 (2026-12-13) · S1: The simulator writes `vital_parameters.xlsx` and `terminal_measurements.xlsx` into `data/01_raw/` with `overwrite = TRUE`, the same place real data is meant to go. Running it after adding real data would destroy them. Proposal: simulator writes only to `data/03_simulated/`, and S1 takes the input folder from a parameter.
  - **Priority:** High
  - **Status:** Open
  - **Resolution:**
  - **Feedback:**

* Q2 (2026-12-13) · S5: Notebook 05 calls `fit$loo()`, but `ode_sepsis.stan` defines no `log_lik`, so the call should fail. The save chunk comes after it, so the fit would not be saved, and notebook 06 reads `loo_result.rds`. Proposal: add pointwise `log_lik`; decide the unit left out (observation or animal).
  - **Priority:** High
  - **Status:** Open
  - **Resolution:**
  - **Feedback:**

* Q3 (2026-12-13) · S5: The posterior predictive check in notebook 05 picks the `temp_rep` columns as one contiguous block per animal. Draw matrices are column-major (animal index varies fastest), so the block mixes animals. Proposal: select `seq(idx, by = N_animals, length.out = N_time)`.
  - **Priority:** High
  - **Status:** Open
  - **Resolution:**
  - **Feedback:**

* Q4 (2026-12-13) · S6: The full model exists in three versions. `full_sepsis.stan` reuses `h_P` as half-saturation for temperature, weight and glucose, and clamps `W0 - W` at zero. The R ODE has separate `h_T`, `h_W`, `h_G`, an immune fever term and `phi`; `WORKFLOW.md` and notebook 06 have the separate half-saturations but neither the immune term nor `phi`. Which is the intended model?
  - **Priority:** High
  - **Status:** Open
  - **Resolution:**
  - **Feedback:**

* Q5 (2026-12-13) · S6: `full_sepsis.stan` compares terminal CFU and immune values with the prediction at the last time point (168 h) for every animal, although non-survivors are sacrificed earlier. Proposal: pass the sacrifice time per animal.
  - **Priority:** High
  - **Status:** Open
  - **Resolution:**
  - **Feedback:**

* Q6 (2026-12-13) · S6: Are mean log10 CFU across organs (`D8`) and neutrophil % / 10 (`D9`) the observations you want for pathogen and immune states?
  - **Priority:** Moderate
  - **Status:** Open
  - **Resolution:**
  - **Feedback:**

* Q7 (2026-12-13) · all: Code migration to the A4a layout (chosen 2026-12-13, not done): move functions to `workflow/97_functions/` with tests, parameters to `config/params/`, add `config/environment.yml` and `00_template.qmd`; notebooks 03, 04 and 06 define functions, and notebook 01 duplicates `01_data_preparation.R`.
  - **Priority:** Moderate
  - **Status:** Open
  - **Resolution:**
  - **Feedback:**

* Q8 (2026-12-13) · all: Notebooks write to `workflow/0X_<stage>/`, while A4a says `data/0X_<stage>/` and `results/`, and `ResultsSummary.md` lists files in `results/` that no notebook writes. Which layout wins?
  - **Priority:** Moderate
  - **Status:** Open
  - **Resolution:**
  - **Feedback:**
    C: decided by André in chat (migration plan D2, D3); stays open until migration step 11.

* Q9 (2026-12-13) · all: The repo is on GitHub. Do you want `llm/` itself committed to it?
  - **Priority:** Moderate
  - **Status:** Open
  - **Resolution:**
  - **Feedback:**

* Q10 (2026-12-13) · S6: The simple-vs-full model comparison and `predict_outcome()` are placeholders, `simple_sepsis.stan` is unused, and `00_disease_curves_scratch.qmd` is a Python scratchpad outside the pipeline. Build, or drop?
  - **Priority:** Light
  - **Status:** Open
  - **Resolution:**
  - **Feedback:**

* Q11 (2026-12-13) · S4: In notebook 04, `ode_residuals` starts from the survivor parameters for both groups and optimises six of them, so the non-survivor fit keeps the survivor values of `delta_W` and `kappa_G`. Proposal: pass each group's own defaults.
  - **Priority:** Moderate
  - **Status:** Open
  - **Resolution:**
  - **Feedback:**

### 3.2 Plan review

Not run yet.

### 3.3 Code review

Not run yet.

#### Notebooks

##### 00_template.qmd — Q7 · not yet reviewed
##### 01_data_preparation.qmd — S1 · not yet reviewed
##### 02_exploratory_analysis.qmd — S2 · not yet reviewed
##### 03_phenomenological_models.qmd — S3 · not yet reviewed
##### 04_ode_models.qmd — S4 · not yet reviewed
##### 05_bayesian_estimation.qmd — S5 · not yet reviewed
##### 06_complex_models.qmd — S6 · not yet reviewed

#### Scripts

##### 00_utils.R (+ test_00_utils.R, run_tests.R) — Q7 · not yet reviewed
##### 02_exploratory_analysis.R (+ test) — S2 · not yet reviewed
##### 03_phenomenological_models.R (+ test) — S3 · not yet reviewed
##### 04_ode_models.R (+ test) — S4 · not yet reviewed
##### 05_bayesian_estimation.R (+ test) — S5 · not yet reviewed
##### 06_complex_models.R (+ test) — S6 · not yet reviewed
##### 90_simulate.R (+ test), 90_simulate_data.R — S1 · not yet reviewed
##### 01_data_preparation.R (+ test) — S1 · not yet reviewed
##### ode_sepsis.stan — S5 · not yet reviewed
##### full_sepsis.stan — S6 · not yet reviewed
##### simple_sepsis.stan — unused · not yet reviewed
