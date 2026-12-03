# Self-Employment Lifetime

Model and estimation code for:

> Gustavo Canavire-Bacarreza and Mauricio Tejada, "The Role of Self-Employment in Developing
> Economies: Lifetime Evidence from a Structural Search Model."

An on-the-job search model, extending Flinn (2002), with self-employment as a third
labor-market state alongside unemployment and wage employment. The model adds
income-dependent termination rates, a participation margin, and a non-pecuniary flow value of
self-employment. It is estimated by the method of simulated moments (SMM) on Ecuador's ENEMDU
household survey, separately for four worker types (men/women x skilled/unskilled), and then
used to simulate fifty-year careers and a set of counterfactual experiments.

## Requirements

- Julia 1.10. `Manifest.toml` pins the exact version of every dependency.
- From this directory, install the pinned dependencies:
  ```
  julia --project=@. -e 'using Pkg; Pkg.instantiate()'
  ```

## Repository layout

```
data/        input data: processed ENEMDU extracts (see Data below)
src/         the model, estimation, and table-generating code (the Julia package
             `SelfEmploymentSearch`, loaded by every driver)
main_*.jl    pipeline drivers, run in the order given below
Makefile     one `make` target per driver
res/         all outputs: intermediate .txt files, res/tables/*.tex, res/plots/*.pdf
```

## Data

`data/ecu_cross_section.txt` and `data/ecu_transition_matrix.txt` are processed extracts of
Ecuador's ENEMDU household survey, restricted to urban residents aged 25-55 and coded for the
model. `src/read_data.jl` documents the column layout and splits both files into the four worker
types: unskilled men (`m_usk`), skilled men (`m_sk`), unskilled women (`w_usk`), skilled women
(`w_sk`).

Labor-market state codes differ between the data and the model:
- Data: `1` = unemployed, `2` = employed, `3` = self-employed (`0` = out of the labor force,
  dropped).
- Model/simulation: `0` = unemployed, `1` = employed, `2` = self-employed (no out-of-labor-force
  state).

## The model

The structural parameter vector has 17 elements, in this order:

| # | Parameter | Meaning |
| --- | --- | --- |
| 1-3 | `λU, λE, λSE` | Arrival rates of wage/self-employment offers, by current state |
| 4-6 | `δU, δE, δSE` | Arrival rates of self-employment opportunities, by current state |
| 7-10 | `ηE_0, ηSE_0, ηE_1, ηSE_1` | Termination-rate parameters, `η(x) = η0 + η1·exp(-η1·x)` |
| 11-12 | `μE, σE` | Log-normal wage-offer distribution |
| 13-14 | `μSE, σSE` | Log-normal self-employment-income distribution |
| 15 | `b` | Unemployment income |
| 16 | `γ` | Rate of the non-participation value shock |
| 17 | `βs` | Non-pecuniary flow value of self-employment, relative to wage work |

`search_model_from_vector` in `src/model_type.jl` is the one place that builds a `SearchModel`
from this vector; every driver (`loss_function`, `counterfactual_experiments`) goes through it.

The model is estimated separately for each worker type against 34 target moments: labor-market
shares, income moments, durations, the annual transition matrix, and three moments on workers
who move between wage employment and self-employment. See the header comments of
`src/compute_moments_data.jl` and `src/compute_moments_model.jl` for the row-by-row definition,
and `src/estimation_weights.jl` for the weighting matrix.

## Running the pipeline

Each step below is a `make` target wrapping one `main_*.jl` driver; later steps read the outputs
of earlier ones, so run them in order:

| Step | Command | What it does |
| --- | --- | --- |
| 1 | `make run-descriptive-stats` | Descriptive statistics and transition matrices from the raw data. |
| 2 | `make run-screen` | Searches for good starting values (a Latin-hypercube sample plus a short Nelder-Mead), one process per worker type. |
| 3 | `make run-estimation-parallel` | The SMM estimation (Nelder-Mead, 8,000 iterations), one process per worker type. |
| 4 | `make run-asymptotic-se` | Asymptotic standard errors of the estimates (SMM sandwich formula and the delta method for implied values). |
| 5 | `make run-lifetime-results` | Simulates fifty-year careers and the lifetime-inequality statistics. |
| 6 | `make run-counterfactual` | The ten counterfactual scenarios: the channels behind the value of self-employment, and four labor-market-policy margins. |
| 7 | `make run-tables` | Renders every LaTeX table in `src/tables.jl` from the files `res/` now holds. |
| 8 | `make run-figures` | Kernel-density plots of earnings by labor-market state. Only needs the raw data, so it can be run at any point. |

Every driver that operates per worker type accepts an optional type index on the command line
(`1` m_usk, `2` m_sk, `3` w_usk, `4` w_sk), e.g. `julia --project=@. main_estimation.jl 3`
estimates unskilled women only. `main_screen.jl` requires one. The `make` targets above already
run all four types, in parallel where that matters (`run-screen`, `run-estimation-parallel`,
`run-asymptotic-se`).

### Timing (10-core, 16 GB machine)

- One SMM loss evaluation takes about 1.7-3.6 seconds (15,000 simulated careers x 600 months
  each), so the 8,000-iteration estimation of one worker type takes 4-8 hours; `make
  run-estimation-parallel` runs the four types at once.
- The asymptotic standard errors take about 45 minutes (four processes of two threads each).
- The lifetime and counterfactual steps simulate 500,000 careers each and take about 45 minutes
  together; both need the machine to themselves.

## Outputs

- `res/*.txt` — intermediate results: empirical and simulated moments, estimated parameters and
  their standard errors, lifetime and counterfactual outcomes. The header comment of each
  `main_*.jl` driver lists its exact output files and their row/column layout.
- `res/tables/*.tex` — every table in the paper, generated by the functions in `src/tables.jl`.
- `res/plots/*.pdf` — the figures.

## Conventions and traps

- **Worker-type column order is not consistent across the codebase.** `read_data()` and most of
  `src/tables.jl` use the order `(m_usk, m_sk, w_usk, w_sk)`; `main_counterfactual.jl` and
  `main_lifetime.jl` write columns as `(m_sk, m_usk, w_sk, w_usk)`. The table functions that read
  those files reorder internally (`perm = [2, 1, 4, 3]`).
- **Labor-market state codes differ between data and model** — see Data above.
- The low-value-share columns (`cum_gap`, `prop_neg_gap`, `prop_neg_gap0`, `subsistence`) are
  `missing` for workers with no self-employment month in their simulated career; they are
  averaged with `skipmissing`.
