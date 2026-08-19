## main_tables.jl
##
## Reads the text outputs under `res/` and renders every LaTeX table defined
## in `src/tables.jl`. Each table function writes a `.tex` file back into
## `res/`; this driver is a thin glue layer that loads files, assembles them
## into the data structures each function expects, and calls it.
##
## Worker-type order used throughout (matches `read_data()` and the rest of
## `src/tables.jl`): (m_usk, m_sk, w_usk, w_sk).
##
## Inputs (all under `res/`):
##   descriptive_stats.txt                — main_descriptive_stats.jl
##   transition_matrices.txt              — main_descriptive_stats.jl
##   param_<type>.txt, std_err_<type>.txt — main_estimation.jl / main_bootstrap.jl
##   loss_fun_<type>.txt, fixed_param.txt — main_estimation.jl
##   moments_<type>.txt                   — main_estimation.jl
##   inequality_<type>.txt,
##   inequality_aggregated.txt            — main_lifetime.jl
##   outcomes_benchmark.txt,
##   outcomes_counterfactual.txt,
##   outcomes_total.txt                   — main_counterfactual.jl
##
## Outputs (all under `res/`):
##   DescStats.tex, TransMatrix.tex, EstimatedParameters.tex,
##   ImpliedValues.tex, MomentsFit.tex, LifeTimeStartingSE.tex,
##   CounterfactualLM.tex, CounterfactualIneq.tex

using OccupationalChoiceInequality
using DelimitedFiles

labs = ["m_usk", "m_sk", "w_usk", "w_sk"]

# --------------------------------------------------------------------- #
# Descriptive statistics and transition matrices
# --------------------------------------------------------------------- #

desc = readdlm("res/descriptive_stats.txt", Float64)
table_descriptive_stats(desc)

trans_mat = readdlm("res/transition_matrices.txt", Float64)
table_transition_matrices(trans_mat)

# --------------------------------------------------------------------- #
# Estimated parameters, std. errors, loss, and fixed params
#
# For each worker type, build a 16 × 2 matrix [param std.err.]. The
# estimation + bootstrap drivers write column vectors, so we hcat them.
# --------------------------------------------------------------------- #

param_se = ntuple(i -> hcat(
                     readdlm("res/param_"   * labs[i] * ".txt", Float64)[:],
                     readdlm("res/std_err_" * labs[i] * ".txt", Float64)[:]
                   ), 4)

losses = ntuple(i -> readdlm("res/loss_fun_" * labs[i] * ".txt", Float64)[:], 4)

fp = readdlm("res/fixed_param.txt", Float64)[:]

table_estimated_params((param_se..., losses..., fp))

# --------------------------------------------------------------------- #
# Implied values (reuses the per-type [param std.err.] matrices)
# --------------------------------------------------------------------- #

table_implied_values(param_se)

# --------------------------------------------------------------------- #
# Moments fit
# --------------------------------------------------------------------- #

moments = ntuple(i -> readdlm("res/moments_" * labs[i] * ".txt", Float64), 4)
table_fit(moments)

# --------------------------------------------------------------------- #
# Lifetime / cross-section table (by first-job and most-time-SE status)
# --------------------------------------------------------------------- #

ineq = ntuple(i -> readdlm("res/inequality_" * labs[i] * ".txt", Float64), 4)
ineq_agg = readdlm("res/inequality_aggregated.txt", Float64)

tables_lifetime_cross_section((ineq..., ineq_agg))

# --------------------------------------------------------------------- #
# Counterfactual (no self-employment)
# --------------------------------------------------------------------- #

outcomes_b   = readdlm("res/outcomes_benchmark.txt",      Float64)
outcomes_c   = readdlm("res/outcomes_counterfactual.txt", Float64)
outcomes_tot = readdlm("res/outcomes_total.txt",          Float64)

table_counterfactual_lm((outcomes_b, outcomes_c, outcomes_tot), dec = 2)
table_counterfactual_ineq(outcomes_b, outcomes_c, outcomes_tot, dec = 2)
