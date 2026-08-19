## main_counterfactual.jl
##
## Compares a world with self-employment (benchmark) against a counterfactual
## world where SE-offer arrival rates are shut down (U→SE and E→SE channels
## closed by zeroing δU and δE). Each worker type is simulated separately and
## then pooled into aggregate totals.
##
## Inputs  : estimated parameters in `res/param_<type>.txt`, plus shared
##           `res/fixed_param.txt` and `res/global_param.txt`.
## Outputs : three text files in `res/`:
##             outcomes_benchmark.txt      (36 × 4, per worker type)
##             outcomes_counterfactual.txt (36 × 4, per worker type)
##             outcomes_total.txt          (21 × 2, pooled across types)
## See `notes/counterfactual_outcomes.md` for the row layout of each file.

using CSV
using OccupationalChoiceInequality
using DataFrames
using Statistics
using DelimitedFiles

# Worker types: {m,w} = men/women, {sk,usk} = skilled/unskilled.
labs = ["m_sk", "m_usk", "w_sk", "w_usk"]
total_ind = 500_000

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

# Per-type outcome matrices: 36 metrics × 4 worker types. Rows 30-36 are
# benchmark-only measures (SE classification, subsistence), so set to NaN
# in the no-SE counterfactual.
outcomes_benchmark = zeros(Float64, 36,4)
outcomes_no_se = zeros(Float64, 36,4)
outcomes_no_se[30:36,:] .= NaN64

# Pooled terminal cross sections across the four types (for aggregate stats).
db = DataFrame()
db_c = DataFrame()

