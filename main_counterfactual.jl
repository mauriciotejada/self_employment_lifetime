## main_counterfactual.jl
##
## Compares a world with self-employment (benchmark) against counterfactual
## worlds (ten scenarios, see `scenarios` below; a 17-element parameter vector,
## βs last). Each worker type is simulated separately and then pooled into
## aggregate totals. No parameter is re-estimated: every scenario re-solves and
## re-simulates the model at the estimated parameters with a handful of them
## changed.
##
## Inputs  : estimated parameters in `res/param_<type>.txt`, plus shared
##           `res/fixed_param.txt` and `res/global_param.txt`.
## Outputs : text files in `res/`:
##             outcomes_benchmark.txt        (36 × 4, per worker type)
##             outcomes_counterfactual.txt   (36 × 4, per worker type)
##             outcomes_total.txt            (36 × 2, pooled)
##             outcomes_scenario_<key>.txt   (42 × 4, per worker type)
##             outcomes_total_scenarios.txt  (42 × 9, pooled)
##             outcomes_scenarios_keys.txt   (column order of the file above)
## Row layout: see the comments in `summarize_scenario` / `summarize_pooled` below.
##
## `summarize_scenario` fills rows 1-29 and 37-42 for one scenario and one
## worker type from the output of `counterfactual_experiments`; rows 30-36 (SE
## classification) are benchmark-only. `summarize_pooled` is its pooled
## counterpart, computed on the concatenated terminal cross sections of the
## four worker types. Self-employment duration (row 13) is in years
## (`src/compute_moments_model.jl`).

using CSV
using SelfEmploymentSearch
using DataFrames
using Statistics
using DelimitedFiles

# Worker types: {m,w} = men/women, {sk,usk} = skilled/unskilled.
labs = ["m_sk", "m_usk", "w_sk", "w_usk"]
total_ind = 500_000

# Simulated careers for the four marginal policy scenarios.
# Set equal to `total_ind` for the same precision as the structural scenarios;
# a smaller value shortens the run (the comparison is still made against the
# full-size benchmark).
total_ind_policy = 500_000

# Build the per-type simulation population, preserving the empirical share of
# labor-market *participants* (non-participants are excluded). The 1 - x
# adjustments drop the non-participation rate estimated for each type:
data = read_data()
n_usk_m = data[1].num_per*(1.0-0.049)
n_sk_m  = data[2].num_per*(1.0-0.066)
n_usk_w = data[3].num_per*(1.0-0.415)
n_sk_w  = data[4].num_per*(1.0-0.168)

n_tot = n_sk_m + n_sk_w + n_usk_m + n_usk_w
prop_sk_m  = n_sk_m  / n_tot
prop_sk_w  = n_sk_w  / n_tot
prop_usk_m = n_usk_m / n_tot
prop_usk_w = n_usk_w / n_tot

# Per-type simulation counts that together sum to ≈ total_ind.
population = Int.(round.(total_ind*[prop_sk_m, prop_usk_m, prop_sk_w, prop_usk_w]))
population_policy = Int.(round.(total_ind_policy*[prop_sk_m, prop_usk_m, prop_sk_w, prop_usk_w]))

# Weights of each worker type in the WHOLE population
# (participants and non-participants), in `labs` order. Ex-ante welfare and the
# non-participation rate are defined before the participation decision, so they
# are aggregated with these weights, not with the participant weights above.
pop_all = [data[2].num_per, data[1].num_per, data[4].num_per, data[3].num_per]
w_all   = pop_all ./ sum(pop_all)

