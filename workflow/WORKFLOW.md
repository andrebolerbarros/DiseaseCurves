# Workflow: Disease Curves in Murine Sepsis

**Date:** 2026-02-22
**Author:** Claude (Opus 4.6)
**Reviewer:** Andre S. Barros

---

## Objective

Develop mathematical models to characterise disease trajectories in a murine
sepsis model, distinguish survivor from non-survivor dynamics, and build a
Bayesian predictive framework for outcome classification.

## Pipeline Overview

```
01_data_preparation  -->  02_exploratory_analysis  -->  03_phenomenological_models
                                                             |
                                                             v
                                                      04_ode_models
                                                             |
                                                             v
                                                      05_bayesian_estimation
                                                             |
                                                             v
                                                      06_complex_models
```

## Steps

### Step 1: Data Preparation

**Script:** `99_scripts/90_simulate_data.R` (simulated data, for development)
**Functions:** `97_functions/R/01_data_preparation.R`, `90_simulate.R`
**Notebook:** `98_notebooks/01_data_preparation.qmd`

- Read raw Excel files from `s1.input_dir` (`data/90_simulated/`; `data/00_rawdata/` for real data)
- Validate and clean data (flag implausible values, handle missing data)
- Compute derived variables (change from baseline, rates of change)
- Produce master CSVs in `data/01_data_preparation/`

**Input:** `vital_parameters.xlsx`, `terminal_measurements.xlsx`
**Output:** `master_vitals.csv`, `master_vitals_long.csv`, `master_terminal.csv`, `animal_info.csv` in `data/01_data_preparation/`

### Step 2: Exploratory Data Analysis

**Notebook:** `98_notebooks/02_exploratory_analysis.qmd`
**Functions:** `97_functions/R/02_exploratory_analysis.R`

- Visualise individual trajectories (temperature, weight, glucose)
- Compare group means (survivor vs non-survivor) with confidence ribbons
- Examine rates of change as early-warning indicators
- Correlate vital parameters across time
- Explore terminal measurements (CFU, immune cells)
- Identify key dynamical features for model specification

**Output:** Plots and summary tables in the rendered report

### Step 3: Phenomenological Models

**Notebook:** `98_notebooks/03_phenomenological_models.qmd`
**Functions:** `97_functions/R/03_phenomenological_models.R`

- Fit nonlinear mixed-effects models to each vital parameter
- Estimate group-level and individual-level curve parameters
- Model forms:
  - Temperature: double-exponential (acute fever + resolution), plus a delayed logistic drop for non-survivors
  - Weight: saturating loss with optional recovery
  - Glucose: exponential decline to plateau
- Extract parameter estimates to inform ODE model priors

**Output:** Fitted model objects and population-level predictions in `data/03_phenomenological_models/`

### Step 4: ODE Mechanistic Models

**Notebook:** `98_notebooks/04_ode_models.qmd`
**Functions:** `97_functions/R/04_ode_models.R`

- Define coupled ODE system: latent severity driving all vital parameters
- Forward simulation with default parameters (qualitative validation)
- Parameter sensitivity analysis
- Least-squares optimisation as a quick parameter check
- Overlay model predictions on observed data

**Model (Simple):**

| Variable | Equation |
|----------|----------|
| Severity S(t) | dS/dt = r_S * S * (1 - S/K_S) - c_S * t/(t + t_c) * S |
| Temperature T(t) | dT/dt = alpha_T * (T0 + a_T * S - b_T * S^2 - T) |
| Weight W(t) | dW/dt = k_W * (W0 - L_W * S - W) |
| Glucose G(t) | dG/dt = k_G * (G0 - L_G * S - G) |

Each vital moves to a target set by S, so it stays bounded (`D15`). t_c is fixed at 48 h; default values are provisional.

**Key differences between groups:**
- Survivors: lower K_S (severity ceiling), higher c_S (clearance)
- Non-survivors: higher K_S, lower c_S; the vital parameters are shared

**Output:** Optimised parameters and forward simulation in `data/04_ode_models/`

### Step 5: Bayesian Parameter Estimation

**Notebook:** `98_notebooks/05_bayesian_estimation.qmd`
**Functions:** `97_functions/R/05_bayesian_estimation.R`
**Stan models:** `05_bayesian_estimation/stan/ode_sepsis.stan`

- Compile and run Stan ODE model
- MCMC via Hamiltonian Monte Carlo (4 chains, adapt_delta = 0.9)
- ODE integration within Stan using `ode_rk45()`
- Diagnostics: trace plots, Rhat, ESS, divergences
- Posterior distributions for all parameters
- Posterior predictive checks
- Model comparison via LOO-CV

