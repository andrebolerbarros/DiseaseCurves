# Data Summary: Disease Curves

This document lists and describes the role of every folder and master dataset in the `DiseaseCurves` project.

## Folder Index & References

*   **`00_rawdata/`**: Intended for archiving original instrument sheets and raw animal cohort trackers.
*   **`01_raw/`**: Holds incoming vital parameter and terminal assay worksheets.
    *   *Populated by:* Manual experiment data entry.
    *   *Files:* `vital_parameters.xlsx` (longitudinal), `terminal_measurements.xlsx` (cross-sectional).
*   **`02_processed/`**: Standardized clean datasets ready for mathematical modeling.
    *   *Populated by:* `workflow/98_notebooks/01_data_preparation.qmd`.
    *   *Files:* `master_vitals.csv` (vital parameters mapped to animal ID and time), `master_terminal.csv` (CFU counts and flow cytometry fractions).
*   **`03_simulated/`**: Houses artificial datasets generated for model validation and testing of Stan scripts.
    *   *Populated by:* `workflow/99_scripts/00_generate_simulated_data.R`.
