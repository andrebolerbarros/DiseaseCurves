// =============================================================================
// full_sepsis.stan
// Full mechanistic Bayesian ODE model: pathogen + immune + vital parameters
//
// State variables:
//   y[1] = P : pathogen load (linear scale, CFU/g)
//   y[2] = I : immune effector cells (relative units)
//   y[3] = T : body temperature (C)
//   y[4] = W : body weight (% baseline)
//   y[5] = G : blood glucose (mg/dL)
//
// This model couples pathogen-immune dynamics with observable vital signs,
// enabling mechanistic inference about disease processes.
// =============================================================================

functions {
  vector full_sepsis_ode(real t, vector y, array[] real theta,
                         array[] real x_r, array[] int x_i) {
    // Unpack state
    real P = fmax(y[1], 1e-10);  // pathogen (prevent negative)
    real I = fmax(y[2], 1e-10);  // immune cells
    real T_body = y[3];          // temperature
    real W = y[4];               // weight
    real G = y[5];               // glucose

    // Unpack parameters (14 total)
    real r_P     = theta[1];    // pathogen growth rate
    real K_P     = theta[2];    // pathogen carrying capacity
    real alpha_P = theta[3];    // immune killing rate
    real h_P     = theta[4];    // half-saturation for killing
    real beta_I  = theta[5];    // immune activation rate
    real h_I     = theta[6];    // half-saturation for activation
    real d_I     = theta[7];    // immune cell death rate
    real alpha_T = theta[8];    // temp regulation
    real f_T     = theta[9];    // pathogen-driven fever
    real gamma_W = theta[10];   // weight loss rate
    real delta_W = theta[11];   // weight recovery rate
    real eta_G   = theta[12];   // glucose demand
    real kappa_G = theta[13];   // glucose homeostasis
    real s_I     = theta[14];   // basal immune production

    // Baselines from data
    real T0 = x_r[1];
    real W0 = x_r[2];
    real G0 = x_r[3];

    vector[5] dydt;

    // Pathogen: logistic growth - immune killing (Michaelis-Menten)
    dydt[1] = r_P * P * (1 - P / K_P) - alpha_P * I * P / (P + h_P);

    // Immune: basal + pathogen-driven activation - death
    dydt[2] = s_I + beta_I * P / (P + h_I) - d_I * I;

    // Temperature: homeostasis + pathogen-driven inflammation
    dydt[3] = alpha_T * (T0 - T_body) + f_T * P / (P + h_P);

    // Weight: pathogen-driven wasting + recovery
    dydt[4] = -gamma_W * P / (P + h_P + 1e-6) +
               delta_W * fmax(0, W0 - W) * fmax(0, 1 - P / K_P);

    // Glucose: demand from infection + homeostasis
    dydt[5] = -eta_G * P / (P + h_P + 1e-6) + kappa_G * (G0 - G);

    return dydt;
  }
}

data {
  int<lower=1> N_animals;
  int<lower=1> N_time;
  int<lower=1,upper=2> N_groups;

  array[N_animals] int<lower=1,upper=N_groups> group;
  array[N_time] real<lower=0> times;

  // Longitudinal observations
  array[N_animals, N_time] real obs_temp;
  array[N_animals, N_time] real obs_weight;
  array[N_animals, N_time] real obs_glucose;
  // Measured indicator per vital (1 = observed, 0 = missing)
  array[N_animals, N_time] int<lower=0,upper=1> obs_mask_temp;
  array[N_animals, N_time] int<lower=0,upper=1> obs_mask_weight;
  array[N_animals, N_time] int<lower=0,upper=1> obs_mask_glucose;

  // Terminal pathogen data (single time point per animal)
  array[N_animals] real obs_pathogen_log10;  // log10 CFU at sacrifice
  array[N_animals] int<lower=0,upper=1> has_pathogen;

  // Terminal immune data
  array[N_animals] real obs_immune;  // relative immune level at sacrifice
  array[N_animals] int<lower=0,upper=1> has_immune;

  // Hour of sacrifice of each animal (0 when it has no terminal data)
  array[N_animals] real<lower=0> sacrifice_time;

  // Baselines
  array[N_animals] real baseline_temp;
  array[N_animals] real baseline_weight;
  array[N_animals] real baseline_glucose;
}

parameters {
  // Group-level ODE parameters (log scale)
  array[N_groups] real log_r_P;
  array[N_groups] real log_K_P;
  array[N_groups] real log_alpha_P;
  array[N_groups] real log_h_P;
  array[N_groups] real log_beta_I;
  array[N_groups] real log_h_I;
  array[N_groups] real log_d_I;
  array[N_groups] real log_alpha_T;
  array[N_groups] real log_f_T;
  array[N_groups] real log_gamma_W;
  array[N_groups] real log_delta_W;
  array[N_groups] real log_eta_G;
  array[N_groups] real log_kappa_G;
  array[N_groups] real log_s_I;

  // Initial conditions
  array[N_groups] real<lower=0> P0;     // initial pathogen load
  array[N_groups] real<lower=0> I0;     // initial immune level

  // Observation noise
  real<lower=0> sigma_T;
  real<lower=0> sigma_W;
  real<lower=0> sigma_G;
  real<lower=0> sigma_P;   // for pathogen (log10 scale)
  real<lower=0> sigma_I;   // for immune
}