for i in 1:4
    label_type = labs[i]

    # Load parameters for this worker type.
    est_par    = CSV.read("res/param_" * label_type * ".txt", DataFrame, header=false) |> Matrix
    fix_par    = CSV.read("res/fixed_param.txt", DataFrame, header=false) |> Matrix
    global_par = CSV.read("res/global_param.txt", DataFrame, header=false) |> Matrix

    # Shut down self-employment: zero the arrival rates of SE offers from U
    # (δU, position 4) and from E (δE, position 5). Everything else is held
    # fixed at the estimated value.
    est_par_c = copy(est_par)
    est_par_c[4:5] .= 0.0

    println("Running simulations for " * label_type * " ...be patient!")

    # -- Benchmark (with SE) and counterfactual (no SE) simulations ---------
    # Workers start unemployed; terminal cross section taken at t = NPER.
    benchmark = counterfactual_experiments(est_par, fix_par, global_par,
                    starting_state="U", aditional_variables=true,
                    num_individuals = population[i])
    benchmark_ss = benchmark.data[benchmark.data.time.==NPER, :]
    benchmark_ss.group .= label_type
    append!(db, benchmark_ss)

    no_se = counterfactual_experiments(est_par_c, fix_par, global_par,
                    starting_state="U", aditional_variables=false,
                    num_individuals = population[i])
    no_se_ss = no_se.data[no_se.data.time.==NPER, :]
    no_se_ss.group .= label_type
    append!(db_c, no_se_ss)

    # ---- Rows 1-13: moments produced by compute_moments_model ------------
    # Labor market state shares (np, u, e, se).
    outcomes_benchmark[1:4, i] = benchmark.stats[1:4]
    outcomes_no_se[1:4, i]     = no_se.stats[1:4]

    # Cross-sectional income for employed and self-employed (mean, std).
    outcomes_benchmark[5:8, i] = benchmark.stats[[5,6,8,9]]
    outcomes_no_se[5:8, i]     = no_se.stats[[5,6,8,9]]

    # Lifetime income (mean, std) from the terminal cross section.
    outcomes_benchmark[9:10, i] = [mean(benchmark_ss.lifetime_income),
                                   std(benchmark_ss.lifetime_income)]
    outcomes_no_se[9:10, i]     = [mean(no_se_ss.lifetime_income),
                                   std(no_se_ss.lifetime_income)]

    # Mean durations in U, E, SE.
    outcomes_benchmark[11, i] = benchmark.stats[11] # months
    outcomes_benchmark[12, i] = benchmark.stats[13] # years
    outcomes_benchmark[13, i] = benchmark.stats[15]*12.0 # years
    
    outcomes_no_se[11, i]     = no_se.stats[11] # months
    outcomes_no_se[12, i]     = no_se.stats[13] # years
    outcomes_no_se[13, i]     = no_se.stats[15] # years

    # ---- Rows 14-19: mean-based inequality ratios ------------------------
    # Rows 14-16: cross-sectional income (P90/P10, P90/P50, P50/P10).
    # Rows 17-19: lifetime income (same three ratios).
    # Note: inequality_ratio returns mean of top tail / mean of bottom tail,
    # not the strict quantile ratio.
    outcomes_benchmark[14, i] = inequality_ratio(benchmark_ss.income, 0.9, 0.1)
    outcomes_benchmark[15, i] = inequality_ratio(benchmark_ss.income, 0.9, 0.5)
    outcomes_benchmark[16, i] = inequality_ratio(benchmark_ss.income, 0.5, 0.1)
    outcomes_no_se[14, i]     = inequality_ratio(no_se_ss.income, 0.9, 0.1)
    outcomes_no_se[15, i]     = inequality_ratio(no_se_ss.income, 0.9, 0.5)
    outcomes_no_se[16, i]     = inequality_ratio(no_se_ss.income, 0.5, 0.1)

    outcomes_benchmark[17, i] = inequality_ratio(benchmark_ss.lifetime_income, 0.9, 0.1)
    outcomes_benchmark[18, i] = inequality_ratio(benchmark_ss.lifetime_income, 0.9, 0.5)
    outcomes_benchmark[19, i] = inequality_ratio(benchmark_ss.lifetime_income, 0.5, 0.1)
    outcomes_no_se[17, i]     = inequality_ratio(no_se_ss.lifetime_income, 0.9, 0.1)
    outcomes_no_se[18, i]     = inequality_ratio(no_se_ss.lifetime_income, 0.9, 0.5)
    outcomes_no_se[19, i]     = inequality_ratio(no_se_ss.lifetime_income, 0.5, 0.1)

    # ---- Rows 20-25: inequality indices ----------------------------------
    # Cross-sectional income: gini and Theil, computed both excluding the
    # unemployed (zero income) and including them. Lifetime income: gini and
    # Theil (no excluding/including distinction since lifetime income is
    # defined for everyone).
    outcomes_benchmark[20, i] = gini(benchmark_ss.income[benchmark_ss.lmstate .!= 0.0])
    outcomes_benchmark[21, i] = gini(benchmark_ss.income)
    outcomes_benchmark[22, i] = general_entropy(benchmark_ss.income[benchmark_ss.lmstate .!= 0.0], 1.0)
    outcomes_benchmark[23, i] = general_entropy(benchmark_ss.income, 1.0)
    outcomes_benchmark[24, i] = gini(benchmark_ss.lifetime_income)
    outcomes_benchmark[25, i] = general_entropy(benchmark_ss.lifetime_income, 1.0)

    outcomes_no_se[20, i] = gini(no_se_ss.income[no_se_ss.lmstate .!= 0.0])
    outcomes_no_se[21, i] = gini(no_se_ss.income)
    outcomes_no_se[22, i] = general_entropy(no_se_ss.income[no_se_ss.lmstate .!= 0.0], 1.0)
    outcomes_no_se[23, i] = general_entropy(no_se_ss.income, 1.0)
    outcomes_no_se[24, i] = gini(no_se_ss.lifetime_income)
    outcomes_no_se[25, i] = general_entropy(no_se_ss.lifetime_income, 1.0)

    # ---- Rows 26-29: welfare (all workers, U, E, SE) ---------------------
    outcomes_benchmark[26, i] = mean(benchmark_ss.welfare)
    outcomes_benchmark[27, i] = mean(benchmark_ss.welfare_u)
    outcomes_benchmark[28, i] = mean(benchmark_ss.welfare_e)
    outcomes_benchmark[29, i] = mean(benchmark_ss.welfare_se)
    outcomes_no_se[26, i]     = mean(no_se_ss.welfare)
    outcomes_no_se[27, i]     = mean(no_se_ss.welfare_u)
    outcomes_no_se[28, i]     = mean(no_se_ss.welfare_e)
    outcomes_no_se[29, i]     = mean(no_se_ss.welfare_se)

    # ---- Rows 30-36: benchmark-only SE classification --------------------
    # Share of SE spells flagged as subsistence (cum_gap < 0), plus mean
    # lifetime income by first-job status, time share in SE, and spell share
    # in SE. These rely on flags only computed when aditional_variables=true,
    # so the counterfactual columns are left as NaN.
    outcomes_benchmark[30, i] = mean(benchmark_ss.subsistence)

    outcomes_benchmark[31, i] = mean(benchmark_ss.lifetime_income[benchmark_ss.first_job_se   .== 1.0])
    outcomes_benchmark[32, i] = mean(benchmark_ss.lifetime_income[benchmark_ss.first_job_se   .== 0.0])
    outcomes_benchmark[33, i] = mean(benchmark_ss.lifetime_income[benchmark_ss.most_time_se   .== 1.0])
    outcomes_benchmark[34, i] = mean(benchmark_ss.lifetime_income[benchmark_ss.most_time_se   .== 0.0])
    outcomes_benchmark[35, i] = mean(benchmark_ss.lifetime_income[benchmark_ss.most_spells_se .== 1.0])
    outcomes_benchmark[36, i] = mean(benchmark_ss.lifetime_income[benchmark_ss.most_spells_se .== 0.0])

