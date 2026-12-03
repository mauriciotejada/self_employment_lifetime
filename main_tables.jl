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
##   param_<type>.txt                     — main_estimation.jl
##   se_asym_<type>.txt, implied_se_<type>.txt — main_asymptotic_se.jl
##   loss_fun_<type>.txt, fixed_param.txt — main_estimation.jl
##   moments_<type>.txt                   — main_estimation.jl
##   inequality_<type>.txt,
##   inequality_aggregated.txt            — main_lifetime.jl
##   outcomes_benchmark.txt,
##   outcomes_counterfactual.txt,
##   outcomes_total.txt,
##   outcomes_scenario_<key>.txt,
##   outcomes_total_scenarios.txt,
##   outcomes_scenarios_keys.txt          — main_counterfactual.jl
##
## Outputs (all under `res/`):
##   DescStats.tex, TransMatrix.tex, EstimatedParameters.tex,
##   ImpliedValues.tex, MomentsFit.tex, LifeTimeStartingSE.tex,
##   CounterfactualLM.tex, CounterfactualIneq.tex,
##   HeadlineChannels.tex, PolicyMargins.tex   (main text)
##   ChannelsByType.tex, PolicyByType.tex      (appendix)

using SelfEmploymentSearch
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

# The standard errors are the asymptotic ones of main_asymptotic_se.jl
# (res/se_asym_<type>.txt; sandwich formula, data and simulation noise). If that
# file is missing for a type, its standard errors are NaN, which
# `table_estimated_params` renders as "--" with a "pending" note.
param_se = ntuple(i -> begin
                     p = readdlm("res/param_" * labs[i] * ".txt", Float64)[:]
                     f = "res/se_asym_" * labs[i] * ".txt"
                     s = isfile(f) ? readdlm(f, Float64)[:] : fill(NaN, length(p))
                     length(s) == length(p) || error("$f has $(length(s)) rows for $(length(p)) parameters")
                     hcat(p, s)
                   end, 4)

losses = ntuple(i -> readdlm("res/loss_fun_" * labs[i] * ".txt", Float64)[:], 4)

fp = readdlm("res/fixed_param.txt", Float64)[:]

table_estimated_params((param_se..., losses..., fp))

# --------------------------------------------------------------------- #
# Implied values (reuses the per-type [param std.err.] matrices)
# --------------------------------------------------------------------- #

# Delta-method standard errors of the implied values
# (res/implied_se_<type>.txt, column 2, from main_asymptotic_se.jl), shown in parentheses.
implied_files = ["res/implied_se_" * labs[i] * ".txt" for i in 1:4]
implied_se = all(isfile, implied_files) ?
    ntuple(i -> readdlm(implied_files[i], Float64)[:, 2], 4) : nothing
table_implied_values(param_se; implied_se = implied_se)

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

# --------------------------------------------------------------------- #
# Headline tables (main text) and their by-type versions (appendix).
#
# Scenario files keep the column order of `main_counterfactual.jl`,
# (m_sk, m_usk, w_sk, w_usk); `table_scenarios` picks columns by name.
# --------------------------------------------------------------------- #

keys_sc   = String.(readdlm("res/outcomes_scenarios_keys.txt", String)[:])
scen_tot  = readdlm("res/outcomes_total_scenarios.txt", Float64)
scen_pt   = Dict(k => readdlm("res/outcomes_scenario_" * k * ".txt", Float64) for k in keys_sc)

note_common = "Simulated fifty-year careers at the estimated parameters; only the parameters named in each column change. " *
    "Unemployment and self-employment are shares of labor-market participants; non-participation is a share of the population. " *
    "Lifetime income is the present value of income over the career; " *
    "``participants'' averages over workers who participate in that scenario and ``per capita'' counts non-participants at zero market income. " *
    "The equivalent variation is the constant flow of income, paid in every state including non-participation, that makes a benchmark worker as well off, " *
    "before the participation decision, as in the scenario; it is also shown as a percentage of the benchmark mean hourly income of workers. " *
    "``All workers'' pools the four worker types with their benchmark shares of participants; non-participation, per-capita lifetime income, " *
    "and the equivalent variation are averaged with population shares."

# Column (6): the economy without the non-pecuniary value of self-employment.
channel_cols   = ["benchmark", "no_step", "se_from_u", "fallback", "no_se", "no_amenity"]
# Three-line headers so that the six columns fit the text width.
channel_labels = [("Benchmark", "", ""), ("No wage", "offers", "in SE"), ("SE only", "from", "unemployment"),
                  ("SE as a", "last resort", "(2 and 3)"), ("No self-", "employment", ""), ("No non-", "pecuniary", "value")]
channel_note   = "Column (2) sets the arrival rate of wage offers in self-employment to zero (\$\\lambda^{s}=0\$). " *
    "Column (3) allows self-employment opportunities to arrive only in unemployment (\$\\delta^{e}=\\delta^{s}=0\$). " *
    "Column (4) imposes both restrictions. Column (5) removes self-employment (\$\\delta^{u}=\\delta^{e}=\\delta^{s}=0\$). " *
    "Column (6) removes the non-pecuniary value of self-employment (\$\\beta^{s}=0\$) and keeps every other parameter at its estimate. " * note_common

policy_cols   = ["benchmark", "lam10", "lam25", "yse10", "yse25"]
# Names of the scenarios.
policy_labels = [("Benchmark", "", ""), ("Better access", "to wage jobs", "+10\\%"), ("Better access", "to wage jobs", "+25\\%"),
                 ("Higher SE", "income", "+10\\%"), ("Higher SE", "income", "+25\\%")]
policy_note   = "Columns (2) and (3) raise the arrival rates of wage offers in every state (\$\\lambda^{u}\$, \$\\lambda^{e}\$, \$\\lambda^{s}\$) by 10 and 25 percent. " *
    "Columns (4) and (5) raise every potential self-employment income by 10 and 25 percent (a shift of \$\\mu_{s}\$ by \$\\log 1.10\$ and \$\\log 1.25\$)."

if all(in(keys_sc), channel_cols)
    table_scenarios(scen_pt, scen_tot, keys_sc;
        cols = channel_cols, col_labels = channel_labels, panels = [:agg, :w_usk],
        caption = "Counterfactual Scenarios: Removing Self-Employment", label = "tab:headline_channels",
        note = channel_note, file_name = "HeadlineChannels")

    table_scenarios(scen_pt, scen_tot, keys_sc;
        cols = channel_cols, col_labels = channel_labels, panels = [:m_usk, :m_sk, :w_usk, :w_sk],
        caption = "Removing Self-Employment, by Worker Type", label = "tab:channels_by_type",
        note = "See the note to Table~\\ref{tab:headline_channels}.", file_name = "ChannelsByType")
end

if all(in(keys_sc), policy_cols)
    table_scenarios(scen_pt, scen_tot, keys_sc;
        cols = policy_cols, col_labels = policy_labels, panels = [:agg, :w_usk],
        caption = "Counterfactual Scenarios: Improving Labor-Market Opportunities", label = "tab:policy_margins",
        note = policy_note, file_name = "PolicyMargins")

    table_scenarios(scen_pt, scen_tot, keys_sc;
        cols = policy_cols, col_labels = policy_labels, panels = [:m_usk, :m_sk, :w_usk, :w_sk],
        caption = "Improving Labor-Market Opportunities, by Worker Type", label = "tab:policy_by_type",
        note = "See the notes to Tables~\\ref{tab:headline_channels} and~\\ref{tab:policy_margins}.", file_name = "PolicyByType")
end
