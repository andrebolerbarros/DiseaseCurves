# Inbox - DiseaseCurves

> Read §1 and §2 at the start of every session. Read §3.1-3.3 only when your task touches them. Parked issues are in `A1c_Backlog.md`, not read at session start.

## 1. Summary

**Where we are:** 2026-12-13 — migration to the A4a layout done; answers to the earlier questions implemented. Unit tests pass, notebooks parse and the Stan files pass `check_syntax`; none has been rendered or fitted. Bounded vitals built (`D15`, R and Stan; syntax-checked only). Next: priors for the new parameters and their move into `config/params` (`Q18`).

**Open:** Q: 2 · Plan: 0 · Code: 0 · Backlog: 0

| Step | Name | Status | Last change | Open items |
|---|---|---|---|---|
| S1 | Data preparation | draft | 2026-12-13 | — |
| S2 | Exploratory analysis | draft | 2026-12-13 | — |
| S3 | Phenomenological models | draft | 2026-12-13 | Q19 |
| S4 | ODE model (latent severity) | draft | 2026-12-13 | — |
| S5 | Bayesian estimation | draft | 2026-12-13 | Q18 |
| S6 | Full mechanistic model | draft | 2026-12-13 | Q18 |

Project-wide: —.

**Status:** `draft` (being discussed in A1a) · `approved` (André; ready to build) · `implemented` (code committed; reviewed in §3.3) · `dropped` (reason in A1a). The code for S1-S6 already exists; `draft` means André has not approved the plan for it.

## 2. Requests

<!-- André: add as `* R<n> (YYYY-MM-DD): …` -->

## 3. Open issues

### 3.1 Questions

> Q1-Q5 come from reading the code while setting up `llm/` on 2026-12-13. Nothing was run, and this was not a full code review.











* Q18 (2026-12-13) · S5, S6: The bounded-vitals equations (`D15`) add parameters to the Stan models (`a_T`, `b_T`, `k_W`, `L_W`, `k_G`, `L_G`, `H_T`) that need priors, and A4a asks for priors as data in `config/params` instead of in the `.stan` files. Priors are a modelling choice. Proposal: I write prior values from the provisional defaults (log-scale normals with SD 0.5-1) in the same change that moves all priors into `config/params`, and you review them before any fit. Is that acceptable, or do you want to supply the priors?
  - **Priority:** Moderate
  - **Status:** Open
  - **Resolution:**
  - **Feedback:**

* Q19 (2026-12-13) · S3: On the simulated data (seed 42) the glucose `nlme` fit still fails ("step halving factor reduced below minimum") and notebook 03 uses the per-group `nls` fallback for glucose, so glucose has two separate fits and no shared mixed-effects structure. Is the fallback acceptable, or should the glucose start values or model change (as was done for temperature in `Q12`)?
  - **Priority:** Light
  - **Status:** Open
  - **Resolution:**
  - **Feedback:**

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
