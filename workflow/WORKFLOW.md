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

### Step 1: Data Preparation (`01_data_preparation/`)

**Script:** `99_scripts/00_generate_simulated_data.R` (for development)
**Script:** `99_scripts/01_data_preparation.R`
**Notebook:** `98_notebooks/01_data_preparation.qmd`

- Read raw Excel files from `data/01_raw/`
- Validate and clean data (flag implausible values, handle missing data)
- Compute derived variables (change from baseline, rates of change)
- Produce master CSVs in `data/02_processed/`

**Input:** `data/01_raw/vital_parameters.xlsx`, `data/01_raw/terminal_measurements.xlsx`
**Output:** `data/02_processed/master_vitals.csv`, `data/02_processed/master_terminal.csv`

### Step 2: Exploratory Data Analysis (`02_exploratory_analysis/`)

**Notebook:** `98_notebooks/02_exploratory_analysis.qmd`

- Visualise individual trajectories (temperature, weight, glucose)
- Compare group means (survivor vs non-survivor) with confidence ribbons
- Examine rates of change as early-warning indicators
- Correlate vital parameters across time
- Explore terminal measurements (CFU, immune cells)
- Identify key dynamical features for model specification

**Output:** Plots and summary tables in `02_exploratory_analysis/`

### Step 3: Phenomenological Models (`03_phenomenological_models/`)

**Notebook:** `98_notebooks/03_phenomenological_models.qmd`
**Dependencies:** `99_scripts/02_model_functions.R`, `99_scripts/03_plotting_utils.R`

- Fit nonlinear mixed-effects models to each vital parameter
- Estimate group-level and individual-level curve parameters
- Model forms:
  - Temperature: double-exponential (acute fever + resolution/decline)
  - Weight: saturating loss with optional recovery
  - Glucose: exponential decline to plateau
- Extract parameter estimates to inform ODE model priors

**Output:** Fitted model objects, population-level predictions

### Step 4: ODE Mechanistic Models (`04_ode_models/`)

**Notebook:** `98_notebooks/04_ode_models.qmd`
**Dependencies:** `99_scripts/02_model_functions.R`

- Define coupled ODE system: latent severity driving all vital parameters
- Forward simulation with default parameters (qualitative validation)
- Parameter sensitivity analysis
- Least-squares optimisation as a quick parameter check
- Overlay model predictions on observed data

**Model (Simple):**

| Variable | Equation |
|----------|----------|
| Severity S(t) | dS/dt = r_S * S * (1 - S/K_S) - c_S * S |
| Temperature T(t) | dT/dt = alpha_T * (T0 - T) + beta_T * S |
| Weight W(t) | dW/dt = -gamma_W * S + delta_W * (W0 - W) * max(0, 1-S) |
| Glucose G(t) | dG/dt = -eta_G * S + kappa_G * (G0 - G) |

**Key differences between groups:**
- Survivors: lower K_S (severity ceiling), higher c_S (clearance), higher recovery rates
- Non-survivors: higher K_S, lower c_S, weaker recovery

**Output:** Optimised parameters, forward simulation data

### Step 5: Bayesian Parameter Estimation (`05_bayesian_estimation/`)

**Notebook:** `98_notebooks/05_bayesian_estimation.qmd`
**Stan models:** `05_bayesian_estimation/stan/simple_sepsis.stan`, `ode_sepsis.stan`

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

**Output:** Stan fit object, posterior draws, LOO results

### Step 6: Complex Mechanistic Model (`06_complex_models/`)

**Notebook:** `98_notebooks/06_complex_models.qmd`
**Stan model:** `05_bayesian_estimation/stan/full_sepsis.stan`

- Replace latent severity with explicit pathogen (P) and immune (I) dynamics
- Integrate terminal CFU and immune cell data
- Phase space analysis (pathogen-immune portraits)
- Bayesian estimation of the 14-parameter/group model
- Model comparison: simple vs full
- Outcome prediction framework

**Full Model:**

| Variable | Equation |
|----------|----------|
| Pathogen P(t) | dP/dt = r_P * P * (1 - P/K_P) - alpha_P * I * P / (P + h_P) |
| Immune I(t) | dI/dt = s_I + beta_I * P / (P + h_I) - d_I * I |
| Temperature T(t) | dT/dt = alpha_T * (T0 - T) + f_T * P / (P + h_T) |
| Weight W(t) | dW/dt = -gamma_W * P / (P + h_W) + delta_W * (W0 - W) * max(0, 1 - P/K_P) |
| Glucose G(t) | dG/dt = -eta_G * P / (P + h_G) + kappa_G * (G0 - G) |

**Output:** Full model fit, forward simulations, prediction functions

---

## Folder Structure

```
workflow/
|-- WORKFLOW.md                    # This file
|-- 01_data_preparation/           # Step 1 outputs
|-- 02_exploratory_analysis/       # Step 2 outputs (plots, summaries)
|-- 03_phenomenological_models/    # Step 3 outputs (fitted models)
|-- 04_ode_models/                 # Step 4 outputs (ODE simulations)
|-- 05_bayesian_estimation/        # Step 5 outputs (Stan fits, posteriors)
|   +-- stan/                      # Stan model source files
|       |-- simple_sepsis.stan     # Phenomenological Bayesian model
|       |-- ode_sepsis.stan        # Simple ODE Bayesian model
|       +-- full_sepsis.stan       # Full mechanistic Bayesian model
|-- 06_complex_models/             # Step 6 outputs
|-- 98_notebooks/                  # Quarto analysis notebooks
|   |-- 01_data_preparation.qmd
|   |-- 02_exploratory_analysis.qmd
|   |-- 03_phenomenological_models.qmd
|   |-- 04_ode_models.qmd
|   |-- 05_bayesian_estimation.qmd
|   +-- 06_complex_models.qmd
+-- 99_scripts/                    # Reusable R source scripts
    |-- 00_generate_simulated_data.R
    |-- 01_data_preparation.R
    |-- 02_model_functions.R
    +-- 03_plotting_utils.R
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

## How to Run

1. **Generate simulated data** (skip if you have real data):
   ```r
   source("workflow/99_scripts/00_generate_simulated_data.R")
   ```

2. **Prepare data:**
   ```r
   source("workflow/99_scripts/01_data_preparation.R")
   ```

3. **Render notebooks** in order:
   ```bash
   quarto render workflow/98_notebooks/01_data_preparation.qmd
   quarto render workflow/98_notebooks/02_exploratory_analysis.qmd
   quarto render workflow/98_notebooks/03_phenomenological_models.qmd
   quarto render workflow/98_notebooks/04_ode_models.qmd
   quarto render workflow/98_notebooks/05_bayesian_estimation.qmd
   quarto render workflow/98_notebooks/06_complex_models.qmd
   ```

   Or render all at once:
   ```bash
   for f in workflow/98_notebooks/*.qmd; do quarto render "$f"; done
   ```

## Notes

- The simulated data is designed to be replaced by real experimental data.
  Place your Excel files in `data/01_raw/` following the same column structure.
- Stan models may take 10-60 minutes to sample depending on hardware and
  the number of animals/time points.
- For initial development, reduce `iter_sampling` and `chains` in the Stan
  calls to speed up iteration.