# ---------------------------------------------------------------------------
# The list of scenarios. `modify!` receives a copy of
# the parameter vector, whose order is
#   1 λU  2 λE  3 λSE  4 δU  5 δE  6 δSE  7 ηE_0  8 ηSE_0  9 ηE_1  10 ηSE_1
#   11 μE  12 σE  13 μSE  14 σSE  15 b  16 γ  17 βs   (17 elements)
# and changes it in place. Everything not listed is held at its estimate.
#
#   benchmark  estimated model.
#   no_se      no self-employment (the submitted experiment): δU = δE = 0. With
#              careers starting in unemployment nobody ever reaches
#              self-employment, so δSE is irrelevant and this is equivalent to
#              δU = δE = δSE = 0, which is how the paper states it.
#   no_step    stepping-stone channel off (Referee 2: "setting the wage-offer
#              arrival rate in self-employment to zero"): λSE = 0. The
#              self-employed leave only through a termination shock.
#   se_from_u  self-employment as a fallback (Referee 2: "allowing
#              self-employment opportunities only in unemployment"):
#              δE = δSE = 0. No moves from wage jobs into self-employment and no
#              upgrades within self-employment.
#   fallback   both restrictions together: λSE = 0 and δE = δSE = 0.
#              Self-employment is then ONLY a fallback from unemployment.
#   lam10/25   wage-offer arrival rates 10% / 25% higher in every state
#              (λU, λE, λSE), the policy margin the paper's conclusion points to.
#   yse10/25   self-employment income 10% / 25% higher: the location of the
#              log-normal offer distribution R shifts by log(1.10) / log(1.25),
#              the margin on which cash-grant and training programmes operate
#              (Blattman et al., 2014; Martínez A. et al., 2018).
#   no_amenity the non-pecuniary value of self-employment
#              removed, βs = 0, everything else at its estimate. Its equivalent
#              variation (rows 39-40) is the flow-income value of the amenity;
#              its low-value share is Π^0 by construction.
# ---------------------------------------------------------------------------
scenarios = [
    (key = "benchmark", policy = false, modify! = p -> p),
    (key = "no_se",     policy = false, modify! = p -> (p[4:5] .= 0.0; p)),
    (key = "no_step",   policy = false, modify! = p -> (p[3] = 0.0; p)),
    (key = "se_from_u", policy = false, modify! = p -> (p[5:6] .= 0.0; p)),
    (key = "fallback",  policy = false, modify! = p -> (p[3] = 0.0; p[5:6] .= 0.0; p)),
    (key = "no_amenity", policy = false, modify! = p -> (p[17] = 0.0; p)),
    (key = "lam10",     policy = true,  modify! = p -> (p[1:3] .*= 1.10; p)),
    (key = "lam25",     policy = true,  modify! = p -> (p[1:3] .*= 1.25; p)),
    (key = "yse10",     policy = true,  modify! = p -> (p[13] += log(1.10); p)),
    (key = "yse25",     policy = true,  modify! = p -> (p[13] += log(1.25); p)),
]
keys_sc = [s.key for s in scenarios]

# An optional list of scenario keys on the command line restricts the
# run (the benchmark is always included, because the equivalent variation is
# measured against it). With no argument every scenario is run.
#   julia --project=@. main_counterfactual.jl no_se no_step
if !isempty(ARGS)
    unknown = setdiff(ARGS, keys_sc)
    isempty(unknown) || error("Unknown scenario key(s): $(unknown). Valid keys: $(keys_sc)")
    scenarios = [s for s in scenarios if s.key == "benchmark" || s.key in ARGS]
    keys_sc = [s.key for s in scenarios]
end

NROW = 42   # 36 legacy-layout rows + 6 additional rows (37-42)

