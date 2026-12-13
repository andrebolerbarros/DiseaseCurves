# Notebook rules - DiseaseCurves

For any AI session building notebooks. Read with A4a. The 2026-02 notebooks predate these rules (`Q7`).

## 0. Notebook rules

- Quarto `.qmd` in `workflow/98_notebooks/`, one per step (`NN_<step>.qmd`), started from `00_template.qmd` once it exists; one engine per notebook (knitr for R, jupyter for Python).
- Notebooks **only call functions** from `workflow/97_functions/`; they never define functions.
- Parameters are loaded in the setup chunk from `config/params/`; checks are logged with `record_check()`.
- State the file name of every output written (A4b §2, Skeleton).

## 1. Report guide — language & structure

Designed to help writing analysis reports delivered to researchers.

### Core principles

* **Answer first, justify after.** The Introduction already states the main result. A reader who stops after the first screen must leave with the correct answer and its size. Name the primary estimand explicitly, and explain how to interpret it if needed.
* **Every number carries uncertainty and units.** No bare point estimates.
* **Name the primary output.** Every report has one thing the requester came for: an estimate, a list, a description, a decision or a score. Name it early and organise the report around it.
* **Discuss the input.** Describe the dataset and the replication unit (which unit carries the inference: mice, donors, etc.), possible batch effects, and the dataset's limits for the question (e.g. batch confounded with biology, small n). **Say what the data cannot answer**, what is out of scope and how much to trust each output.
* **Discuss the workflow:** where we come from, relevant concepts and assumptions — not too technical, but enough for the user to understand what is being done.
* **Every claim carries its support:** a number with uncertainty and units, or a qualitative claim with its evidence (markers, figure, test).
* **Separate signal from artefact and method.** Say what is biology, what may be technical (batch, assay, QC choice) and what is a generic property of the method rather than of these data.
* **Fix decision rules before looking.** State thresholds, tolerances and stop rules (e.g. "pursue only if CV R² ≥ 0.05") before the result they judge. If a threshold was set after seeing the data, say so: "a sanity bound, not a blind threshold".
* **End with an action.** The requester should know what to do next: validate, sequence more, run the experiment, use output X but not Y.

## 2. Notebook skeleton

The logic of every notebook: *question → data → model/analysis → validation of what was done → results → does the result hold → what it means*. Template: `workflow/98_notebooks/00_template.qmd` (not written yet; create it from this skeleton with the first new notebook).

```
Header block
0. Setup: paths, source workflow/97_functions, load config/params (colour schemes, plotting defaults)
1. Introduction (Goal / Data / Approach / Main result)
2. Data import & descriptive summary (design table + raw data figure)
3. Analysis - Step 1
   * Goal (what we want from this analysis), context (concepts & assumptions) and workflow steps.
   * Model formulas/equations presented and explained in the context.
   * Model checks & diagnostics: why we need them (context) and how we run them (workflow).
   * Run (one or several chunks) and present results: primary (e.g. model results), then secondary (e.g. validation).
   * Whenever a result is saved (.pdf plot, .tsv table), state the file name.
   * 'Remarks' / 'Interpretation': a guide to reading the results and a short overview of conclusions.
   * If relevant, compare with previous analyses.
4. Analysis - Step 2 (same structure)
(...)
5. Conclusions (Primary result / Consistency / Robustness / Caveats / Limits)
6. Outputs produced
Footer (unit name, confidentiality)
```
