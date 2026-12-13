# Logs - DiseaseCurves

> One entry per session, append-only. Template in `A0_Context.md`.

## 2026-12-13 - Set up `llm/`
- **Type:** code
- **LLM:** Claude Sonnet 5.5
- **Link:** https://claude.ai/code/session_013ZY5zVdm7eUM78a7o3LjjP
- **Request:** implement the structure described in `llm/Logic.md`.
- **Changes:** created `A0_Context.md`, `A1_Plan/` (plan, inbox, backlog), `A3_Logs.md`, `A4_Guides/` (A4a, A4b, A4d), `Z_Notes/`, `CLAUDE.md`, `AGENTS.md`; `Logic.md` `.llm/` → `llm/` and new §12. No code changed. André chose: OMM12-style code rules with migration later, steps `draft`, pointer files only, personal local project. Decisions `D1`-`D9` proposed; `Q1`-`Q10` opened.
- **Commit:** the commit that adds this entry
- **Next:** answer `Q1`-`Q5`, then review the plan.

## 2026-12-13 - Ignore data files
- **Type:** code
- **LLM:** Claude Sonnet 5.5
- **Link:** https://claude.ai/code/session_013ZY5zVdm7eUM78a7o3LjjP
- **Request:** keep data files out of git.
- **Changes:** `.gitignore` now excludes `data/` except `DataSummary.md`; A4a updated. `Q9` data part solved; `Q9` reduced to whether `llm/` is committed.
- **Commit:** the commit that adds this entry
- **Next:** answer `Q1`-`Q5`.

## 2026-12-13 - Migration plan and its decisions
- **Type:** code
- **LLM:** Claude Sonnet 5.5 (plan written by an Opus agent)
- **Link:** https://claude.ai/code/session_013ZY5zVdm7eUM78a7o3LjjP
- **Request:** plan the migration to the A4a layout (`Q7`) and settle its open decisions.
- **Changes:** `Z_Notes/2026-12-13_migration_plan.md` created; decisions D1-D7 recorded in its §7; note added to `Q8`; `Q4` corrected; `Q11` opened. No code changed.
- **Commit:** the commit that adds this entry
- **Next:** start the plan at step 0, when André asks.

## 2026-12-13 - Q7 step 1: scaffold
- **Type:** code
- **LLM:** Claude Sonnet 5.5
- **Link:** https://claude.ai/code/session_013ZY5zVdm7eUM78a7o3LjjP
- **Request:** start the migration.
- **Changes:** added `config/environment.yml`, `config/params/00_common.yml`, `workflow/97_functions/` (`00_utils.R`, `run_tests.R`, tests); `.gitignore` rules for `scratch/`, rendered notebooks, Stan binaries and `results/`; `00_utils.R` stub in §3.3. Parse check and unit tests pass (`/opt/conda/envs/R`, testthat built under R 4.4.3 warning). No existing code changed. Tag `pre-migration` set before this step.
- **Commit:** the commit that adds this entry
- **Next:** migration step 2 (split model and plotting functions).

## 2026-12-13 - Q7 step 2: split model and plotting functions
- **Type:** code
- **LLM:** Claude Sonnet 5.5
- **Link:** https://claude.ai/code/session_013ZY5zVdm7eUM78a7o3LjjP
- **Request:** migration step 2.
- **Changes:** functions from `02_model_functions.R` and `03_plotting_utils.R` moved to `97_functions/R/` (`00`, `02`-`06`) with tests; both scripts deleted; plot functions take colour arguments; the six notebooks use the new setup block and colours from `config/params/00_common.yml`; §3.3 stubs updated. Unit tests pass, notebooks parse, and function bodies match `pre-migration` except the colour arguments. Notebooks not rendered. README and `WORKFLOW.md` still name the deleted scripts until step 12.
- **Commit:** the commit that adds this entry
- **Next:** migration step 3 (`00_template.qmd`).

## 2026-12-13 - Q7 step 3: notebook template
- **Type:** code
- **LLM:** Claude Sonnet 5.5
- **Link:** https://claude.ai/code/session_013ZY5zVdm7eUM78a7o3LjjP
- **Request:** migration step 3.
- **Changes:** added `workflow/98_notebooks/00_template.qmd` (A4b skeleton, same setup block as notebooks 01-06); §3.3 stub. Parses; not rendered. A4b still says the template is not written (left for André).
- **Commit:** the commit that adds this entry
- **Next:** migration step 4 (simulator).

