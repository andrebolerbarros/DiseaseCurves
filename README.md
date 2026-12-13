# Sepsis Disease Curves Mathematical Modeling

**Date of origin:** 2026-02-22 · **Author:** Claude (Opus 4.6) · **Reviewer:** André S. Barros
**Restructured:** 2026-08-18 — corrected to match the actual R/Stan codebase.

Develops mathematical models to characterize disease trajectories in a murine sepsis model, distinguish survivor from non-survivor dynamics, and build a Bayesian predictive framework for outcome classification.

**Tech stack (as actually implemented):** R, Quarto (`.qmd`), `tidyverse`, `deSolve`, `nlme`, `cmdstanr`/Stan, `bayesplot`, `loo`. See `workflow/WORKFLOW.md` for the full technical spec — that file has been accurate since the project's original build and is the source of truth for how this pipeline runs.

## Directory Structure

```
DiseaseCurves/
├── config/                       # environment.yml and params/*.yml (every setting and constant)
├── data/                         # not committed; folders are created when the code first runs
│   ├── 00_rawdata/               # real data, read-only
│   ├── 90_simulated/             # simulated data for development
│   └── 01_data_preparation/ …    # intermediate outputs, one folder per step
├── docs/                         # the original prompt (00_AI_Generated/PromptSummary.md)
├── llm/                          # plan, inbox and log for AI-assisted work
├── results/simulated/            # end-point results from simulated data (committed)
└── workflow/                     # code only
    ├── 05_bayesian_estimation/stan/   # Stan model source (.stan)
    ├── 97_functions/R/, tests/        # functions and their tests
    ├── 98_notebooks/                  # Quarto notebooks
    └── 99_scripts/                    # thin command-line runners
```

## Notebooks & Code Catalog

*   **`workflow/98_notebooks/01_data_preparation.qmd`**: cleans and validates the vital-parameter and terminal-measurement spreadsheets.
*   **`workflow/98_notebooks/02_exploratory_analysis.qmd`**: cohort-level trajectories, rates of change and terminal measurements.
*   **`workflow/98_notebooks/03_phenomenological_models.qmd`**: nonlinear mixed-effects curves (`nlme`) for temperature, weight and glucose.
*   **`workflow/98_notebooks/04_ode_models.qmd`**: deterministic ODE with a latent disease severity (`deSolve`).
*   **`workflow/98_notebooks/05_bayesian_estimation.qmd`**: Bayesian fit of that ODE (Stan/`cmdstanr`).
*   **`workflow/98_notebooks/06_complex_models.qmd`**: full pathogen-immune mechanistic model, fitted with Stan.
*   **`workflow/98_notebooks/00_template.qmd`**: starting point for new notebooks.
*   **`workflow/98_notebooks/00_disease_curves_scratch.qmd`**: early Python scratchpad (`scipy`/`sympy`), not part of the R/Stan pipeline.
*   **`workflow/97_functions/R/`**: one function file per step (`00_utils.R`, `01`–`06`, `90_simulate.R`). Tests: `Rscript workflow/97_functions/tests/run_tests.R`.
*   **`workflow/99_scripts/90_simulate_data.R`**: writes the simulated data.
*   **`workflow/05_bayesian_estimation/stan/*.stan`**: `simple_sepsis.stan` (not used by any notebook), `ode_sepsis.stan`, `full_sepsis.stan`.

## Repo Summaries

Detailed descriptions of individual folders, input/output data rules, analysis decisions, and results are located in their respective catalogs:
*   [Workflow Summary](./workflow/WorkflowSummary.md) — condensed, links to [`workflow/WORKFLOW.md`](./workflow/WORKFLOW.md) for full detail
*   [Data Summary](./data/DataSummary.md)
*   [Results Summary](./results/ResultsSummary.md)

## Requirements

The conda environment is described in [`config/environment.yml`](./config/environment.yml); Quarto is installed outside it. Run from the repository root; paths are resolved with `here::here()` (the empty `.here` file marks the project root).

## Status

**Work in progress.** The pipeline is specified and written, but has **not yet been run end to end**: no notebook has been rendered, and on the current simulated data the temperature fit in notebook 03 fails (`Q12` in `llm/A1_Plan/A1b_Inbox.md`). The repository contains no experimental data: development uses simulated data from `workflow/99_scripts/90_simulate_data.R`, and real data would replace it later. The Stan models have been syntax-checked but not fitted.

The Stan model `simple_sepsis.stan` previously gave every animal the group-1 means; it now uses each animal's own outcome group (survivor / non-survivor). Because nothing has been fitted yet, the fix is untested beyond compiling.

## License

MIT — see [`LICENSE`](./LICENSE).
