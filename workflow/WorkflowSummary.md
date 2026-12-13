# Workflow Summary: Disease Curves in Sepsis

*Functions are in `97_functions/R/`, settings in `config/params/`.*

*Condensed index. For full technical detail (equations, Stan technical notes, software versions, run instructions) see [`WORKFLOW.md`](./WORKFLOW.md) — that file is the detailed source of truth for the pipeline.*

## Workflow Step-by-Step (condensed)

| Step | Notebook | Tooling | Inputs | Outputs |
|---|---|---|---|---|
| 1. Data Preparation | `98_notebooks/01_data_preparation.qmd` | R, `tidyverse`, `openxlsx` | `data/90_simulated/*.xlsx` (real: `data/00_rawdata/`) | `data/01_data_preparation/*.csv` |
| 2. Exploratory Analysis | `98_notebooks/02_exploratory_analysis.qmd` | R, `ggplot2` | Step 1 outputs | Trajectory plots, survivor vs non-survivor summary tables |
| 3. Phenomenological Models | `98_notebooks/03_phenomenological_models.qmd` | R, `nlme` | `master_vitals.csv` | NLME fit objects, group/individual curve parameters (inform ODE priors) |
| 4. ODE Mechanistic Models | `98_notebooks/04_ode_models.qmd` | R, `deSolve` | `master_vitals.csv` | Forward-simulated severity trajectories, optimised parameters |
| 5. Bayesian Estimation | `98_notebooks/05_bayesian_estimation.qmd` | R, `cmdstanr`/Stan (`ode_sepsis.stan`) | `master_vitals.csv` | Stan fit (`.rds`), posterior draws, LOO-CV results |
| 6. Complex Mechanistic Model | `98_notebooks/06_complex_models.qmd` | R, `cmdstanr`/Stan (`full_sepsis.stan`) | `master_vitals.csv`, `master_terminal.csv` | Full 15-parameter/group fit, phase portraits, outcome-prediction framework |

Each step's context and modelling decisions (why double-exponential for temperature, why severity/pathogen/immune ODE structure, priors, missing-data handling) are documented in full in [`WORKFLOW.md`](./WORKFLOW.md) — not duplicated here to avoid the two files drifting apart again.