## 2026-12-13 - Q7 step 4: simulator
- **Type:** code
- **LLM:** Claude Sonnet 5.5
- **Link:** https://claude.ai/code/session_013ZY5zVdm7eUM78a7o3LjjP
- **Request:** migration step 4.
- **Changes:** `00_generate_simulated_data.R` replaced by `97_functions/R/90_simulate.R`, `config/params/90_simulate.yml` and runner `99_scripts/90_simulate_data.R`; tests plus temporary `tests/legacy/legacy_90.R`. Seed-42 tables identical to the old code. Output folders unchanged, so `Q1` still applies. The `rstudioapi` fallback for finding the project root was dropped. The stop message in `01_data_preparation.R` still names the old script until step 5 removes that file.
- **Commit:** the commit that adds this entry
- **Next:** migration step 5 (data preparation).

## 2026-12-13 - Q7 step 5: data preparation (S1)
- **Type:** code
- **LLM:** Claude Sonnet 5.5
- **Link:** https://claude.ai/code/session_013ZY5zVdm7eUM78a7o3LjjP
- **Request:** migration step 5.
- **Changes:** added `97_functions/R/01_data_preparation.R`, `config/params/01_data_preparation.yml`, tests and temporary `legacy_01.R`; notebook 01 calls the functions; `01_data_preparation.R` script deleted. Added from the script (decision 1): typing of `animal_info` and a stop on a missing input file. CSV outputs identical to the old notebook code on a tiny and on the simulated input. Notebook parses; not rendered.
- **Commit:** the commit that adds this entry
- **Next:** migration step 6 (exploratory analysis).

## 2026-12-13 - Q7 steps 6-12: migration finished
- **Type:** code
- **LLM:** Claude Sonnet 5.5
- **Link:** https://claude.ai/code/session_013ZY5zVdm7eUM78a7o3LjjP
- **Request:** run all remaining migration steps; put open questions in the markdown files.
- **Changes:**
  - Steps 6-10: the inline code of notebooks 02-06 moved to `97_functions/R/`, constants to `config/params/02`-`06` yml. Temporary comparisons against the `pre-migration` code passed (data, parameters, fits, Stan data lists, plot layers).
  - The step 3 comparison used data built from the model forms, because the old notebook code itself fails on the simulated data (`Q12`).
  - Step 11: outputs under `data/`; `s1.input_dir` is `data/90_simulated`; the simulator has one output folder (the duplicate `_copy` workbooks are gone) and its runner refuses `data/00_rawdata`; temporary comparisons replaced by unit tests.
  - Step 12: README, `WORKFLOW.md`, the three summaries, A1a paths and the inbox updated.
  - Solved and removed: `Q1` (simulator no longer writes where real data go, step 11), `Q7` (migration, steps 1-12), `Q8` (layout per migration decisions D2/D3, step 11).
  - Opened: `Q12`-`Q15`.
  - Not done: no notebook rendered, no model fitted, Stan syntax not re-checked (CmdStan path not set; `.stan` files unchanged since `pre-migration`), runner script not executed, no `record_check()` calls added.
- **Commit:** `137b81b`, `cd64b91`, `f4a78f9`, `daeb7b0`, `fe29ed4`, `003669b` (steps 6-11); step 12 is the commit that adds this entry
- **Next:** André's answers in §3.1 (`Q12`, `Q2`, `Q4` block the most), then bug fixes.

