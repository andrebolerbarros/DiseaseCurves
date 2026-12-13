# Plan - DiseaseCurves

> Reconstructed on 2026-12-13 from `workflow/WORKFLOW.md`, the original prompt (`llm/Z_Notes/2026-02_original_prompt.md`) and the code. It records what exists; André has not reviewed it. All steps are `draft` and all decisions `proposed`. Where the code and the intent differ, the inbox has a `Q`.

## 1. Context

Disease curves for a murine sepsis model (CLP): find dynamics that separate animals that die from animals that survive, using vital parameters first (temperature, weight, glucose), then pathogen load (CFU per organ) and immune cell percentages. Parameters are estimated in a Bayesian framework, ideally usable for prediction.

### Datasets

No experimental data yet. `workflow/99_scripts/90_simulate_data.R` creates 20 animals (12 survivors, 8 non-survivors), time points 0, 6, 12, 24, 48, 72, 96, 120, 168 h.

| File (`data/90_simulated/`; real data: `data/00_rawdata/`) | Content |
|---|---|
| `vital_parameters.xlsx` | sheets `animal_info`, `vital_parameters` (longitudinal) |
| `terminal_measurements.xlsx` | CFU in 5 organs and 4 immune populations, one row per animal at sacrifice |

Replication unit: the animal. Cage (4 per cage) is recorded but not modelled.

## 2. General strategy

### A - Logic

Increasing complexity: descriptive analysis → empirical curves → ODE with a latent severity S(t) driving the three vitals → Bayesian fit of that ODE → explicit pathogen/immune ODE using the terminal data.

### B - Decision rules

- Sampler accepted when R-hat < 1.01 and no divergent transitions (`proposed`, from `results/ResultsSummary.md`).
- Missing: a rule for preferring the full model over the simple one, and for judging outcome prediction.

### C - Constraints

R and `.qmd` preferred (original prompt); runs locally; Stan sampling 10-60 min per model (estimate from `WORKFLOW.md`, never run).

### D - Optimizations

None decided.

## 3. Step-wise strategy

### S1 - Data preparation

#### A - Logic

- **Aim:** validated, analysis-ready tables of vitals and terminal measurements.
- **Approach:** read the Excel sheets, flag implausible values, compute change from baseline and rates of change.
- **Depends on:** —
- **Decisions:**
  - `D1` (2026-12-13, proposed): plausible ranges are temperature 25-42 °C, weight 50-110 %, glucose 10-400 mg/dL; values outside are flagged, not removed.
  - `D2` (2026-12-13, proposed): development uses simulated data (seed 42) until real data exist.

#### B - Implementation

- **Workflow:** simulate (development only) → read → type and flag → derive → save.
- **Inputs:** `data/90_simulated/*.xlsx` (`s1.input_dir`)
- **Outputs:** `data/01_data_preparation/{master_vitals,master_vitals_long,master_terminal,animal_info}.csv`; the simulator writes `data/90_simulated/`.
- **Files:** `98_notebooks/01_data_preparation.qmd`, `97_functions/R/{01_data_preparation,90_simulate}.R`, `99_scripts/90_simulate_data.R`, `config/params/{01_data_preparation,90_simulate}.yml`
- **Done when:** notebook renders and the four tables exist.

### S2 - Exploratory analysis

#### A - Logic

- **Aim:** see which features of the trajectories separate the outcomes, to guide model form.
- **Approach:** individual trajectories, group summaries per time point, rates of change, temperature-glucose correlation, terminal CFU and immune boxplots.
- **Depends on:** S1
- **Decisions:** —

#### B - Implementation

- **Inputs:** `data/01_data_preparation/*.csv`
- **Outputs:** figures and tables inside the rendered report only
- **Files:** `98_notebooks/02_exploratory_analysis.qmd`, `97_functions/R/02_exploratory_analysis.R`, `config/params/02_exploratory_analysis.yml`
- **Done when:** notebook renders. Its "Key observations" text is fixed in advance and must be checked against the figures.

### S3 - Phenomenological models

#### A - Logic

- **Aim:** empirical curve per vital parameter and group; inform ODE priors.
- **Approach:** nonlinear mixed-effects (`nlme`), per-group `nls` if `nlme` fails.
- **Depends on:** S1
- **Decisions:**
  - `D3` (2026-12-13, confirmed): temperature `baseline + A·exp(-αt)·(1 - exp(-γt))`; weight and glucose saturating exponential `y0 - Δ·(1 - exp(-kt))`, t in days. Non-survivor temperature gets an added delayed hypothermia term (smooth drop, logistic in time; not built yet, `Q12`).

#### B - Implementation

- **Inputs:** `data/01_data_preparation/master_vitals.csv`
- **Outputs:** `data/03_phenomenological_models/{temp,weight,glucose}_model.rds`, `population_predictions.csv`
- **Files:** `98_notebooks/03_phenomenological_models.qmd`, `97_functions/R/03_phenomenological_models.R`, `config/params/03_phenomenological_models.yml`
- **Done when:** notebook renders and all three parameters have a converged fit.

### S4 - ODE model (latent severity)

#### A - Logic