transformed parameters {
  array[N_animals, N_time] real pred_temp;
  array[N_animals, N_time] real pred_weight;
  array[N_animals, N_time] real pred_glucose;
  array[N_animals] real pred_pathogen;
  array[N_animals] real pred_immune;

  for (i in 1:N_animals) {
    int g = group[i];

    array[14] real theta = {
      exp(log_r_P[g]),
      exp(log_K_P[g]),
      exp(log_alpha_P[g]),
      exp(log_h_P[g]),
      exp(log_beta_I[g]),
      exp(log_h_I[g]),
      exp(log_d_I[g]),
      exp(log_alpha_T[g]),
      exp(log_f_T[g]),
      exp(log_gamma_W[g]),
      exp(log_delta_W[g]),
      exp(log_eta_G[g]),
      exp(log_kappa_G[g]),
      exp(log_s_I[g])
    };

    array[3] real x_r = {
      baseline_temp[i],
      baseline_weight[i],
      baseline_glucose[i]
    };
    array[0] int x_i;

    vector[5] y0 = [P0[g], I0[g], baseline_temp[i],
                    baseline_weight[i], baseline_glucose[i]]';

    array[N_time - 1] vector[5] sol = ode_rk45(
      full_sepsis_ode, y0, 0.0, times[2:N_time], theta, x_r, x_i
    );

    pred_temp[i, 1]    = baseline_temp[i];
    pred_weight[i, 1]  = baseline_weight[i];
    pred_glucose[i, 1] = baseline_glucose[i];

    for (t in 2:N_time) {
      pred_temp[i, t]    = sol[t - 1][3];
      pred_weight[i, t]  = sol[t - 1][4];
      pred_glucose[i, t] = sol[t - 1][5];
    }

    // Terminal predictions at the animal's own sacrifice time: continue from
    // the last observation time at or before it
    {
      int k = 1;
      for (t in 1:N_time) {
        if (times[t] <= sacrifice_time[i]) k = t;
      }
      vector[5] y_end = y0;
      if (k > 1) y_end = sol[k - 1];
      if (sacrifice_time[i] > times[k]) {
        array[1] vector[5] last = ode_rk45(
          full_sepsis_ode, y_end, times[k], {sacrifice_time[i]}, theta, x_r, x_i
        );
        y_end = last[1];
      }
      pred_pathogen[i] = log10(fmax(y_end[1], 1));  // log10 CFU
      pred_immune[i]   = y_end[2];
    }
  }
}

model {
  // Priors
  for (g in 1:N_groups) {
    log_r_P[g]     ~ normal(-1, 1);
    log_K_P[g]     ~ normal(18, 2);     // ~1e6-1e10
    log_alpha_P[g] ~ normal(-1, 1);
    log_h_P[g]     ~ normal(9, 2);      // ~1e3-1e5
    log_beta_I[g]  ~ normal(0.5, 0.5);
    log_h_I[g]     ~ normal(11, 2);
    log_d_I[g]     ~ normal(-2, 0.5);
    log_alpha_T[g] ~ normal(-3, 0.5);
    log_f_T[g]     ~ normal(0.5, 0.5);
    log_gamma_W[g] ~ normal(1.5, 0.5);
    log_delta_W[g] ~ normal(-4, 1);
    log_eta_G[g]   ~ normal(3.5, 0.5);
    log_kappa_G[g] ~ normal(-3, 0.5);
    log_s_I[g]     ~ normal(-2, 0.5);
  }

  P0 ~ lognormal(7, 2);    // ~1e3 initial pathogen
  I0 ~ lognormal(-1, 1);   // ~0.1-1 initial immune

  sigma_T ~ exponential(2);
  sigma_W ~ exponential(0.5);
  sigma_G ~ exponential(0.1);
  sigma_P ~ exponential(0.5);
  sigma_I ~ exponential(1);

  // Likelihood: vital parameters
  for (i in 1:N_animals) {
    for (t in 1:N_time) {
      if (obs_mask_temp[i, t] == 1) obs_temp[i, t] ~ normal(pred_temp[i, t], sigma_T);
      if (obs_mask_weight[i, t] == 1) obs_weight[i, t] ~ normal(pred_weight[i, t], sigma_W);
      if (obs_mask_glucose[i, t] == 1) obs_glucose[i, t] ~ normal(pred_glucose[i, t], sigma_G);
    }

    // Terminal pathogen
    if (has_pathogen[i] == 1) {
      obs_pathogen_log10[i] ~ normal(pred_pathogen[i], sigma_P);
    }

    // Terminal immune
    if (has_immune[i] == 1) {
      obs_immune[i] ~ normal(pred_immune[i], sigma_I);
    }
  }
}

generated quantities {
  array[N_animals, N_time] real temp_rep;
  array[N_animals, N_time] real weight_rep;
  array[N_animals, N_time] real glucose_rep;
  real total_log_lik = 0;

  for (i in 1:N_animals) {
    for (t in 1:N_time) {
      temp_rep[i, t]    = normal_rng(pred_temp[i, t], sigma_T);
      weight_rep[i, t]  = normal_rng(pred_weight[i, t], sigma_W);
      glucose_rep[i, t] = normal_rng(pred_glucose[i, t], sigma_G);

      if (obs_mask_temp[i, t] == 1)
        total_log_lik += normal_lpdf(obs_temp[i, t] | pred_temp[i, t], sigma_T);
      if (obs_mask_weight[i, t] == 1)
        total_log_lik += normal_lpdf(obs_weight[i, t] | pred_weight[i, t], sigma_W);
      if (obs_mask_glucose[i, t] == 1)
        total_log_lik += normal_lpdf(obs_glucose[i, t] | pred_glucose[i, t], sigma_G);
    }
  }
}
