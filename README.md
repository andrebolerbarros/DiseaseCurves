# Sepsis Disease Curves Mathematical Modeling

**Date of origin:** 2026-02-22 · **Author:** Claude (Opus 4.6) · **Reviewer:** André S. Barros
**Restructured:** 2026-08-18 — corrected to match the actual R/Stan codebase.

Develops mathematical models to characterize disease trajectories in a murine sepsis model, distinguish survivor from non-survivor dynamics, and build a Bayesian predictive framework for outcome classification.

**Tech stack (as actually implemented):** R, Quarto (`.qmd`), `tidyverse`, `deSolve`, `nlme`, `cmdstanr`/Stan, `bayesplot`, `loo`. See `workflow/WORKFLOW.md` for the full technical spec — that file has been accurate since the project's original build and is the source of truth for how this pipeline runs.

## Directory Structure

```
DiseaseCurves/
├── LICENSE
├── data/                         # Project datasets (subfolders are created when the scripts first run)
│   ├── 00_rawdata/               # Reserved for original instrument sheets / cohort trackers (not yet used)
│   ├── 01_raw/                   # Initial Excel vital/terminal sheets
│   ├── 02_processed/             # Cleaned master CSV data
│   └── 03_simulated/             # Prototyping simulated trajectories
├── docs/                         # Documentation and reports
│   └── 00_AI_Generated/          # the original prompt (PromptSummary.md)
├── results/                      # Saved analytical outputs
├── workflow/                     # Pipelines, scripts, and notebooks
│   ├── 01_data_preparation/ … 06_complex_models/   # Per-step output folders (populated on first run)
│   ├── 05_bayesian_estimation/stan/                # Stan model source (.stan)
│   ├── 98_notebooks/             # Quarto notebooks (01_data_preparation to 06_complex_models)
│   └── 99_scripts/               # Reusable R scripts (simulators, plotters)
```

## Notebooks & Scripts Catalog

*   **`workflow/98_notebooks/01_data_preparation.qmd`**: Cleans and validates raw vital-parameter and terminal-measurement spreadsheets (R, `tidyverse`/`openxlsx`).
*   **`workflow/98_notebooks/02_exploratory_analysis.qmd`**: Generates cohort-level trajectory visualisations and computes early-warning rate-of-change indicators.
*   **`workflow/98_notebooks/03_phenomenological_models.qmd`**: Fits nonlinear mixed-effects models (`nlme`) to establish empirical curves for temperature, weight, and glucose.
*   **`workflow/98_notebooks/04_ode_models.qmd`**: Simulates deterministic coupled ODE models mapping latent disease severity over time (`deSolve`).
*   **`workflow/98_notebooks/05_bayesian_estimation.qmd`**: Estimates Bayesian parameter posteriors of the ODE model via Stan/`cmdstanr` (Hamiltonian Monte Carlo).
*   **`workflow/98_notebooks/06_complex_models.qmd`**: Runs the full pathogen-vs-immune mechanistic model and fits it via Stan to forecast outcomes.
*   **`workflow/98_notebooks/00_disease_curves_scratch.qmd`**: Early exploratory scratchpad written in **Python/PyMC**; it is not part of the R/Stan pipeline above.
*   **`workflow/99_scripts/00_generate_simulated_data.R`**: Generates synthetic vital parameters and terminal assays for model development.
*   **`workflow/99_scripts/01_data_preparation.R`**: Command-line R pipeline for automated data validation and cleaning.
*   **`workflow/99_scripts/02_model_functions.R`**: Houses mathematical definitions of phenomenological equations and ODE systems.
*   **`workflow/99_scripts/03_plotting_utils.R`**: Standardised `ggplot2`-based plotting functions for trajectory overlays and ribbons.
*   **`workflow/05_bayesian_estimation/stan/*.stan`**: Three Stan models (`simple_sepsis.stan`, `ode_sepsis.stan`, `full_sepsis.stan`) of increasing mechanistic complexity.

## Repo Summaries

Detailed descriptions of individual folders, input/output data rules, analysis decisions, and results are located in their respective catalogs:
*   [Workflow Summary](./workflow/WorkflowSummary.md) — condensed, links to [`workflow/WORKFLOW.md`](./workflow/WORKFLOW.md) for full detail
*   [Data Summary](./data/DataSummary.md)
*   [Results Summary](./results/ResultsSummary.md)

## Requirements

R with `tidyverse`, `deSolve`, `nlme`, `cmdstanr` (+ a working CmdStan installation), `bayesplot` and `loo`; Quarto to render the notebooks. Package purposes and minimum versions are listed in [`workflow/WORKFLOW.md`](./workflow/WORKFLOW.md). Run notebooks from the repository root; paths are resolved with `here::here()` (the empty `.here` file marks the project root).

## Status

**Work in progress.** The pipeline is specified and written, but has **not yet been run end to end**. The repository contains no experimental data: development uses simulated data from `workflow/99_scripts/00_generate_simulated_data.R`, and real data would replace it later. The Stan models have been syntax-checked but not fitted.

The Stan model `simple_sepsis.stan` previously gave every animal the group-1 means; it now uses each animal's own outcome group (survivor / non-survivor). Because nothing has been fitted yet, the fix is untested beyond compiling.

## License

MIT — see [`LICENSE`](./LICENSE).
