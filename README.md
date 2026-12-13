# Sepsis Disease Curves Mathematical Modeling

**Date of origin:** 2026-02-22 · **Author:** Claude (Opus 4.6) · **Reviewer:** André S. Barros
**Restructured:** 2026-12-13 — reorganised into the `config/`, `workflow/`, `data/`, `results/` and `llm/` layout.

Develops mathematical models to characterize disease trajectories in a murine sepsis model, distinguish survivor from non-survivor dynamics, and build a Bayesian predictive framework for outcome classification.

**Tech stack (as actually implemented):** R, Quarto (`.qmd`), `tidyverse`, `deSolve`, `nlme`, `cmdstanr`/Stan, `bayesplot`, `loo`. See `workflow/WORKFLOW.md` for the full technical spec — that file has been accurate since the project's original build and is the source of truth for how this pipeline runs.

## Directory Structure

```
DiseaseCurves/
├── AGENTS.md, CLAUDE.md          # one-line pointers to llm/A0_Context.md for AI assistants
├── config/                       # environment.yml and params/*.yml (every setting and constant)
├── data/                         # not committed; folders are created when the code first runs
│   ├── 00_rawdata/               # real data, read-only
│   ├── 90_simulated/             # simulated data for development
│   └── 01_data_preparation/ …    # intermediate outputs, one folder per step
├── llm/                          # plan, inbox and log for AI-assisted work
│   ├── A0_Context.md             # start here: project, rules, document map
│   ├── A1_Plan/                  # A1a plan and decisions, A1b inbox (questions), A1c backlog
│   ├── A3_Logs.md                # session log, append-only
│   ├── A4_Guides/                # coding rules (A4a), notebooks (A4b), reviews (A4d)
│   ├── Z_Notes/                  # working notes, e.g. the migration plan and the original prompt
│   └── Logic.md                  # description of this llm/ structure
├── results/simulated/            # end-point results from simulated data (committed)
└── workflow/                     # code only
    ├── 05_bayesian_estimation/stan/   # Stan model source (.stan)
    ├── 97_functions/R/, tests/        # functions and their tests
    ├── 98_notebooks/                  # Quarto notebooks
    ├── 99_scripts/                    # thin command-line runners
    └── WORKFLOW.md, WorkflowSummary.md
```

## Notebooks & Code Catalog

*   **`workflow/98_notebooks/01_data_preparation.qmd`**: cleans and validates the vital-parameter and terminal-measurement spreadsheets.
*   **`workflow/98_notebooks/02_exploratory_analysis.qmd`**: cohort-level trajectories, rates of change and terminal measurements.
*   **`workflow/98_notebooks/03_phenomenological_models.qmd`**: nonlinear mixed-effects curves (`nlme`) for temperature, weight and glucose.
*   **`workflow/98_notebooks/04_ode_models.qmd`**: deterministic ODE with a latent disease severity (`deSolve`).
*   **`workflow/98_notebooks/05_bayesian_estimation.qmd`**: Bayesian fit of that ODE (Stan/`cmdstanr`).
*   **`workflow/98_notebooks/06_complex_models.qmd`**: full pathogen-immune mechanistic model, fitted with Stan.
*   **`workflow/98_notebooks/00_template.qmd`**: starting point for new notebooks.
*   **`workflow/97_functions/R/`**: one function file per step (`00_utils.R`, `01`–`06`, `90_simulate.R`). Tests: `Rscript workflow/97_functions/tests/run_tests.R`.
*   **`workflow/99_scripts/90_simulate_data.R`**: writes the simulated data.
*   **`workflow/05_bayesian_estimation/stan/*.stan`**: `ode_sepsis.stan`, `full_sepsis.stan`.

## Repo Summaries

Detailed descriptions of individual folders, input/output data rules, analysis decisions, and results are located in their respective catalogs:

*   [Workflow Summary](./workflow/WorkflowSummary.md) — condensed, links to [`workflow/WORKFLOW.md`](./workflow/WORKFLOW.md) for full detail
*   [Data Summary](./data/DataSummary.md)
*   [Results Summary](./results/ResultsSummary.md)

## Requirements

The conda environment is described in [`config/environment.yml`](./config/environment.yml); Quarto is installed outside it. Run from the repository root; paths are resolved with `here::here()` (the empty `.here` file marks the project root).

## AI-assisted work

The project is built with an AI assistant under André's review. The assistant writes code and documents but never runs analyses, renders notebooks or fits models. Start with [`llm/A0_Context.md`](./llm/A0_Context.md); open questions are in [`llm/A1_Plan/A1b_Inbox.md`](./llm/A1_Plan/A1b_Inbox.md).

## Status

**Work in progress.** The pipeline is specified and written, but has **not yet been run end to end**: no notebook has been rendered, and the full model's default forward simulation gives implausible values (`Q16` in `llm/A1_Plan/A1b_Inbox.md`). The repository contains no experimental data: development uses simulated data from `workflow/99_scripts/90_simulate_data.R`, and real data would replace it later. The Stan models have been syntax-checked but not fitted.

## License

MIT — see [`LICENSE`](./LICENSE).