# ---------------------------------------------------------------------------
# Fills rows 1-29, 37-38 and 41-42 for one scenario and one worker type. `res`
# is the output of `counterfactual_experiments` and `ss` its terminal cross
# section. Rows 30-36 and 39-40 are filled by the caller below.
# ---------------------------------------------------------------------------
function summarize_scenario(res, ss)
    out = fill(NaN64, NROW)

    # ---- Rows 1-13: moments produced by compute_moments_model ------------
    # Labor market state shares (np, u, e, se).
    out[1:4] = res.stats[1:4]

    # Cross-sectional income for employed and self-employed (mean, std).
    out[5:8] = res.stats[[5,6,8,9]]

    # Lifetime income (mean, std) from the terminal cross section.
    out[9:10] = [mean(ss.lifetime_income), std(ss.lifetime_income)]

    # Mean durations in U (months), E (years), SE (years).
    out[11] = res.stats[11]
    out[12] = res.stats[13]
    out[13] = res.stats[15]   # years

    # ---- Rows 14-19: mean-based inequality ratios ------------------------
    # Rows 14-16: cross-sectional income (P90/P10, P90/P50, P50/P10).
    # Rows 17-19: lifetime income (same three ratios).
    # Note: inequality_ratio returns mean of top tail / mean of bottom tail,
    # not the strict quantile ratio.
    out[14] = inequality_ratio(ss.income, 0.9, 0.1)
    out[15] = inequality_ratio(ss.income, 0.9, 0.5)
    out[16] = inequality_ratio(ss.income, 0.5, 0.1)
    out[17] = inequality_ratio(ss.lifetime_income, 0.9, 0.1)
    out[18] = inequality_ratio(ss.lifetime_income, 0.9, 0.5)
    out[19] = inequality_ratio(ss.lifetime_income, 0.5, 0.1)

    # ---- Rows 20-25: inequality indices ----------------------------------
    # Cross-sectional income: gini and Theil, computed both excluding the
    # unemployed and including them. Lifetime income: gini and Theil.
    out[20] = gini(ss.income[ss.lmstate .!= 0.0])
    out[21] = gini(ss.income)
    out[22] = general_entropy(ss.income[ss.lmstate .!= 0.0], 1.0)
    out[23] = general_entropy(ss.income, 1.0)
    out[24] = gini(ss.lifetime_income)
    out[25] = general_entropy(ss.lifetime_income, 1.0)

    # ---- Rows 26-29: welfare of participants (all workers, U, E, SE) -----
    out[26] = mean(ss.welfare)
    out[27] = mean(ss.welfare_u)
    out[28] = mean(ss.welfare_e)
    out[29] = mean(ss.welfare_se)

    # ---- Rows 37-38, 41-42 ---------------------------
    out[37] = res.welfare_ex_ante                 # ex-ante welfare E[max{z/ρ, U}]
    out[38] = res.U                               # value of unemployed search
    # Rows 39-40 (equivalent variation) need the benchmark and are filled by the caller.
    out[41] = (1.0 - res.stats[1]) * out[9]       # lifetime income per capita:
                                                  # non-participants earn no market income
    out[42] = mean(ss.income[ss.lmstate .!= 0.0]) # mean hourly income of workers (E and SE)

    return out
end

# Pooled counterpart of `summarize_scenario`, computed on the concatenated
# terminal cross sections of the four worker types.
function summarize_pooled(temp_data)
    out = fill(NaN64, NROW)

    out[2:4] = tab_table(collect(temp_data.lmstate), [0.0, 1.0, 2.0])
    out[5] = mean(temp_data.income[temp_data.lmstate .== 1.0]) # mean income E
    out[6] = std(temp_data.income[temp_data.lmstate .== 1.0])  # std income E
    out[7] = mean(temp_data.income[temp_data.lmstate .== 2.0]) # mean income SE
    out[8] = std(temp_data.income[temp_data.lmstate .== 2.0])  # std income SE

    # Rows 9-10: lifetime income (mean, std).
    out[9]  = mean(temp_data.lifetime_income)
    out[10] = std(temp_data.lifetime_income)

    out[11] = mean(temp_data.duration[temp_data.lmstate .== 0.0])      # mean duration U (in months)
    out[12] = mean(temp_data.duration[temp_data.lmstate .== 1.0])/12.0 # mean duration E (in years)
    out[13] = mean(temp_data.duration[temp_data.lmstate .== 2.0])/12.0 # mean duration SE (in years)

    # Rows 14-16: cross-sectional income inequality ratios (P90/P10, P90/P50, P50/P10).
    out[14] = inequality_ratio(temp_data.income, 0.9, 0.1)
    out[15] = inequality_ratio(temp_data.income, 0.9, 0.5)
    out[16] = inequality_ratio(temp_data.income, 0.5, 0.1)

    # Rows 17-19: lifetime income inequality ratios (P90/P10, P90/P50, P50/P10).
    out[17] = inequality_ratio(temp_data.lifetime_income, 0.9, 0.1)
    out[18] = inequality_ratio(temp_data.lifetime_income, 0.9, 0.5)
    out[19] = inequality_ratio(temp_data.lifetime_income, 0.5, 0.1)

    # Rows 20-25: inequality indices (gini, Theil).
    out[20] = gini(temp_data.income[temp_data.lmstate .!= 0.0])
    out[21] = gini(temp_data.income)
    out[22] = general_entropy(temp_data.income[temp_data.lmstate .!= 0.0], 1.0)
    out[23] = general_entropy(temp_data.income, 1.0)
    out[24] = gini(temp_data.lifetime_income)
    out[25] = general_entropy(temp_data.lifetime_income, 1.0)

    # Rows 26-29: welfare (all, U, E, SE).
    out[26] = mean(temp_data.welfare)
    out[27] = mean(temp_data.welfare_u)
    out[28] = mean(temp_data.welfare_e)
    out[29] = mean(temp_data.welfare_se)

    out[42] = mean(temp_data.income[temp_data.lmstate .!= 0.0])

    return out
