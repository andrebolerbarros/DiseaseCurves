# Inbox - DiseaseCurves

> Read §1 and §2 at the start of every session. Read §3.1-3.3 only when your task touches them. Parked issues are in `A1c_Backlog.md`, not read at session start.

## 1. Summary

**Where we are:** 2026-12-13 — migration to the A4a layout done; answers to the earlier questions implemented. Unit tests pass, notebooks parse and the Stan files pass `check_syntax`; none has been rendered or fitted. Next: your answers to the bounded-vitals proposal (`Q16`, `D15`); then build it and move the Stan priors into `config/params`.

**Open:** Q: 1 · Plan: 0 · Code: 0 · Backlog: 0

| Step | Name | Status | Last change | Open items |
|---|---|---|---|---|
| S1 | Data preparation | draft | 2026-12-13 | — |
| S2 | Exploratory analysis | draft | 2026-12-13 | — |
| S3 | Phenomenological models | draft | 2026-12-13 | — |
| S4 | ODE model (latent severity) | draft | 2026-12-13 | Q16 |
| S5 | Bayesian estimation | draft | 2026-12-13 | — |
| S6 | Full mechanistic model | draft | 2026-12-13 | Q16 |

Project-wide: —.

**Status:** `draft` (being discussed in A1a) · `approved` (André; ready to build) · `implemented` (code committed; reviewed in §3.3) · `dropped` (reason in A1a). The code for S1-S6 already exists; `draft` means André has not approved the plan for it.

## 2. Requests

<!-- André: add as `* R<n> (YYYY-MM-DD): …` -->

## 3. Open issues

### 3.1 Questions

> Q1-Q5 come from reading the code while setting up `llm/` on 2026-12-13. Nothing was run, and this was not a full code review.











* Q16 (2026-12-13) · S6: The default forward simulation of the full model (`D10`, same equations as `full_sepsis.stan`) is not plausible: temperature rises to 77 °C (the fever term can only push up, `f_T / alpha_T` = 40 °C), weight falls to -659 % and glucose to -1088 mg/dL (the loss terms have no floor), and pathogen reaches its ceiling in both groups. Stan has the same structure, so simulated non-survivor hypothermia cannot be reproduced. Do you want to rebuild the vital equations (e.g. bounded responses, a way to fall below baseline) and the default values?
  - **Priority:** High
  - **Status:** Open
  - **Resolution:**
  - **Feedback:**
    A: (chat, 2026-12-13) bounded vitals: each vital relaxes towards a target set by the driver; review the full model's pathogen clearance in the same pass.
    C: recorded as `D14` in A1a. Proposal written: `Z_Notes/2026-12-13_bounded_vitals_proposal.md` (`D15`); waiting for your answers to D-a to D-e.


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
