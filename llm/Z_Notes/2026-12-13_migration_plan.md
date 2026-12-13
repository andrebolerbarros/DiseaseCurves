# Migration plan: 2026-02 code → A4a/A4b layout (Q7)

> 2026-12-13 · plan only, nothing moved · decisions in §7 answered 2026-12-13; not started. Written after reading every file under `workflow/`, the `llm/` documents, the human docs and `.gitignore`, and after checking the layout of `KXavier/03_ether/OMM12_Pangenomics`. Nothing was run.

## 0. Ground rules for whoever executes this

- Work on `main`. Make one commit per step, with the message `Q7.<n>: <what>`. Never push. To undo a step, run `git revert`.
- Before step 1, run `git tag pre-migration` (local tag only) so that every equivalence check has a fixed reference.
- **A move never changes behaviour.** Bug fixes (Q1-Q5), new checks and any extra "fail loudly" behaviour go in separate commits (§4).
- **Allowed checks** (A4a): `parse()` on `.R` files, `knitr::purl` + `parse()` on `.qmd` files, the Stan `check_syntax()`, and `run_tests.R`. Do not render notebooks, simulate data or fit models.
- **Which R to use:** `Rscript` is not on PATH on this server. `/opt/conda/envs/R/bin/Rscript` (R 4.4.2) has testthat, tidyverse, openxlsx, deSolve, nlme, cmdstanr, posterior, bayesplot, loo, patchwork, yaml and knitr, but **not `here`**. So function files and tests must never call `here::here()`. Only notebooks call it, and notebooks are only parsed. If a check cannot run, say so in the handback.

### How to show "behaviour unchanged" without running anything

| Kind of change | Evidence |
|---|---|
| File moved or renamed | `git show -M --stat HEAD` lists it as `R100` |
| Code block moved into a function | `git diff --color-moved=dimmed-zebra --color-moved-ws=allow-indentation-change HEAD~1`: the only lines that are not shown as moved are the function signature, the `return`, and literals replaced by `p$...` |
| Literal moved to YAML | **Characterisation test.** The old inline code is copied verbatim into `workflow/97_functions/tests/legacy/legacy_<step>.R`, with its literals intact. The test runs the old code and the new function (fed from the real `config/params/*.yml`) on a tiny hand-made input and checks that both give the same result (`expect_equal`). For random code, call `set.seed()` before each of the two calls. This shows that the code and the YAML values were both moved correctly. |
| Notebook now calls functions | purl + parse passes. `grep -nE '<- *function' workflow/98_notebooks/0[1-6]*.qmd` returns nothing. `grep -nE '"#[0-9A-Fa-f]{6}"\|02_processed\|01_raw\|99_scripts' <nb>` returns nothing once that notebook's step is done. |
| Optional, run by André | At `pre-migration` and again after step 11, André runs the deterministic part (the simulator, then notebooks 01-04) into `scratch/`. They then compare the CSVs with `md5sum` and the `.rds` files with `all.equal()`. Notebooks 05 and 06 cannot serve as a baseline, because 05 crashes at `fit$loo()` (Q2). |

## 1. Current tree (tracked code and docs; `data/` holds only `DataSummary.md`)

```
.gitignore .here AGENTS.md CLAUDE.md LICENSE README.md
data/DataSummary.md
docs/00_AI_Generated/PromptSummary.md          (never edit)
llm/…
results/ResultsSummary.md
workflow/
  WORKFLOW.md  WorkflowSummary.md
  05_bayesian_estimation/stan/{simple,ode,full}_sepsis.stan
  98_notebooks/00_disease_curves_scratch.qmd     (André's Python/scipy scratch, outside the pipeline)
  98_notebooks/01_data_preparation.qmd … 06_complex_models.qmd
  99_scripts/00_generate_simulated_data.R  01_data_preparation.R  02_model_functions.R  03_plotting_utils.R
Runtime outputs (none exist yet): data/01_raw, data/02_processed, data/03_simulated, workflow/0{1,3,4,5,6}_<step>/
```

