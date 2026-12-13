// =============================================================================
// ode_sepsis.stan
// Bayesian ODE model for sepsis disease curves
//
// State variables:
//   y[1] = S : disease severity (latent, 0-1)
//   y[2] = T : body temperature (C)
//   y[3] = W : body weight (% baseline)
//   y[4] = G : blood glucose (mg/dL)
//
// The ODE system is solved within Stan using integrate_ode_rk45,
// and parameters are estimated via HMC.
// =============================================================================

functions {
  vector sepsis_ode(real t, vector y, array[] real theta,
                    array[] real x_r, array[] int x_i) {
    // Unpack state
    real S = y[1];  // severity
    real T = y[2];  // temperature
    real W = y[3];  // weight
    real G = y[4];  // glucose

    // Unpack parameters
    real r_S     = theta[1];   // severity growth rate
    real K_S     = theta[2];   // severity carrying capacity
    real c_S     = theta[3];   // immune clearance rate
    real alpha_T = theta[4];   // temp regulation rate
    real beta_T  = theta[5];   // fever drive from severity
    real gamma_W = theta[6];   // weight loss rate
    real delta_W = theta[7];   // weight recovery rate
    real eta_G   = theta[8];   // glucose consumption rate
    real kappa_G = theta[9];   // glucose homeostasis rate

    // Baselines from data
    real T0 = x_r[1];
    real W0 = x_r[2];
    real G0 = x_r[3];

    // ODE system
    vector[4] dydt;

    // Severity: logistic growth - clearance
    dydt[1] = r_S * S * (1 - S / K_S) - c_S * S;

    // Temperature: homeostatic pull + fever from severity
    dydt[2] = alpha_T * (T0 - T) + beta_T * S;

    // Weight: disease-driven loss + conditional recovery
    real recovery_factor = fmax(0, 1 - S) * fmax(0, W0 - W);
    dydt[3] = -gamma_W * S + delta_W * recovery_factor;

    // Glucose: disease-driven consumption + homeostasis
    dydt[4] = -eta_G * S + kappa_G * (G0 - G);

    return dydt;
  }
}

data {
  int<lower=1> N_animals;
  int<lower=1> N_time;
  int<lower=1,upper=2> N_groups;    // 1 = survivor, 2 = non-survivor

  array[N_animals] int<lower=1,upper=N_groups> group;
  array[N_time] real<lower=0> times;     // observation times (hours)

  // Observed data: [animals, time_points]
  array[N_animals, N_time] real obs_temp;
  array[N_animals, N_time] real obs_weight;
  array[N_animals, N_time] real obs_glucose;

  // Measured indicator per vital (1 = observed, 0 = missing)
  array[N_animals, N_time] int<lower=0,upper=1> obs_mask_temp;
  array[N_animals, N_time] int<lower=0,upper=1> obs_mask_weight;
  array[N_animals, N_time] int<lower=0,upper=1> obs_mask_glucose;

  // Baselines per animal
  array[N_animals] real baseline_temp;
  array[N_animals] real baseline_weight;
  array[N_animals] real baseline_glucose;
}

parameters {
  // Group-level ODE parameters (on log scale for positivity)
  array[N_groups] real log_r_S;
  array[N_groups] real log_K_S;
  array[N_groups] real log_c_S;
  array[N_groups] real log_alpha_T;
  array[N_groups] real log_beta_T;
  array[N_groups] real log_gamma_W;
  array[N_groups] real log_delta_W;
  array[N_groups] real log_eta_G;
  array[N_groups] real log_kappa_G;

  // Initial severity
  array[N_groups] real<lower=0,upper=1> S0;

  // Observation noise
  real<lower=0> sigma_T;
  real<lower=0> sigma_W;
  real<lower=0> sigma_G;
}