## 2026-12-13 - Answers to the open questions
- **Type:** chat
- **LLM:** Claude Sonnet 5.5
- **Link:** https://claude.ai/code/session_013ZY5zVdm7eUM78a7o3LjjP
- **Request:** go through the open questions one by one.
- **Changes:** answers recorded in inbox §3.1; A1a decisions `D3`, `D8`, `D9` confirmed and `D10`-`D13` added as confirmed.
  - Solved and removed: `Q6` (keep mean log10 CFU and neutrophil % / 10, `D8`/`D9`), `Q9` (`llm/` stays in the repository), `Q15` (outdated lines in A4a and A4b updated with André's permission).
  - Still open, answered, not implemented: `Q2`-`Q5`, `Q10`-`Q14`.
- **Commit:** the commit that adds this entry
- **Next:** implement the answers.

## 2026-12-13 - Implementation of the answers
- **Type:** code
- **LLM:** Claude Sonnet 5.5
- **Link:** https://claude.ai/code/session_013ZY5zVdm7eUM78a7o3LjjP
- **Request:** implement the answers to the open questions.
- **Changes:** one commit per question.
  - `Q3`: `rep_columns()` selects every N_animals-th column (test on a 3 x 4 fake matrix); the non-survivor PPC plot now uses the non-survivor colour.
  - `Q2`: `ode_sepsis.stan` has `log_lik` per animal; notebook 05 saves the fit before the LOO.
  - `Q4`: R full model, parameter defaults, notebook 06 equations and `WORKFLOW.md` match `full_sepsis.stan` (`D10`); removed `h_T`, `h_W`, `h_G`, `g_T`, `k_T`, `phi`.
  - `Q5`: `full_sepsis.stan` compares terminal values at `sacrifice_time` (new data item); `terminal_observations()` supplies it.
  - `Q13`: one mask per vital in both Stan models and in the data builders.
  - `Q11`: `ode_residuals()` takes the group and starts from its defaults.
  - `Q14`: `build_population_predictions()` stops and names the vital.
  - `Q12`: non-survivor temperature has a logistic drop; `nlme` now converges on the simulated data. Glucose still falls back to per-group `nls` (as before).
  - `Q10`: deleted `simple_sepsis.stan` and `00_disease_curves_scratch.qmd` (in git history); comparison and prediction stay planned work (A1a S6).
  - Solved and removed: `Q2`, `Q3`, `Q4`, `Q5`, `Q10`, `Q11`, `Q12`, `Q13`, `Q14`. Opened: `Q16`, `Q17`.
  - Checks: unit tests pass; notebooks parse; the three remaining Stan files pass `check_syntax` (`cmdstanr`, path `/opt/conda/envs/R/bin/cmdstan`). Nothing rendered or sampled; the Stan changes for `Q2`, `Q5`, `Q13` are untested beyond syntax.
- **Commit:** `a6e03fe`, `3dbca25`, `c1210dd`, `2b8d9be`, `8092200`, `a434de0`, `84c34cd`, `475b442`; `Q10` and the inbox update are the commit that adds this entry
- **Next:** `Q16` and `Q17`; Stan priors as data (A4a).

## 2026-12-13 - Answers to Q16 and Q17
- **Type:** chat
- **LLM:** Claude Sonnet 5.5
- **Link:** https://claude.ai/code/session_013ZY5zVdm7eUM78a7o3LjjP
- **Request:** go through the open questions.
- **Changes:** `Q16`: bounded vitals chosen, recorded as A1a `D14`; the simple model has the same problem (non-survivors reach 82 °C and negative weight); stays open until built. `Q17` solved and removed: a missing baseline stops the data builder (current behaviour).
- **Commit:** the commit that adds this entry
- **Next:** propose equations and defaults for `D14`.

## 2026-12-13 - Bounded-vitals proposal
- **Type:** chat
- **LLM:** Claude Sonnet 5.5
- **Link:** https://claude.ai/code/session_013ZY5zVdm7eUM78a7o3LjjP
- **Request:** write the proposal for `Q16`.
- **Changes:** added `Z_Notes/2026-12-13_bounded_vitals_proposal.md`; A1a `D15` (proposed); `Q16` feedback line. Default values were only checked by forward simulation in a scratch script outside the repository; no code in the repository changed.
- **Commit:** the commit that adds this entry
- **Next:** André's answers to D-a to D-e.

## 2026-12-13 - Bounded-vitals decisions
- **Type:** chat
- **LLM:** Claude Sonnet 5.5
- **Link:** https://claude.ai/code/session_013ZY5zVdm7eUM78a7o3LjjP
- **Request:** go through D-a to D-e.
- **Changes:** all five accepted as recommended; A1a `D15` confirmed; proposal note marked accepted. `Q16` stays open until built.
- **Commit:** the commit that adds this entry
- **Next:** build S4 (R), S5 (Stan simple), S6 (R and Stan full); priors for the new Stan parameters are a proposal for André.

## 2026-12-13 - Open questions and issues written to the markdowns
- **Type:** chat
- **LLM:** Claude Sonnet 5.5
- **Link:** https://claude.ai/code/session_013ZY5zVdm7eUM78a7o3LjjP
- **Request:** put the open questions and issues of DiseaseCurves in the respective markdowns.
- **Changes:** inbox: opened `Q18` (priors for the new Stan parameters and for the move to `config/params`) and `Q19` (glucose `nlme` fallback); `Q16` was already open; Summary counts and step table updated. A1a: known limitations (nothing run, Stan changes syntax-checked only, stale notebook text, provisional defaults, survival as a threshold, comparison and prediction not built); planned work in S5 and S6.
- **Commit:** the commit that adds this entry
- **Next:** build the bounded vitals after André's go-ahead; answers to `Q16`, `Q18`, `Q19`.

## 2026-12-13 - Original prompt moved into Z_Notes
- **Type:** chat
- **LLM:** Claude Sonnet 5.5
- **Link:** https://claude.ai/code/session_013ZY5zVdm7eUM78a7o3LjjP
- **Request:** André asked why `docs/00_AI_Generated` still existed next to `llm/`; chose to move the file to `Z_Notes`.
- **Changes:** `git mv docs/00_AI_Generated/PromptSummary.md llm/Z_Notes/2026-02_original_prompt.md` (content unchanged, still never edited); empty `docs/` removed; references updated in README, A0 and A1a. The earlier migration plan note keeps the old path as a record.
- **Commit:** the commit that adds this entry
- **Next:** none

## 2026-12-13 - README updated to the new structure
- **Type:** chat
- **LLM:** Claude Sonnet 5.5
- **Link:** https://claude.ai/code/session_013ZY5zVdm7eUM78a7o3LjjP
- **Request:** update the README with the new structure; blank line before every bullet list; commits without the AI as author.
- **Changes:** README directory tree now shows the pointer files, the `llm/` contents and the workflow summaries; new "AI-assisted work" section; blank line added before the bullet list under "Repo Summaries"; "Restructured" date updated. From now on commits carry no `Co-Authored-By` trailer.
- **Commit:** the commit that adds this entry
- **Next:** none

## 2026-12-13 - Bounded vitals built (Q16, D15)
- **Type:** chat
- **LLM:** Claude Sonnet 5.5
- **Link:** https://claude.ai/code/session_013ZY5zVdm7eUM78a7o3LjjP
- **Request:** build the bounded vitals.
- **Changes:** S4 (R, `59506c0`): clearance ramp `c_S t/(t+t_c)`, vitals relax to targets `T0 + a_T S - b_T S^2`, `W0 - L_W S`, `G0 - L_G S`; renamed parameters and new defaults in `04_ode_models.yml`; sensitivity and fit lists now `r_S, K_S, c_S, a_T, L_W, L_G`; tests (hand-computed derivative, boundedness, group differences). S5 (`c417708`): `ode_sepsis.stan` with the same equations, `t_c` as data (`build_stan_data_simple(vitals, t_c)`), new parameters `log_a_T, log_b_T, log_k_W, log_L_W, log_k_G, log_L_G`, provisional priors centred on the defaults. S6 (`b2c9b43`): `full_sepsis_ode` and `full_sepsis.stan` with `x1`, `x2` (`rho` fixed at 1000, data), per-cell killing `alpha_P I P`, new parameters `H_T, k_W, L_W, k_G, L_G` (15 per group, was 14); `build_stan_data_full(..., rho)`. Notebooks 04-06, `WORKFLOW.md` and `WorkflowSummary.md` updated. Inbox: `Q16` solved and removed; `Q18` (priors) stays open.
- **Checks:** unit tests pass (all steps), purl+parse of all code and notebooks passes, both Stan files pass `check_syntax`. Forward simulation (scratch, no fitting) with the new defaults: simple survivor peaks at 39 °C and returns to 37 °C; simple non-survivor falls to about 32 °C, weight about 68 %, glucose about 29 mg/dL; full survivor clears slowly, full non-survivor reaches 7.8 log10 CFU, 32 °C, 65 %, 40 mg/dL. Nothing rendered, nothing sampled; the Stan models are syntax-checked only.
- **Commit:** the commit that adds this entry
- **Next:** André to review the provisional defaults and answer `Q18` (priors) and `Q19` (glucose fit).
