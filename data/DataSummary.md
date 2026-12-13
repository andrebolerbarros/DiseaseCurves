# Data Summary: Disease Curves

This document lists and describes the role of every folder and master dataset in the `DiseaseCurves` project.

## Folder Index & References

Nothing under `data/` is committed except this file. Folder names are set in `config/params/`.

*   **`00_rawdata/`**: real experimental data, read-only. `vital_parameters.xlsx` (longitudinal), `terminal_measurements.xlsx` (cross-sectional).
*   **`90_simulated/`**: artificial data for development, same two workbooks plus CSV copies.
    *   *Populated by:* `workflow/99_scripts/90_simulate_data.R` (refuses to write into `00_rawdata/`).
*   **`01_data_preparation/`**: clean tables (`master_vitals.csv`, `master_vitals_long.csv`, `master_terminal.csv`, `animal_info.csv`).
    *   *Populated by:* `workflow/98_notebooks/01_data_preparation.qmd`.
*   **`03_phenomenological_models/`, `04_ode_models/`, `05_bayesian_estimation/`, `06_complex_models/`**: fitted objects and simulations from the matching notebook.
