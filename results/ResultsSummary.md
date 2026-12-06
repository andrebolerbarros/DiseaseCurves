# Results Summary: Disease Curves

*Nothing below has been produced yet; `results/` is currently empty. This documents what each pipeline step will write once it's run.*

## Expected Outputs and Interpretations

*   **`results/nlme_fits.rds`**: Saved R `nlme` mixed-effects model fits (Step 3), documenting empirical trajectory curves per parameter (temperature, weight, glucose).
*   **`results/ode_stan_fit.rds`**: `cmdstanr` fit object from `ode_sepsis.stan` (Step 5) — full posterior draws, saved via `fit$save_object()`.
*   **`results/loo_result.rds`**: LOO-CV results (`loo` package) for model comparison between the simple ODE model and the full pathogen-immune model.
*   **`results/ode_simulations.png`**: Multi-panel `ggplot2` plot comparing forward ODE projections of severity vs. actual temperature and weight logs.
*   **`results/pymc_diagnostics.txt`** → **`results/stan_diagnostics.txt`**: MCMC convergence metrics from `cmdstanr`'s diagnose output — R-hat, ESS, divergent transitions (target: R-hat < 1.01, zero divergences).
*   **`results/posterior_predictive_checks.pdf`**: `bayesplot`-generated visual comparison of simulated data drawn from the posterior vs. observed animal parameters, for representative survivor and non-survivor animals.
*   **`results/phase_portraits.png`**: Immune cell counts vs. pathogen CFU density dynamics (Step 6, full model) — illustrates distinct attractor states for survivors (clearance) vs. non-survivors (death).

**Filename changes from the previous (incorrect) version of this file**, for anyone diffing against old notes: `pymc_inference_data.nc` doesn't apply (no PyMC in this codebase — posterior draws live inside the `.rds` fit object, extractable via `posterior`/`as_draws_df()`); `nlme_fits.pkl` → `nlme_fits.rds` (R serialization, not Python pickle).
