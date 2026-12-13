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
// The ODE system is solved within Stan (ode_rk45), and parameters are estimated
// via HMC. Each vital relaxes towards a target set by S, so it stays bounded
// (D15): T0 + a_T S - b_T S^2, W0 - L_W S, G0 - L_G S. The clearance term ramps
// up with time, c_S t / (t + t_c); t_c is data, not estimated.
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
    real a_T     = theta[5];   // fever drive from severity
    real b_T     = theta[6];   // hypothermia at high severity (quadratic)
    real k_W     = theta[7];   // weight relaxation rate
    real L_W     = theta[8];   // weight loss at S = 1
    real k_G     = theta[9];   // glucose relaxation rate
    real L_G     = theta[10];  // glucose loss at S = 1

    // Baselines and clearance ramp time from data
    real T0 = x_r[1];
    real W0 = x_r[2];
    real G0 = x_r[3];
    real t_c = x_r[4];

    // ODE system
    vector[4] dydt;

    // Severity: logistic growth - clearance that ramps up over time
    dydt[1] = r_S * S * (1 - S / K_S) - c_S * t / (t + t_c) * S;

    // Temperature: moves to a target that rises, then falls, with severity
    dydt[2] = alpha_T * (T0 + a_T * S - b_T * square(S) - T);

    // Weight and glucose: move to targets that fall with severity
    dydt[3] = k_W * (W0 - L_W * S - W);
    dydt[4] = k_G * (G0 - L_G * S - G);

    return dydt;
  }
}

data {
  int<lower=1> N_animals;
  int<lower=1> N_time;
  int<lower=1,upper=2> N_groups;    // 1 = survivor, 2 = non-survivor

  array[N_animals] int<lower=1,upper=N_groups> group;
  array[N_time] real<lower=0> times;     // observation times (hours)
  real<lower=0> t_c;                     // time at which clearance reaches half its maximum (hours, fixed)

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
  array[N_groups] real log_a_T;
  array[N_groups] real log_b_T;
  array[N_groups] real log_k_W;
  array[N_groups] real log_L_W;
  array[N_groups] real log_k_G;
  array[N_groups] real log_L_G;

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
    array[10] real theta = {
      exp(log_r_S[g]),
      exp(log_K_S[g]),
      exp(log_c_S[g]),
      exp(log_alpha_T[g]),
      exp(log_a_T[g]),
      exp(log_b_T[g]),
      exp(log_k_W[g]),
      exp(log_L_W[g]),
      exp(log_k_G[g]),
      exp(log_L_G[g])
    };

    // Baselines
    array[4] real x_r = {
      baseline_temp[i],
      baseline_weight[i],
      baseline_glucose[i],
      t_c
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
    log_c_S[g]     ~ normal(-1.5, 1);   // ~0.08-0.6
    // Priors below are provisional, centred on the D15 default values (Q18)
    log_alpha_T[g] ~ normal(-2.3, 0.5); // ~0.06-0.16 (default 0.1)
    log_a_T[g]     ~ normal(2.7, 0.5);  // ~9-25 (default 15)
    log_b_T[g]     ~ normal(3.2, 0.5);  // ~15-40 (default 24)
    log_k_W[g]     ~ normal(-3.5, 0.5); // ~0.02-0.05 (default 0.03)
    log_L_W[g]     ~ normal(3.7, 0.5);  // ~25-65 (default 40)
    log_k_G[g]     ~ normal(-3.2, 0.5); // ~0.02-0.07 (default 0.04)
    log_L_G[g]     ~ normal(5.1, 0.5);  // ~100-270 (default 160)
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