end

# Writing per-type results.
writedlm("res/outcomes_benchmark.txt", outcomes_benchmark)
writedlm("res/outcomes_counterfactual.txt", outcomes_no_se)

# ---------------------------------------------------------------------------
# Aggregated outcomes (all four worker types pooled together).
# Col 1: benchmark, Col 2: no-SE counterfactual. Rows 15-21 are benchmark-only
# SE classification measures, so they are NaN in col 2.
# ---------------------------------------------------------------------------
outcome_total = zeros(Float64, 36, 2)
outcome_total[30:36, 2] .= NaN64

for i in 1:2
    if i == 1
        temp_data = db
    else
        temp_data = db_c
    end

    outcome_total[1,i] = NaN64 # placeholder for participation rate, which is not well-defined in the no-SE counterfactual
    outcome_total[2:4,i] = tab_table(collect(temp_data.lmstate), [0.0, 1.0, 2.0])
    outcome_total[5,i] = mean(temp_data.income[temp_data.lmstate .== 1.0]) # mean income E
    outcome_total[6,i] = std(temp_data.income[temp_data.lmstate .== 1.0])  # std income E
    outcome_total[7,i] = mean(temp_data.income[temp_data.lmstate .== 2.0]) # mean income SE
    outcome_total[8,i] = std(temp_data.income[temp_data.lmstate .== 2.0]) # std income SE

    # Rows 9-10: lifetime income (mean, std).
    outcome_total[9,i] = mean(temp_data.lifetime_income)
    outcome_total[10,i] = std(temp_data.lifetime_income)

    outcome_total[11,i] = mean(temp_data.duration[temp_data.lmstate .== 0.0]) # mean duration U (in months)
    outcome_total[12,i] = mean(temp_data.duration[temp_data.lmstate .== 1.0])/12.0 # mean duration E (in years)
    outcome_total[13,i] = mean(temp_data.duration[temp_data.lmstate .== 2.0])/12.0 # mean duration SE (in years)

    # Rows 14-16: cross-sectional income inequality ratios (P90/P10, P90/P50, P50/P10).
    outcome_total[14, i] = inequality_ratio(temp_data.income,   0.9, 0.1)
    outcome_total[15, i] = inequality_ratio(temp_data.income,   0.9, 0.5)
    outcome_total[16, i] = inequality_ratio(temp_data.income,   0.5, 0.1)

    # Rows 17-19: lifetime income inequality ratios (P90/P10, P90/P50, P50/P10).
    outcome_total[17, i] = inequality_ratio(temp_data.lifetime_income,   0.9, 0.1)
    outcome_total[18, i] = inequality_ratio(temp_data.lifetime_income,   0.9, 0.5)
    outcome_total[19, i] = inequality_ratio(temp_data.lifetime_income,   0.5, 0.1)

    # Rows 20-25: lifetime income inequality indices (gini, Theil).
    outcome_total[20, i] = gini(temp_data.income[temp_data.lmstate .!= 0.0])
    outcome_total[21, i] = gini(temp_data.income)
    outcome_total[22, i] = general_entropy(temp_data.income[temp_data.lmstate .!= 0.0], 1.0)
    outcome_total[23, i] = general_entropy(temp_data.income, 1.0)
    outcome_total[24, i] = gini(temp_data.lifetime_income)
    outcome_total[25, i] = general_entropy(temp_data.lifetime_income, 1.0)

    # Rows 26-29: welfare (all, U, E, SE).
    outcome_total[26, i] = mean(temp_data.welfare)
    outcome_total[27, i] = mean(temp_data.welfare_u)
    outcome_total[28, i] = mean(temp_data.welfare_e)
    outcome_total[29, i] = mean(temp_data.welfare_se)

end

# Rows 15-21: benchmark-only SE classification measures (NaN for no-SE col).
outcome_total[30, 1] = mean(db.subsistence)
outcome_total[31, 1] = mean(db.lifetime_income[db.first_job_se   .== 1.0])
outcome_total[32, 1] = mean(db.lifetime_income[db.first_job_se   .== 0.0])
outcome_total[33, 1] = mean(db.lifetime_income[db.most_time_se   .== 1.0])
outcome_total[34, 1] = mean(db.lifetime_income[db.most_time_se   .== 0.0])
outcome_total[35, 1] = mean(db.lifetime_income[db.most_spells_se .== 1.0])
outcome_total[36, 1] = mean(db.lifetime_income[db.most_spells_se .== 0.0])

writedlm("res/outcomes_total.txt", outcome_total)