# Inbox - DiseaseCurves

> Read §1 and §2 at the start of every session. Read §3.1-3.3 only when your task touches them. Parked issues are in `A1c_Backlog.md`, not read at session start.

## 1. Summary

**Where we are:** 2026-12-13 — migration to the A4a layout done (12 of 12 steps); unit tests pass and notebooks parse, but none has been rendered and no model fitted. Notebook 03 is expected to fail on the simulated data (`Q12`). All questions answered on 2026-12-13; next is implementing the answers in §3.1.

**Open:** Q: 9 · Plan: 0 · Code: 0 · Backlog: 0

| Step | Name | Status | Last change | Open items |
|---|---|---|---|---|
| S1 | Data preparation | draft | 2026-12-13 | — |
| S2 | Exploratory analysis | draft | 2026-12-13 | — |
| S3 | Phenomenological models | draft | 2026-12-13 | Q12, Q14 |
| S4 | ODE model (latent severity) | draft | 2026-12-13 | Q11 |
| S5 | Bayesian estimation | draft | 2026-12-13 | Q2, Q3, Q13 |
| S6 | Full mechanistic model | draft | 2026-12-13 | Q4, Q5, Q10, Q13 |

Project-wide: —.

**Status:** `draft` (being discussed in A1a) · `approved` (André; ready to build) · `implemented` (code committed; reviewed in §3.3) · `dropped` (reason in A1a). The code for S1-S6 already exists; `draft` means André has not approved the plan for it.

## 2. Requests

<!-- André: add as `* R<n> (YYYY-MM-DD): …` -->

## 3. Open issues

### 3.1 Questions

> Q1-Q5 come from reading the code while setting up `llm/` on 2026-12-13. Nothing was run, and this was not a full code review.


* Q2 (2026-12-13) · S5: Notebook 05 calls `fit$loo()`, but `ode_sepsis.stan` defines no `log_lik`, so the call should fail. The save chunk comes after it, so the fit would not be saved, and notebook 06 reads `loo_result.rds`. Proposal: add pointwise `log_lik`; decide the unit left out (observation or animal).
  - **Priority:** High
  - **Status:** Open
  - **Resolution:**
  - **Feedback:**
    A: (chat, 2026-12-13) leave out one animal.
    C: recorded; not implemented yet.

* Q3 (2026-12-13) · S5: The posterior predictive check in notebook 05 picks the `temp_rep` columns as one contiguous block per animal. Draw matrices are column-major (animal index varies fastest), so the block mixes animals (now `rep_columns()` in `05_bayesian_estimation.R`). Proposal: select `seq(idx, by = N_animals, length.out = N_time)`.
  - **Priority:** High
  - **Status:** Open
  - **Resolution:**
  - **Feedback:**
    A: (chat, 2026-12-13) fix it.
    C: recorded; not implemented yet.

* Q4 (2026-12-13) · S6: The full model exists in three versions. `full_sepsis.stan` reuses `h_P` as half-saturation for temperature, weight and glucose, and clamps `W0 - W` at zero. The R ODE has separate `h_T`, `h_W`, `h_G`, an immune fever term and `phi`; `WORKFLOW.md` and notebook 06 have the separate half-saturations but neither the immune term nor `phi`. Which is the intended model?
  - **Priority:** High
  - **Status:** Open
  - **Resolution:**
  - **Feedback:**
    A: (chat, 2026-12-13) the Stan version is the intended model; align R and `WORKFLOW.md`.
    C: recorded; not implemented yet.

* Q5 (2026-12-13) · S6: `full_sepsis.stan` compares terminal CFU and immune values with the prediction at the last time point (168 h) for every animal, although non-survivors are sacrificed earlier. Proposal: pass the sacrifice time per animal.
  - **Priority:** High
  - **Status:** Open
  - **Resolution:**
  - **Feedback:**
    A: (chat, 2026-12-13) use each animal's exact sacrifice time.
    C: recorded; not implemented yet.



* Q10 (2026-12-13) · S6: The simple-vs-full model comparison and `predict_outcome()` are placeholders, `simple_sepsis.stan` is unused, and `00_disease_curves_scratch.qmd` is a Python scratchpad outside the pipeline. Build, or drop?
  - **Priority:** Light
  - **Status:** Open
  - **Resolution:**
  - **Feedback:**
    A: (chat, 2026-12-13) keep model comparison and outcome prediction as planned work; delete `simple_sepsis.stan` and the scratch notebook.
    C: recorded; not implemented yet.

* Q11 (2026-12-13) · S4: In notebook 04, `ode_residuals()` (now in `04_ode_models.R`) starts from the survivor parameters for both groups and optimises six of them, so the non-survivor fit keeps the survivor values of `delta_W` and `kappa_G`. Proposal: pass each group's own defaults.
  - **Priority:** Moderate
  - **Status:** Open
  - **Resolution:**
  - **Feedback:**
    A: (chat, 2026-12-13) each group uses its own defaults.
    C: recorded; not implemented yet.

* Q12 (2026-12-13) · S3: On the current simulated data (seed 42) `nlme` fails for temperature and glucose, and the per-group `nls` fallback for temperature stops with "Missing value or an infinity produced when evaluating the model", so notebook 03 cannot render. The model and start values are unchanged from the 2026-02 code. Should the start values, the fitting method (e.g. bounded `nls`) or the temperature model (`D3`, which has no hypothermic term for non-survivors) change?
  - **Priority:** High
  - **Status:** Open
  - **Resolution:**
  - **Feedback:**
    A: (chat, 2026-12-13) add a delayed hypothermia term for non-survivors.
    C: recorded; not implemented yet.

* Q13 (2026-12-13) · S5, S6: `build_obs_matrices()` counts a time point as observed when temperature is present. A missing weight or glucose there becomes 0 in the simple model and stays `NA` in the full model, which Stan rejects. The simulated data have no such gaps; real data may. Proposal: one mask per vital.
  - **Priority:** Moderate
  - **Status:** Open
  - **Resolution:**
  - **Feedback:**
    A: (chat, 2026-12-13) one mask per vital.
    C: recorded; not implemented yet.

* Q14 (2026-12-13) · S3: `build_population_predictions()` turns a failed prediction into `NA` without a message, against the fail-loudly rule. Proposal: let it stop.
  - **Priority:** Moderate
  - **Status:** Open
  - **Resolution:**
  - **Feedback:**
    A: (chat, 2026-12-13) stop with the error.
    C: recorded; not implemented yet.


### 3.2 Plan review

Not run yet.

### 3.3 Code review

Not run yet.

#### Notebooks

##### 00_template.qmd — all · not yet reviewed
##### 01_data_preparation.qmd — S1 · not yet reviewed
##### 02_exploratory_analysis.qmd — S2 · not yet reviewed
##### 03_phenomenological_models.qmd — S3 · not yet reviewed
##### 04_ode_models.qmd — S4 · not yet reviewed
##### 05_bayesian_estimation.qmd — S5 · not yet reviewed
##### 06_complex_models.qmd — S6 · not yet reviewed

#### Scripts

##### 00_utils.R (+ test_00_utils.R, run_tests.R, helper-data.R) — all · not yet reviewed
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