**Technical notes:**
- Parameters estimated on log scale for positivity
- Missing data handled via observation mask (non-survivors have censored tails)
- Priors informed by Step 3 (phenomenological fits) and biological plausibility

**Output:** Stan fit object, posterior draws and LOO results in `data/05_bayesian_estimation/`

### Step 6: Complex Mechanistic Model

**Notebook:** `98_notebooks/06_complex_models.qmd`
**Functions:** `97_functions/R/06_complex_models.R`
**Stan model:** `05_bayesian_estimation/stan/full_sepsis.stan`

- Replace latent severity with explicit pathogen (P) and immune (I) dynamics
- Integrate terminal CFU and immune cell data
- Phase space analysis (pathogen-immune portraits)
- Bayesian estimation of the 15-parameter/group model
- Model comparison: simple vs full
- Outcome prediction framework

**Full Model:**

| Variable | Equation |
|----------|----------|
| Pathogen P(t) | dP/dt = r_P * P * (1 - P/K_P) - alpha_P * I * P |
| Immune I(t) | dI/dt = s_I + beta_I * P / (P + h_I) - d_I * I |
| Temperature T(t) | dT/dt = alpha_T * (T0 + f_T * x1 - H_T * x2 - T) |
| Weight W(t) | dW/dt = k_W * (W0 - L_W * x1 - W) |
| Glucose G(t) | dG/dt = k_G * (G0 - L_G * x1 - G) |

with x1 = P / (P + h_P) and x2 = P / (P + rho * h_P). The vitals move to targets set by the pathogen, so they stay bounded (`D15`). rho is fixed at 1000; default values are provisional.

**Output:** Full model fit and forward simulations in `data/06_complex_models/`; outcome prediction is a placeholder

---

## Folder Structure

```
config/
|-- environment.yml
+-- params/                        # 00_common.yml, 01-06 per step, 90_simulate.yml
data/                              # not committed
|-- 00_rawdata/                    # real data, read-only
|-- 90_simulated/                  # simulated data
+-- 01_data_preparation/ ...       # intermediate outputs per step
results/simulated/                 # end-point results from simulated data
workflow/
|-- WORKFLOW.md                    # This file
|-- 05_bayesian_estimation/stan/   # ode_sepsis.stan, full_sepsis.stan
|-- 97_functions/
|   |-- R/                         # 00_utils.R, 01-06 per step, 90_simulate.R
|   +-- tests/                     # run_tests.R and test_*.R
|-- 98_notebooks/                  # 00_template.qmd, 01-06 analysis notebooks
+-- 99_scripts/                    # 90_simulate_data.R
```

## Software Requirements

| Package | Purpose | Version |
|---------|---------|---------|
| R | Base language | >= 4.2 |
| tidyverse | Data wrangling and plotting | >= 2.0 |
| deSolve | ODE numerical integration | >= 1.36 |
| nlme | Nonlinear mixed-effects models | >= 3.1 |
| cmdstanr | Stan interface for Bayesian models | >= 0.6 |
| Stan | HMC sampler with ODE solvers | >= 2.33 |
| posterior | Posterior summary and diagnostics | >= 1.5 |
| bayesplot | MCMC visualisation | >= 1.10 |
| loo | Leave-one-out cross-validation | >= 2.6 |
| openxlsx | Excel I/O | >= 4.2 |
| patchwork | Plot composition | >= 1.2 |
| here | Project-relative paths | >= 1.0 |
| yaml | Parameter files | >= 2.3 |
| testthat | Function tests | >= 3.0 |

The environment is described in `config/environment.yml`. Settings and constants are in `config/params/`.

## How to Run

Run from the repository root.

1. **Generate simulated data** (skip if you have real data):
   ```bash
   Rscript workflow/99_scripts/90_simulate_data.R
   ```

2. **Render the notebooks** in order:
   ```bash
   for f in workflow/98_notebooks/0[1-6]_*.qmd; do quarto render "$f"; done
   ```

## Notes

- To use real data, place the Excel files (same column structure) in `data/00_rawdata/`, then set
  `s1.input_dir` in `config/params/01_data_preparation.yml` to that folder and `paths.results` in
  `config/params/00_common.yml` to a folder that is not committed.
- Stan models may take 10-60 minutes to sample depending on hardware and
  the number of animals/time points.
- For initial development, reduce `iter_sampling` and `chains` in `config/params/05_bayesian_estimation.yml`
  and `06_complex_models.yml`.