end

# Per-type outcome matrices, one per scenario: NROW metrics × 4 worker types.
# Rows 30-36 are benchmark-only measures (SE classification, subsistence), so
# they stay NaN in every other scenario.
outcomes = Dict(k => fill(NaN64, NROW, 4) for k in keys_sc)

# Pooled terminal cross sections across the four types (for aggregate stats).
pooled = Dict(k => DataFrame() for k in keys_sc)

for i in 1:4
    label_type = labs[i]

    # Load parameters for this worker type.
    est_par    = CSV.read("res/param_" * label_type * ".txt", DataFrame, header=false) |> Matrix
    fix_par    = CSV.read("res/fixed_param.txt", DataFrame, header=false) |> Matrix
    global_par = CSV.read("res/global_param.txt", DataFrame, header=false) |> Matrix
    ρ = fix_par[1]

    for sc in scenarios

        println("Running " * sc.key * " for " * label_type * " ...be patient!")
        flush(stdout)

        # Scenario parameters: a copy of the estimates with the scenario's
        # changes applied. Everything else is held fixed at the estimate.
        est_par_c = sc.modify!(copy(est_par))

        # Workers start unemployed; terminal cross section taken at t = NPER.
        # The SE-classification variables (rows 30-36) are only needed, and
        # only computed, for the benchmark.
        is_bench = sc.key == "benchmark"
        res = counterfactual_experiments(est_par_c, fix_par, global_par,
                    starting_state="U", aditional_variables=is_bench,
                    num_individuals = sc.policy ? population_policy[i] : population[i])
        ss = res.data[res.data.time.==NPER, :]
        ss.group .= label_type

        out = summarize_scenario(res, ss)

        if is_bench
            # ---- Rows 30-36: benchmark-only SE classification ------------
            # Share of SE spells flagged as subsistence (cum_gap < 0), plus mean
            # lifetime income by first-job status, time share in SE, and spell
            # share in SE. These rely on flags only computed when
            # aditional_variables=true.
            out[30] = mean(skipmissing(ss.subsistence))   # over workers with SE months
            out[31] = mean(ss.lifetime_income[ss.first_job_se   .== 1.0])
            out[32] = mean(ss.lifetime_income[ss.first_job_se   .== 0.0])
            out[33] = mean(ss.lifetime_income[ss.most_time_se   .== 1.0])
            out[34] = mean(ss.lifetime_income[ss.most_time_se   .== 0.0])
            out[35] = mean(ss.lifetime_income[ss.most_spells_se .== 1.0])
            out[36] = mean(ss.lifetime_income[ss.most_spells_se .== 0.0])
        end

        # ---- Rows 39-40: equivalent variation ---------
        # Flow income (US$/hour), paid in every state, that makes a benchmark
        # worker as well off as in this scenario; and the same as a share of
        # the benchmark mean hourly income of workers. Zero for the benchmark.
        W_bench = outcomes["benchmark"][37, i]
        y_bench = outcomes["benchmark"][42, i]
        if is_bench
            out[39] = 0.0
            out[40] = 0.0
        else
            out[39] = equivalent_variation(out[37], W_bench, ρ)
            out[40] = out[39] / y_bench
        end

        outcomes[sc.key][:, i] = out
        append!(pooled[sc.key], ss)

        # The full panel (individuals × 600 months) is large: release it
        # before the next scenario.
        res = nothing
        GC.gc()
    end

    # Writing per-type results after each worker type, so a long run that is
    # interrupted keeps the columns already computed.
    for k in keys_sc
        writedlm("res/outcomes_scenario_" * k * ".txt", outcomes[k])
    end
