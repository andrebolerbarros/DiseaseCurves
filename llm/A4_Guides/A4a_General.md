# General rules - DiseaseCurves

For every AI session that writes code. Notebook rules: A4b.

## Target layout

These rules apply to new and changed code. The code from 2026-02 does not follow them yet (`Q7` in the inbox); do not migrate it unless a step or request asks for it.

- **Language:** R (Quarto/knitr); Stan through `cmdstanr`.
- **One step = its own files:** notebook `workflow/98_notebooks/NN_<step>.qmd`, function file `workflow/97_functions/R/NN_<step>.R`, test file `workflow/97_functions/tests/test_NN_<step>.R`, parameters `config/params/NN_<step>.yml` (top-level key `s<n>:`). `00_utils.R` and `config/params/00_common.yml` hold shared items only.
- **Stan models:** `workflow/05_bayesian_estimation/stan/` (current location).
- **No hard-coded values:** thresholds, priors passed as data, paths and settings come from `config/params/`. Paths resolve with `here::here()`.
- **Install, don't re-implement:** use a maintained package; record it in `config/environment.yml` and say so in the handback.
- **Fail loudly:** never silently drop animals, time points or records; validate inputs and stop with a clear message.
- **Tests:** every function has a unit test on tiny hand-made inputs, covering each branch and each failure.
- **Data:** `data/00_rawdata/` is read-only; each stage writes to `data/0X_<stage>/`; end-point plots, tables and reports → `results/`; throwaway work → `scratch/` (add it to `.gitignore` when first used). Data files are never committed (`.gitignore` excludes `data/` except `DataSummary.md`).

## Allowed checks (the AI never runs analyses)

- R syntax: `Rscript -e 'invisible(parse("<file>.R"))'`
- Notebook syntax without running it: `Rscript -e 'f <- knitr::purl("<nb>.qmd", output = tempfile(), quiet = TRUE); invisible(parse(f))'`
- Stan syntax without compiling: `Rscript -e 'cmdstanr::cmdstan_model("<m>.stan", compile = FALSE)$check_syntax()'`
- `Rscript workflow/97_functions/tests/run_tests.R` (once it exists)

If a check cannot run (e.g. `Rscript` not on PATH), say so in the handback.

## Handback (≤300 words)

Every file produced, checks run with pass/fail, open questions. No pasted code.
