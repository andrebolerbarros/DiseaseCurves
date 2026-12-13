#!/usr/bin/env Rscript
# Writes the simulated development data. Run from the project: Rscript workflow/99_scripts/90_simulate_data.R
# It overwrites the files in sim.output.out_dir and refuses to write into paths.rawdata.
library(tidyverse)
library(openxlsx)

project_root <- here::here()
source_dir <- file.path(project_root, "workflow", "97_functions", "R")
for (f in list.files(source_dir, "[.]R$", full.names = TRUE)) source(f)
params <- load_params(file.path(project_root, "config", "params"))
p <- params$sim
check_not_rawdata(p$output$out_dir, params$paths$rawdata, project_root)

x <- write_simulated(simulate_all(p), p, project_root)
msg("Simulated ", nrow(x$animal_info), " animals into ", p$output$out_dir)