end

# The two per-type files of the submitted driver, in their original 36-row layout.
writedlm("res/outcomes_benchmark.txt", outcomes["benchmark"][1:36, :])
if haskey(outcomes, "no_se")
    writedlm("res/outcomes_counterfactual.txt", outcomes["no_se"][1:36, :])
end

# ---------------------------------------------------------------------------
# Aggregated outcomes (all four worker types pooled together), one column per
# scenario. Rows 30-36 are benchmark-only SE classification measures, so they
# are NaN in every other column.
#
# Aggregates hold the composition of participants across worker
# types fixed at the benchmark (the simulated population of each type is the
# same in every scenario). Rows 1, 37-41 are
# defined before the participation decision and are aggregated with the
# whole-population weights `w_all`.
# ---------------------------------------------------------------------------
outcome_total = fill(NaN64, NROW, length(keys_sc))

for (j, k) in enumerate(keys_sc)
    outcome_total[:, j] = summarize_pooled(pooled[k])

    outcome_total[1, j]  = sum(w_all .* outcomes[k][1, :])    # non-participation rate
    outcome_total[37, j] = sum(w_all .* outcomes[k][37, :])   # ex-ante welfare
    outcome_total[38, j] = sum(w_all .* outcomes[k][38, :])   # value of unemployed search
    outcome_total[39, j] = sum(w_all .* outcomes[k][39, :])   # equivalent variation (US$/hour)
    outcome_total[41, j] = sum(w_all .* outcomes[k][41, :])   # lifetime income per capita
end
# Equivalent variation as a share of the benchmark mean hourly income of workers.
outcome_total[40, :] = outcome_total[39, :] ./ outcome_total[42, 1]

# Rows 30-36: benchmark-only SE classification measures.
db = pooled["benchmark"]
outcome_total[30, 1] = mean(skipmissing(db.subsistence))   # over workers with SE months
outcome_total[31, 1] = mean(db.lifetime_income[db.first_job_se   .== 1.0])
outcome_total[32, 1] = mean(db.lifetime_income[db.first_job_se   .== 0.0])
outcome_total[33, 1] = mean(db.lifetime_income[db.most_time_se   .== 1.0])
outcome_total[34, 1] = mean(db.lifetime_income[db.most_time_se   .== 0.0])
outcome_total[35, 1] = mean(db.lifetime_income[db.most_spells_se .== 1.0])
outcome_total[36, 1] = mean(db.lifetime_income[db.most_spells_se .== 0.0])

writedlm("res/outcomes_total_scenarios.txt", outcome_total)
writedlm("res/outcomes_scenarios_keys.txt", keys_sc)

# The pooled file of the submitted driver, in its original layout: 36 rows,
# col 1 = benchmark, col 2 = no-SE counterfactual, row 1 = NaN placeholder.
if haskey(outcomes, "no_se")
    legacy_total = outcome_total[1:36, [findfirst(==("benchmark"), keys_sc),
                                       findfirst(==("no_se"), keys_sc)]]
    legacy_total[1, :] .= NaN64
    writedlm("res/outcomes_total.txt", legacy_total)
end