- **Aim:** one mechanism coupling the three vitals.
- **Approach:** forward simulation, one-at-a-time sensitivity, least-squares fit to group means.
- **Depends on:** S1
- **Decisions:**
  - `D4` (2026-12-13, proposed; equations amended by `D15`): `dS/dt = r_S·S·(1 - S/K_S) - c_S·t/(t + t_c)·S`; T, W, G relax towards targets set by S (equations in `WORKFLOW.md`, step 4).
  - `D5` (2026-12-13, proposed): least-squares residuals scaled by 2 °C, 5 % and 20 mg/dL; initial S = 0.01.
  - `D14` (2026-12-13, confirmed, S4 and S6): the vitals are bounded: each relaxes towards a target set by the disease driver (severity in S4, pathogen in S6), so temperature can fall below baseline and weight and glucose cannot go negative. Equations and default values not decided yet (`Q16`); changing them sends S4-S6 back through the migration checks.
  - `D15` (2026-12-13, confirmed, S4 and S6): bounded vitals as in `Z_Notes/2026-12-13_bounded_vitals_proposal.md`: simple-model clearance ramps with time (`t_c` fixed at 48 h, set in config, passed to Stan as data); full-model killing per cell (`alpha_P I P`), so `h_P` no longer appears in killing (amends `D10`); hypothermia through a second saturation with `rho` fixed at 1000; default values provisional. Built 2026-12-13 (commits `59506c0` S4 R, `c417708` S5 Stan, `b2c9b43` S6 R and Stan); the Stan priors for the new parameters are provisional (`Q18`).

#### B - Implementation

- **Inputs:** `data/01_data_preparation/master_vitals.csv`
- **Outputs:** `data/04_ode_models/{ode_optim_results,forward_simulation}.rds`
- **Files:** `98_notebooks/04_ode_models.qmd`, `97_functions/R/04_ode_models.R`, `config/params/04_ode_models.yml`
- **Done when:** notebook renders and both group optimisations converge.

### S5 - Bayesian estimation

#### A - Logic

- **Aim:** posteriors of the ODE parameters per outcome group; posterior predictive checks.
- **Approach:** Stan HMC with the ODE solved inside the model.
- **Depends on:** S1, S4
- **Decisions:**
  - `D6` (2026-12-13, proposed): group-level parameters on the log scale, no animal-level effects; priors as written in `ode_sepsis.stan`.
  - `D7` (2026-12-13, proposed): time points after death are masked.
  - `D11` (2026-12-13, confirmed): leave-one-out model comparison leaves out one animal.
  - `D13` (2026-12-13, confirmed): each vital has its own observation mask (also applies to S6).

#### B - Implementation

- **Inputs:** `data/01_data_preparation/{master_vitals,animal_info}.csv`
- **Outputs:** `data/05_bayesian_estimation/{ode_stan_fit,stan_data,loo_result}.rds`
- **Technical choices:** `cmdstanr`; 4 chains, 500 warmup, 1000 sampling, `adapt_delta` 0.9, seed 42. Planned: priors as data from `config/params` (A4a; `Q18`).
- **Files:** `98_notebooks/05_bayesian_estimation.qmd`, `97_functions/R/05_bayesian_estimation.R`, `config/params/05_bayesian_estimation.yml`, `05_bayesian_estimation/stan/ode_sepsis.stan`
- **Done when:** decision rule in §2 B is met.

### S6 - Full mechanistic model

#### A - Logic

- **Aim:** replace latent severity with pathogen and immune dynamics; compare with S5; predict outcome from a partial trajectory.
- **Approach:** 5-state ODE, forward simulation, phase portraits, Stan fit with terminal CFU and immune data.
- **Depends on:** S5
- **Decisions:**
  - `D8` (2026-12-13, confirmed): pathogen observation = mean log10 CFU across organs.
  - `D9` (2026-12-13, confirmed): immune observation = neutrophil % / 10.
  - `D10` (2026-12-13, confirmed): the intended full model is the one in `full_sepsis.stan` (shared half-saturation `h_P`, no immune effect on the vitals).
  - `D12` (2026-12-13, confirmed): terminal CFU and immune values are compared with the prediction at each animal's sacrifice time.

#### B - Implementation

- **Inputs:** `data/01_data_preparation/{master_vitals,master_terminal}.csv`, `data/05_bayesian_estimation/loo_result.rds`
- **Outputs:** `data/06_complex_models/{full_stan_fit,stan_data_full,full_forward_simulation}.rds`
- **Technical choices:** 4 chains, 300 warmup, 500 sampling, `adapt_delta` 0.85. Planned: bounded vitals and priors as data (`D15`, `Q16`, `Q18`).
- **Files:** `98_notebooks/06_complex_models.qmd`, `05_bayesian_estimation/stan/full_sepsis.stan`, `97_functions/R/06_complex_models.R`, `config/params/06_complex_models.yml`
- **Done when:** not defined. Model comparison and outcome prediction are planned but not built (`predict_outcome()` returns NA).

## 4. Known limitations

- Simulated data: any result only tests the code, not the biology.
- Immune cells and CFU are terminal only, so their dynamics are weakly constrained.
- Sacrifice time differs between outcomes, so terminal measurements are confounded with time.
- Nothing has been rendered or fitted. The Stan changes of 2026-12-13 (`log_lik`, sacrifice time, per-vital masks) are checked for syntax only.
- Notebook text (overview, equations, "Key observations", model-comparison remarks) predates the code changes and is rewritten after the notebooks have run (`D5` of the migration).
- Default ODE parameter values are provisional (tuned by forward simulation to look like the simulator, `D15`); they are not estimates.
- In the full model survival is a threshold effect: it depends on whether `alpha_P × I` exceeds `r_P` (`D15`); real data have to show where animals sit.
- Model comparison (simple vs full) and outcome prediction (`predict_outcome()`) are planned, not built.

## 5. Software

R ≥ 4.2; `tidyverse`, `openxlsx`, `here`, `deSolve`, `nlme`, `cmdstanr` + CmdStan, `posterior`, `bayesplot`, `loo`, `patchwork`, `knitr`, `yaml`, `testthat`; Quarto. Environment: `config/environment.yml`.