transformed parameters {
  // ODE solutions for each animal
  array[N_animals, N_time] real pred_temp;
  array[N_animals, N_time] real pred_weight;
  array[N_animals, N_time] real pred_glucose;

  for (i in 1:N_animals) {
    int g = group[i];

    // Pack parameters
    array[9] real theta = {
      exp(log_r_S[g]),
      exp(log_K_S[g]),
      exp(log_c_S[g]),
      exp(log_alpha_T[g]),
      exp(log_beta_T[g]),
      exp(log_gamma_W[g]),
      exp(log_delta_W[g]),
      exp(log_eta_G[g]),
      exp(log_kappa_G[g])
    };

    // Baselines
    array[3] real x_r = {
      baseline_temp[i],
      baseline_weight[i],
      baseline_glucose[i]
    };
    array[0] int x_i;

    // Initial state
    vector[4] y0 = [S0[g], baseline_temp[i], baseline_weight[i],
                    baseline_glucose[i]]';

    // Solve ODE (skip t=0 as it's the initial condition)
    array[N_time - 1] vector[4] sol = ode_rk45(
      sepsis_ode, y0, 0.0, times[2:N_time], theta, x_r, x_i
    );

    // Extract predictions
    pred_temp[i, 1]    = baseline_temp[i];
    pred_weight[i, 1]  = baseline_weight[i];
    pred_glucose[i, 1] = baseline_glucose[i];

    for (t in 2:N_time) {
      pred_temp[i, t]    = sol[t - 1][2];
      pred_weight[i, t]  = sol[t - 1][3];
      pred_glucose[i, t] = sol[t - 1][4];
    }
  }
}

model {
  // Priors on ODE parameters (log scale)
  for (g in 1:N_groups) {
    log_r_S[g]     ~ normal(-2, 1);     // ~0.1-0.5
    log_K_S[g]     ~ normal(-0.5, 0.5); // ~0.3-1.0
    log_c_S[g]     ~ normal(-2, 1);     // ~0.05-0.2
    log_alpha_T[g] ~ normal(-3, 0.5);   // ~0.03-0.1
    log_beta_T[g]  ~ normal(1, 0.5);    // ~1.5-5
    log_gamma_W[g] ~ normal(2, 0.5);    // ~5-15
    log_delta_W[g] ~ normal(-3.5, 1);   // ~0.01-0.1
    log_eta_G[g]   ~ normal(3.5, 0.5);  // ~20-80
    log_kappa_G[g] ~ normal(-3, 0.5);   // ~0.02-0.08
  }

  S0 ~ beta(2, 20);  // small initial severity

  // Observation noise
  sigma_T ~ exponential(2);   // ~0.5 C
  sigma_W ~ exponential(0.5); // ~2%
  sigma_G ~ exponential(0.1); // ~10 mg/dL

  // Likelihood
  for (i in 1:N_animals) {
    for (t in 1:N_time) {
      if (obs_mask_temp[i, t] == 1) obs_temp[i, t] ~ normal(pred_temp[i, t], sigma_T);
      if (obs_mask_weight[i, t] == 1) obs_weight[i, t] ~ normal(pred_weight[i, t], sigma_W);
      if (obs_mask_glucose[i, t] == 1) obs_glucose[i, t] ~ normal(pred_glucose[i, t], sigma_G);
    }
  }
}

generated quantities {
  // Posterior predictive checks
  array[N_animals, N_time] real temp_rep;
  array[N_animals, N_time] real weight_rep;
  array[N_animals, N_time] real glucose_rep;
  // Pointwise log-likelihood for LOO: one value per animal (whole trajectory left out)
  vector[N_animals] log_lik = rep_vector(0, N_animals);

  for (i in 1:N_animals) {
    for (t in 1:N_time) {
      temp_rep[i, t]    = normal_rng(pred_temp[i, t], sigma_T);
      weight_rep[i, t]  = normal_rng(pred_weight[i, t], sigma_W);
      glucose_rep[i, t] = normal_rng(pred_glucose[i, t], sigma_G);

      if (obs_mask_temp[i, t] == 1)
        log_lik[i] += normal_lpdf(obs_temp[i, t] | pred_temp[i, t], sigma_T);
      if (obs_mask_weight[i, t] == 1)
        log_lik[i] += normal_lpdf(obs_weight[i, t] | pred_weight[i, t], sigma_W);
      if (obs_mask_glucose[i, t] == 1)
        log_lik[i] += normal_lpdf(obs_glucose[i, t] | pred_glucose[i, t], sigma_G);
    }
  }
}
