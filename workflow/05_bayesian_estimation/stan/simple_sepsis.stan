// =============================================================================
// simple_sepsis.stan
// Bayesian mixed-effects model for sepsis vital parameter trajectories
//
// This is a phenomenological model (not ODE-based) that estimates
// group-level (survivor vs non-survivor) and individual-level parameters
// for disease curve shapes.
//
// Model: y_i(t) = baseline_i + A_i * exp(-alpha * t) * (1 - exp(-gamma * t))
//                 + B_i * [outcome-specific term]
// =============================================================================

data {
  int<lower=1> N;              // total observations
  int<lower=1> N_animals;      // number of animals
  int<lower=1> N_time;         // number of unique time points
  int<lower=1,upper=2> K;      // number of outcome groups (1=surv, 2=nonsurv)

  array[N] int<lower=1,upper=N_animals> animal_id;  // animal index
  array[N] int<lower=1,upper=K> group_id;            // outcome group
  vector[N] time;              // time (hours)
  vector[N] y;                 // observed vital parameter

  // Priors (passed as data for flexibility)
  real prior_baseline_mean;
  real prior_baseline_sd;
}

transformed data {
  // Outcome group of each animal (group_id is given per observation, and is
  // constant within an animal)
  array[N_animals] int<lower=1,upper=K> animal_group = rep_array(1, N_animals);
  for (n in 1:N) {
    animal_group[animal_id[n]] = group_id[n];
  }
}

parameters {
  // Group-level parameters
  vector[K] mu_baseline;       // group mean baselines
  vector[K] mu_amplitude;      // group mean acute response amplitude
  vector<lower=0>[K] mu_rise_rate;   // group mean rise rate
  vector<lower=0>[K] mu_decay_rate;  // group mean decay rate

  // Between-animal variability
  real<lower=0> sigma_baseline;
  real<lower=0> sigma_amplitude;

  // Individual random effects
  vector[N_animals] z_baseline;    // standardised random effects
  vector[N_animals] z_amplitude;

  // Observation noise
  real<lower=0> sigma_obs;
}

transformed parameters {
  // Individual-level parameters, centred on the animal's own outcome group
  // (non-centered parameterisation for the random effects)
  vector[N_animals] baseline;
  vector[N_animals] amplitude;

  for (i in 1:N_animals) {
    baseline[i]  = mu_baseline[animal_group[i]]  + sigma_baseline  * z_baseline[i];
    amplitude[i] = mu_amplitude[animal_group[i]] + sigma_amplitude * z_amplitude[i];
  }
}

model {
  // Priors
  mu_baseline   ~ normal(prior_baseline_mean, prior_baseline_sd);
  mu_amplitude  ~ normal(0, 5);
  mu_rise_rate  ~ exponential(1);
  mu_decay_rate ~ exponential(10);

  sigma_baseline  ~ exponential(1);
  sigma_amplitude ~ exponential(1);
  sigma_obs       ~ exponential(1);

  z_baseline  ~ std_normal();
  z_amplitude ~ std_normal();

  // Likelihood
  for (n in 1:N) {
    int a = animal_id[n];
    int g = group_id[n];
    real t = time[n];

    // Disease curve: acute rise then decay
    real rise  = 1 - exp(-mu_rise_rate[g] * t);
    real decay = exp(-mu_decay_rate[g] * t);
    real mu_y  = baseline[a] + amplitude[a] * rise * decay;

    y[n] ~ normal(mu_y, sigma_obs);
  }
}

generated quantities {
  // Posterior predictive
  vector[N] y_rep;
  vector[N] log_lik;

  for (n in 1:N) {
    int a = animal_id[n];
    int g = group_id[n];
    real t = time[n];

    real rise  = 1 - exp(-mu_rise_rate[g] * t);
    real decay = exp(-mu_decay_rate[g] * t);
    real mu_y  = baseline[a] + amplitude[a] * rise * decay;

    y_rep[n]   = normal_rng(mu_y, sigma_obs);
    log_lik[n] = normal_lpdf(y[n] | mu_y, sigma_obs);
  }
}
