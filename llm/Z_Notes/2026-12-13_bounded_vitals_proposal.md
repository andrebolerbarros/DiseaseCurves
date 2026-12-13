# Proposal: bounded vitals (Q16, D14)

Status: **accepted by André on 2026-12-13 (D-a to D-e, all as recommended); nothing built yet.** Written 2026-12-13 by Claude Sonnet 5.5.

## 1. Problem

Forward simulation of the current defaults (hours 0-168):

| Model | Group | Temperature | Weight | Glucose |
|---|---|---|---|---|
| Simple | non-survivor | 37 → 82 °C | 100 → -954 % | 160 → -1315 |
| Full | both | 37 → 77 °C | 100 → -659 % | 160 → -1088 |

Causes:
1. Temperature: `dT = alpha_T (T0 - T) + beta_T S` settles at `T0 + beta_T S / alpha_T` (3 / 0.05 = 60 °C per unit of S). The driver can only push up, so hypothermia is impossible.
2. Weight and glucose: the loss terms are rates (`gamma_W`, `eta_G`), not amounts, with no floor.
3. Simple model: `S` rises to `K_S (1 - c_S / r_S)` and stays. Survivors never recover (S stays about 0.11 for ever).
4. Full model: killing is `alpha_P I P / (P + h_P)`, which saturates at `alpha_P I` per hour. At `P >> h_P` the per-cell killing is tiny, so P reaches `K_P` in both groups.

## 2. Proposed form

Each vital relaxes towards a **target** that depends on the driver: `dX/dt = k_X (X_target - X)`. The target is bounded, so the vital is bounded. Recovery is automatic when the driver falls.

### 2.1 Simple model (driver S, bounded by `K_S`)

```
dS/dt = r_S S (1 - S/K_S) - c_S * t/(t + t_c) * S      # clearance ramps up with time (see D-a)
dT/dt = alpha_T (T0 + a_T S - b_T S^2 - T)              # fever at low S, drop at high S
dW/dt = k_W (W0 - L_W S - W)
dG/dt = k_G (G0 - L_G S - G)
```

Renames: `beta_T → a_T`, `gamma_W → L_W` (now % lost at S = 1), `delta_W → k_W`, `eta_G → L_G` (now mg/dL lost at S = 1), `kappa_G → k_G`. New: `b_T`, `t_c`. The factor `max(0, 1 - S) max(0, W0 - W)` is dropped (recovery is the relaxation itself).

### 2.2 Full model (driver P, via two saturating functions)

```
x1 = P / (P + h_P)               # inflammation, saturates early
x2 = P / (P + rho h_P)           # severe load, saturates late (rho = 1000)
dP/dt = r_P P (1 - P/K_P) - alpha_P I P                      # killing per cell, scales with I (D-c)
dI/dt = s_I + beta_I P/(P + h_I) - d_I I                     # unchanged
dT/dt = alpha_T (T0 + f_T x1 - H_T x2 - T)
dW/dt = k_W (W0 - L_W x1 - W)
dG/dt = k_G (G0 - L_G x1 - G)
```

`h_P` now only sets the vital response (it no longer appears in killing, so `D10` changes in that one point). Parameters removed: `gamma_W, delta_W, eta_G, kappa_G`. Added: `H_T, k_W, L_W, k_G, L_G, rho`. P and I keep the floor of 1e-10 used by Stan.

## 3. Provisional defaults

Checked by forward simulation only (no fitting). They were adjusted until the curves looked like the simulator's, so they show that the form *can* reproduce those shapes, not that the values are right.

**Simple** (shared: `alpha_T 0.1, a_T 15, b_T 24, k_W 0.03, L_W 40, k_G 0.04, L_G 160, t_c 48`)

| | r_S | K_S | c_S | S peak | T range | W min | G min |
|---|---|---|---|---|---|---|---|
| survivor | 0.25 | 0.6 | 0.4 | 0.24 → 0 by 168 h | 37 - 39.0 | 94 | 134 |
| non-survivor | 0.20 | 1.0 | 0.05 | 0.87 (stays) | 32 - 38.6 | 68 | 29 |

**Full** (shared: `r_P 0.3, K_P 1e8, h_P 1e4, rho 1000, h_I 1e5, alpha_T 0.1, f_T 2.5, H_T 8.5, k_W 0.03, L_W 35, k_G 0.04, L_G 120`; `P0 1e3, I0 0.5`)

| | alpha_P | s_I | beta_I | d_I | Result |
|---|---|---|---|---|---|
| survivor | 0.3 | 0.1 | 2 | 0.1 | P falls from 1e3 to about 1e2 by 168 h; vitals within 3 % of baseline |
| non-survivor | 0.015 | 0.1 | 1 | 0.15 | P → 1e8 (log10 7.8); T 32 °C, W 65 %, G 40 |

Note for the full model: the group difference is whether `alpha_P × I` exceeds `r_P`. With `alpha_P` 0.1-0.2 survivors neither clear nor become ill (P plateaus near 1e4 and weight stays 7-18 % low); 0.3 clears slowly; 0.4 clears before the infection takes hold. So survival is a threshold effect in this model. Real data will have to say where animals sit.

## 4. What would change

- **R**: `simple_sepsis_ode`, `full_sepsis_ode`, `solve_*`; the `s4` and `s6` parameter lists, the sensitivity and optimisation parameter lists in `04_ode_models.yml` (`beta_T, gamma_W, eta_G` → `a_T, L_W, L_G`); tests with hand-computed derivatives; equations in notebooks 04 and 06 and in `WORKFLOW.md`.
- **Stan**: `ode_sepsis.stan` (9 → 10 rate parameters per group, plus `t_c`) and `full_sepsis.stan`; new priors for the new parameters (done together with the planned move of priors into `config/params`, so one change, not two).
- **Checks**: unit tests and `check_syntax` only; this is a behaviour change, so the old-versus-new comparisons no longer apply. Nothing is fitted.
- One commit for S4 (R side), one for S5 (Stan simple), one for S6 (R and Stan full).

## 5. Decisions (answered 2026-12-13: D-a ramp, D-b fixed t_c, D-c per-cell killing, D-d fixed rho, D-e provisional defaults)

- **D-a** Simple model: let survivors recover by ramping clearance (`t_c`, adds one parameter), or keep the plateau? (Recommended: ramp; without it a survivor can never return to baseline.)
- **D-b** If ramped: fix `t_c = 48 h` as a setting in YAML and pass it to Stan as data (recommended for the first version), or estimate it?
- **D-c** Full model: switch killing to per-cell (`alpha_P I P`), which changes `D10` as described? Without it pathogen cannot be cleared.
- **D-d** Full-model hypothermia: second saturation at `rho h_P` with `rho` fixed at 1000 (recommended), or estimate `rho`?
- **D-e** Are the provisional defaults a fair starting point, or do you want others (for example from the literature)?