## 2. Target tree

```
config/
  environment.yml                               NEW
  params/00_common.yml                          NEW  paths, outcome levels, colours, vital labels
  params/01_data_preparation.yml … 06_complex_models.yml   NEW, keys s1: … s6:
  params/90_simulate.yml                        NEW, key sim:
workflow/
  05_bayesian_estimation/stan/*.stan            unchanged (A4a keeps this location)
  97_functions/R/00_utils.R 01_… 06_….R 90_simulate.R      NEW
  97_functions/tests/run_tests.R test_00_utils.R test_0N_….R test_90_simulate.R  NEW
  97_functions/tests/legacy/                    temporary, deleted in step 11
  98_notebooks/00_template.qmd                  NEW
  98_notebooks/01_…06_….qmd                     setup chunk rewritten; they only call functions
  98_notebooks/00_disease_curves_scratch.qmd    unchanged (D6)
  99_scripts/90_simulate_data.R                 NEW thin runner (replaces 00_generate_simulated_data.R)
data/ (outputs after step 10, see D2): 00_rawdata/ (real data, read-only) · 90_simulated/ · 01_data_preparation/ · 03_… · 04_… · 05_… · 06_…
results/  simulated/: end-point figures/tables + checks.tsv (D3)
scratch/  gitignored
```

## 3. File-by-file mapping

### 3.1 Functions (`workflow/97_functions/R/`; files contain functions only, no `library()`, no top-level code)

| Target file | Functions (origin) |
|---|---|
| `00_utils.R` | `load_params`, `record_check`, `msg` (copied from OMM12 `00_utils.R` together with their tests) · `as_outcome(x, levels)` NEW, replaces the ~10 repeated `factor(outcome, levels = c("survivor","non-survivor"))` · `theme_sepsis` (03_plotting_utils.R) |
| `90_simulate.R` | `sim_temperature`, `sim_weight`, `sim_glucose`, `sim_cfu`, `sim_immune` (00_generate…R §2, moved verbatim, with literals → `p`) · `simulate_design(p)`, `simulate_vitals(design, p)`, `simulate_terminal(design, p)`, `write_simulated(x, p)` NEW wrappers around §1, §3 and §4 of that script. **Keep the order of RNG calls exactly** (the same `rowwise() %>% do()` loops), otherwise the seed-42 data change. Drop the `rstudioapi` fallback. |
| `01_data_preparation.R` | `read_raw_vitals(dir, p)` (with the script's file-exists `stop`) · `read_raw_terminal` · `clean_vitals` (typing + D1 flags) · `clean_animal_info` · `clean_terminal` · `derive_vitals` (change from baseline, rate) · `vitals_to_long` · `prep_summary` (counts of flagged and missing values). The source is notebook 01, plus whatever D1 below takes from `99_scripts/01_data_preparation.R`. |
| `02_exploratory_analysis.R` | `plot_trajectories`, `plot_vitals_panel` (03_plotting_utils.R; they gain a `colours`/`fills` argument instead of reading globals) · from nb 02: `summarise_by_group_time`, `rates_long`, `plot_rates`, `plot_temp_glucose`, `terminal_long_cfu`, `terminal_long_immune`, `plot_terminal` |
| `03_phenomenological_models.R` | `double_exp_curve`, `sigmoid_decline` (02_model_functions.R; unused, kept until Q10) · from nb 03: `fit_vital_nlme(data, spec)` (one function for the three tryCatch nlme→nls blocks, with formula, start values and control taken from `spec`) · `predict_curve` (nb 03, inline) · `build_population_predictions` · `plot_phenom_fit` |
| `04_ode_models.R` | `simple_sepsis_ode`, `solve_simple_ode` (02_model_functions.R) · `simple_ode_pars(p, group)` replaces `simple_ode_pars_survivor/nonsurvivor()` (values → YAML) · from nb 04: `run_sensitivity`, `vital_group_means`, `ode_residuals` (inline), `fit_ode_ls`, `plot_forward_sim`, `plot_ode_overlay` · `plot_ode_fit` (03_plotting_utils.R, unused) |
| `05_bayesian_estimation.R` | from nb 05: `build_obs_matrices(vitals)` (also used by 06, whose copy is deleted) · `build_stan_data_simple` · `rep_columns(rep_matrix, idx, n_animals, n_time)` (the Q3 code; moved as is, fixed in B1) · `posterior_group_comparison` · `pareto_k_counts` · `plot_ppc`, `plot_posteriors` (03_plotting_utils.R) |
| `06_complex_models.R` | `full_sepsis_ode`, `solve_full_ode` (02_model_functions.R) · `full_ode_pars(p, group)` replaces the two `full_ode_pars_*()` (values → YAML) · from nb 06: `terminal_observations(terminal, animals, p)` (D8/D9) · `build_stan_data_full` · `plot_full_forward_sim` · `plot_phase_portraits` · `predict_outcome` (inline placeholder, kept until Q10) |

Packages are attached in each notebook's setup chunk and in `run_tests.R` (the same list). Tests use tiny inputs (2 animals × 3 time points). An ODE right-hand side is tested at one state against a derivative computed by hand.

### 3.2 Hard-coded values → `config/params/`

| File (key) | Values (origin) |
|---|---|
| `00_common.yml` (`paths`, `outcome`, `plot`, `vitals`) | `paths.rawdata`, `paths.results`, `paths.checks_file` · outcome levels `survivor`/`non-survivor` · `#2166AC`/`#B2182B` colours, `#92C5DE`/`#F4A582` fills, `#333333` model line (03_plotting_utils.R, nb 01, nb 05) · column → label map `temperature_C: "Temperature (C)"`, etc. (script 01, nb 01, plotting utils) |
| `90_simulate.yml` (`sim`) | seed 42; 20 animals, 12 survivors; time points 0…168 h; death window 48-144 by 6; sexes; 5 cages × 4; body weight 25 ± 2 g; every `runif` range, shape constant, noise SD and bound in `sim_*` (temperature 37.0, 6-18, 1.0-2.5 …; weight clamp 60-105; glucose minimum 20); organs; CFU and immune ranges; output folder and file names. Write numbers as `1.0e+8`, not `1e8` (R `yaml` may read the latter as a string), and keep integers as integers where the old code used them. |
| `01_data_preparation.yml` (`s1`) | `input_dir`, workbook and sheet names · D1 ranges (temperature 25-42, weight 50-110, glucose 10-400) · `out_dir` and the 4 output file names |
| `02_exploratory_analysis.yml` (`s2`) | smoother methods (`loess`, `lm`); nothing else is hard-coded |
| `03_phenomenological_models.yml` (`s3`) | hours→days divisor 24 · per vital: start values (nlme and both nls fallbacks), `maxIter` 200, `pnlsTol` 0.01 · prediction grid 0:168 by 1 · `out_dir` and file names |
| `04_ode_models.yml` (`s4`) | default ODE parameters for both groups (02_model_functions.R) · S0 = 0.01 · grid 0-168 by 0.5 · sensitivity parameters and multipliers 0.5-2 · D5 residual scales 2/5/20 · optim init (currently a literal copy of the defaults: take it from the defaults instead) · Nelder-Mead, `maxit` 5000, failure penalty 1e10 · `out_dir` |
| `05_bayesian_estimation.yml` (`s5`) | Stan file path · seed 42, 4 chains, 4 parallel chains, 500 warmup, 1000 sampling, `adapt_delta` 0.9, `max_treedepth` 12, refresh 100 · reported parameters · bayesplot scheme `viridisC` · Pareto-k cut-offs 0.5/0.7 · `out_dir` |
| `06_complex_models.yml` (`s6`) | default full-ODE parameters for both groups · P0 1e3, I0 0.5 · grid · D8 (mean of `cfu_*` columns) and D9 (`neutrophils_pct`, divisor 10) · sampler 300/500, `adapt_delta` 0.85, treedepth 10, refresh 50 · `prior_survival` 0.5 · `out_dir`, path to the simple-model LOO result |
| *Stan priors* | Stay in the `.stan` files for now. A4a asks for priors passed as data; do that as B5 (§4), after Q2/Q4 have changed the models. |

### 3.3 Other files

| File | Action |
|---|---|
| `99_scripts/00_generate_simulated_data.R` | Split into `90_simulate.R` + `90_simulate.yml` + `99_scripts/90_simulate_data.R` (about 8 lines: source, read params, simulate, write), then delete |
| `99_scripts/01_data_preparation.R` | Merge into `01_data_preparation.R` (D1), then delete. `master_combined.csv`, `data_summary.rds` and the `*_z` columns have no consumers (checked with grep) |
| `99_scripts/02_model_functions.R`, `03_plotting_utils.R` | Split per §3.1 (step 2), then delete |
| nb 01-06 | Setup chunk follows the template: `here::here()`, source every `97_functions/R/*.R`, `params <- load_params(...)`, `options(record_check.file = …)`. Code chunks become function calls. Text stays as it is (D5) |
| `00_template.qmd` | NEW, from the A4b skeleton, adapted from the OMM12 template, but using `here::here()` instead of `normalizePath("../..")` |
| `.gitignore` | Add `scratch/`, `workflow/98_notebooks/*.html`, and the compiled Stan binaries `workflow/05_bayesian_estimation/stan/*` with `!*.stan`. **On Linux, cmdstanr writes the executable with no extension, so the current `*.exe` rule does not catch it.** Add `results/*`, `!results/ResultsSummary.md`, `!results/simulated/` (D3) |
| `config/environment.yml` | R ≥ 4.2, quarto, tidyverse, openxlsx, here, deSolve, nlme, cmdstanr + cmdstan, posterior, bayesplot, loo, patchwork, knitr, yaml, testthat. Check whether `r-cmdstanr` is on conda-forge; if it is not, document the install from the Stan r-universe |

## 4. Ordered steps (one commit each)

| # | Commit | Checks (AI) | Done when |
|---|---|---|---|
| 0 | *(no commit)* `git tag pre-migration`; André optionally makes the baseline run (§0) | — | tag exists |
| 1 | Scaffold: `config/environment.yml`, `00_common.yml`, `00_utils.R`, `tests/run_tests.R`, `test_00_utils.R`, `.gitignore` additions | parse; run_tests | tests pass |
| 2 | Split `02_model_functions.R` and `03_plotting_utils.R` into `00_utils`, `02`, `03`, `04`, `05`, `06`; colours → `00_common.yml`; plot functions take colour arguments; **all six notebooks**: replace `source(99_scripts/…)` with the template setup and pass colours from `params`; delete both scripts | parse; purl+parse ×6; `--color-moved`; run_tests (one test per moved function) | no notebook sources `99_scripts` |
| 3 | `00_template.qmd` | purl+parse | — |
| 4 | Simulator → `90_simulate.R/.yml` + runner + `legacy/legacy_90.R` characterisation test (seed 42, 3 animals, comparing all three tables); delete old script. **Output folders are unchanged here** | parse; run_tests | identical tables |
| 5 | S1: functions + `s1` yml + tests + legacy test against notebook 01 code; rewrite nb 01; delete `99_scripts/01_data_preparation.R` (follows D1) | purl+parse; run_tests; grep | — |
| 6 | S2: nb 02 inline code → functions; `s2` yml | same | — |
| 7 | S3: three fit blocks → `fit_vital_nlme`; `predict_curve`; `s3` yml; legacy test on a synthetic 2-group data set where `nls` converges (compare coefficients) | same | — |
| 8 | S4: default parameters → YAML; `ode_residuals`, sensitivity, optim; legacy test: residual value and one `solve_simple_ode` trajectory are equal | same | — |
| 9 | S5: `build_obs_matrices`, `build_stan_data_simple`, `rep_columns` (still buggy), sampler settings → YAML; legacy test checks that the Stan data list is identical | same + Stan `check_syntax` (Stan files are unchanged) | — |
| 10 | S6: full-ODE defaults → YAML; `terminal_observations`, `build_stan_data_full` reuse `build_obs_matrices`; legacy test checks that the Stan data list is identical | same | — |
| 11 | **Output locations (Q8 + Q1):** change only the `out_dir`/`input_dir` values in YAML per D2; the simulator stops writing to the real-data folder; S1 reads `s1.input_dir`; delete `tests/legacy/` | run_tests; `grep -rn "02_processed\|01_raw\|03_simulated\|workflow\", \"0" workflow config` returns nothing | André's comparison run (optional) passes, apart from the folder names |
| 12 | Documents (§5) and the inbox/log | — | — |

Each step leaves every notebook parseable. Steps 5-10 may each also add `record_check()` calls, but only with `on_fail = "warn"` and only where the code already prints a check (flagged and missing counts, observed cells). Turning a check into a hard stop is a behaviour change and goes in its own commit later.

## 5. Q1-Q5 relative to the moves

Fix them **after** step 11, one commit each (`B<n>`). Each fix changes behaviour and would spoil the equivalence evidence, and Q2 and Q4 need a decision from André. Q1 is the exception: it is a path problem and is done inside step 11.

| Order | Q | Verified? | Fix (location after migration) |
|---|---|---|---|
| step 11 | Q1 | **Confirmed.** The simulator writes `data/01_raw/*.xlsx` with `overwrite = TRUE` | `sim.out_dir` ≠ `s1.input_dir`; the runner refuses to write into `paths.rawdata` |
| B1 | Q3 | **Confirmed.** CmdStan/cmdstanr order the columns column-major, so `temp_rep[1,1], temp_rep[2,1], …` and `((idx-1)*N_time+1):(idx*N_time)` mix animals | `rep_columns` → `seq(idx, by = n_animals, length.out = n_time)`, with a test on a 3×4 fake matrix |
| B2 | Q2 | **Confirmed.** `ode_sepsis.stan` has no `log_lik`; `fit$loo()` defaults to `log_lik` and errors; the save chunk comes after it; nb 06 `readRDS`s `loo_result.rds` (and then never uses it) | after André chooses the left-out unit: add `log_lik` to the generated quantities; put the save of the fit before the LOO |
| B3 | Q5 | **Confirmed.** `pred_pathogen`/`pred_immune` use `sol[N_time-1]` (168 h) for every animal. Simulated death times run from 48 to 144 h in steps of 6, so they often fall between observation times | pass `sacrifice_hour` (already in `master_terminal.csv`) as data, and solve with `ts` = the sorted union of observation times and that animal's sacrifice time |
| B4 | Q4 | **Partly wrong.** Stan does reuse `h_P` for T, W and G. But `WORKFLOW.md` and nb 06 have **no** immune-fever term and no `phi` either, so on those two points Stan matches the docs and only the R `full_sepsis_ode` has them. In addition, Stan clamps `fmax(0, W0 - W)` where R and `WORKFLOW.md` do not, and the doc's "14 parameters/group" matches Stan, not R (20 kinetic + 3 baselines). Three versions exist, not two | after André picks the model: align R, Stan and `WORKFLOW.md` |
| B5 | — | — | Stan priors as data (A4a) from `s5`/`s6` yml; `check_syntax` |

Not in Q1-Q5, found while reading (open them as new `Q` entries, do not fix during the migration):
- (a) nb 04 `ode_residuals` uses the **survivor** parameters as the template for both groups, so the non-survivor fit keeps the survivor values of `alpha_T`, `delta_W` and `kappa_G`.
- (b) nb 01 and the script write different `master_vitals.csv` files: the script has z-scores and gives missing values the flag `NA` (the notebook gives `FALSE`), and only the script fixes the types of `animal_info`. "How to Run" runs the script and then the notebook, so the notebook's version is the one that survives.
- (c) nb 03 `predict_curve` errors are silently turned into `NA`, which breaks the "fail loudly" rule.
- (d) The scratch notebook was written by André, not by AI; the README calls it PyMC, but it uses scipy/sympy.

## 6. Documents to update (step 12)

- `README.md`: tree, catalog, Requirements (environment.yml), Status (the paragraph about `simple_sepsis.stan` can stay).
- `workflow/WORKFLOW.md`: per-step Script, Notebook and Dependencies lines; output folders; Folder Structure; How to Run (`Rscript workflow/99_scripts/90_simulate_data.R`, no S1 script); the note "place Excel files in data/01_raw/".
- `workflow/WorkflowSummary.md` and `data/DataSummary.md`: folders and inputs/outputs. `results/ResultsSummary.md`: after D3.
- `llm/A1_Plan/A1a_Plan.md`: §1 Datasets path; the Inputs, Outputs and Files of every step's B section; §5 Software. This is an implementation change only, so steps stay `draft`.
- `llm/A1_Plan/A1b_Inbox.md`: resolve Q7, Q1 and Q8; add the new Qs (a)-(d); in §3.3, replace the 4 script stubs with stubs for the 7 function files and the runner (`not yet reviewed`); update the Summary. Append an entry to `llm/A3_Logs.md`.
- `A4a`/`A4b` say the 2026-02 code "does not follow them yet (Q7)". Those files belong to André, so propose the edit and let André make it. Never touch `docs/00_AI_Generated/PromptSummary.md`.

## 7. Decisions (André, 2026-12-13)

- **D1 — S1 version:** notebook 01's behaviour, plus the script's typing of `animal_info` and its `stop()` on a missing input file. No z-scores, `master_combined.csv` or `data_summary.rds`.
- **D2 — Data folders:** real data in `data/00_rawdata/` (read-only), simulated in `data/90_simulated/`, intermediates in `data/0N_<step>/`. `workflow/` holds code only.
- **D3 — `results/`:** only results from simulated data are committed. Implementation (chosen by the AI): `results/simulated/` is tracked; everything else in `results/` is ignored except `ResultsSummary.md`. The output folder is set in `config/params/`, so it must be changed when real data are used.
- **D4 — Simulator:** all settings go to `config/params/90_simulate.yml`.
- **D5 — Notebook text:** code and setup only; text is rewritten later, after notebooks have run.
- **D6 — Scratch notebook and `simple_sepsis.stan`:** left in place until `Q10`.
- **D7 — Bug order:** after the migration (§5); `Q1` within step 11.

## 8. Risks

| Risk | Mitigation |
|---|---|
| The order of RNG calls changes the seed-42 data | Move the code verbatim; seeded characterisation test (step 4) |
| A value is copied wrongly into YAML, or YAML parses it with the wrong type (`1e8` read as a string; integer vs double) | The legacy test feeds the real YAML; `load_params` + `is.numeric` checks; use `expect_equal` instead of `identical` where only the type differs |
| Two function files define the same name (all files are sourced together) | `run_tests.R` fails on duplicate top-level names |
| Function files depend on the tidyverse being attached | `run_tests.R` attaches the same packages as the notebooks |
| `here` is missing in the only usable R env | Function files and tests do not call `here`; notebooks are only parsed |
| A compiled Stan binary gets committed | `.gitignore` rule in step 1 |
| No end-to-end evidence (nothing has ever run) | André's optional comparison run of the simulator and notebooks 01-04; 05/06 are covered only by the Stan-data equivalence until B2 |
