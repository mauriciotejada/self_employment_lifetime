## main_lifetime.jl
##
## Simulates lifetime career trajectories from the estimated model and plots
## how income, income dispersion, and labor-market-state probabilities evolve
## over time for workers whose first job is self-employment versus workers
## whose first job is wage employment.
##
## Inputs  : estimated parameters in `res/param_<type>.txt`, plus shared
##           `res/fixed_param.txt` and `res/global_param.txt`.
## Outputs : four PDF plots per worker type under `res/plots/`.

using CSV
using OccupationalChoiceInequality
using DataFrames
using Statistics
using DelimitedFiles

# Worker types: {m,w} = men/women, {sk,usk} = skilled/unskilled.
labs = ["m_sk", "m_usk", "w_sk", "w_usk"]
total_ind = 500_000   # Total simulated individuals across all types.
time_horizon = 30     # Years of simulated career to plot.
ylimits_prob = [0.0, 1.0]
ylimits_income = [0.0, 6.0]

# Build the per-type simulation population, preserving the empirical share of
# labor-market *participants* (non-participants are excluded). The 1 - x
# adjustments drop the non-participation rate estimated for each type:
#   unskilled men   4.9%
#   skilled men     6.6%
#   unskilled women 41.5%
#   skilled women   16.8%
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

# ---------------------------------------------------------------------------
# Simulate careers and produce plots.
# ---------------------------------------------------------------------------
# Full database initialization
db_agg = DataFrame()

for i in eachindex(labs)

    label_type = labs[i]

    # Load parameters for this worker type.
    est_par    = CSV.read("res/param_" * label_type * ".txt", DataFrame, header=false) |> Matrix
    fix_par    = CSV.read("res/fixed_param.txt", DataFrame, header=false) |> Matrix
    global_par = CSV.read("res/global_param.txt", DataFrame, header=false) |> Matrix

    println("Running benchmark for " * label_type * " ...be patient!")

    # Benchmark simulation: everyone starts unemployed, so the first job is
    # determined by the model (drives the SE-vs-E split used in the plots).
    # The SE/E initial-state runs are kept for inspection but not plotted here.
    benchmark     = counterfactual_experiments(est_par, fix_par, global_par, 
                    starting_state = "U", 
                    aditional_variables=true,
                    num_individuals = population[i])

    init_state_se = counterfactual_experiments(est_par, fix_par, global_par, 
                    starting_state = "SE",
                    aditional_variables=false,
                    num_individuals = population[i])
    init_state_e  = counterfactual_experiments(est_par, fix_par, global_par, 
                    starting_state = "E",
                    aditional_variables=false,
                    num_individuals = population[i])

    # Split the benchmark panel by first-job status and aggregate to annual
    # series (income, std. income, state shares) for each group.
    res = starting_se_versus_e(benchmark.data)
    years = collect(1:Int(length(res.income_se)))

    # Plots: each panel compares the two first-job groups along a different
    # outcome. Output files go to res/plots/<type>_<outcome>.pdf.

    # Average income over time.
    plot_lines_versus_time(years[1:time_horizon],
        hcat(res.income_se[1:time_horizon],
             res.income_e[1:time_horizon]),
        ["Starting as Self-Employed", "Starting as Employee"],
        "Years since labor market entry",
        "Average Income",
        limits = ylimits_income,
        "res/plots/"*label_type*"_ave_income.pdf"
    )

    # Income dispersion (std. deviation) over time.
    plot_lines_versus_time(years[1:time_horizon],
        hcat(res.std_inc_se[1:time_horizon],
             res.std_inc_e[1:time_horizon]),
        ["Starting as Self-Employed", "Starting as Employee"],
        "Years since labor market entry",
        "Standard Deviation of Income",
        limits = ylimits_income,
        "res/plots/"*label_type*"_std_income.pdf"
    )

    # Probability of being a wage employee (lmstate column 2 = employed).
    plot_lines_versus_time(years[1:time_horizon],
        hcat(res.lms_se[1:time_horizon, 2],
             res.lms_e[1:time_horizon, 2]),
        ["Starting as Self-Employed", "Starting as Employee"],
        "Years since labor market entry",
        "Probability of being Employee",
        limits = ylimits_prob,
        "res/plots/"*label_type*"_prob_employee.pdf"
    )

    # Probability of being self-employed (lmstate column 3 = self-employed).
    plot_lines_versus_time(years[1:time_horizon],
        hcat(res.lms_se[1:time_horizon, 3],
             res.lms_e[1:time_horizon, 3]),
        ["Starting as Self-Employed", "Starting as Employee"],
        "Years since labor market entry",
        "Probability of being Self-Employed",
        limits = ylimits_prob,
        "res/plots/"*label_type*"_prob_self_employed.pdf"
    )

    # ---- Labor-market-state dynamics by initial state --------------------
    # Compare how the full lmstate distribution evolves when everyone starts
    # in U, SE, or E. Used to quantify how persistent the initial state is
    # (e.g. how fast SE starters transition into wage employment).
    res_u  = evolution_dist_lms(benchmark.data)
    res_se = evolution_dist_lms(init_state_se.data)
    res_e  = evolution_dist_lms(init_state_e.data)

    # Absolute employment probability by starting state.
    plot_lines_versus_time(years[1:time_horizon],
        hcat(res_u.lms[1:time_horizon, 2],
             res_se.lms[1:time_horizon, 2]),
        ["Starting as Unemployed", "Starting as Self-Employed"],
        "Years since labor market entry",
        "Probability of being Employee",
        limits = ylimits_prob,
        "res/plots/"*label_type*"_prob_exit_to_employee.pdf"
    )

    # Relative employment probability: U starters vs SE starters. A ratio
    # above 1 means U starters reach wage employment faster than SE starters.
    plot_lines_versus_time(years[1:time_horizon],
        res_u.lms[1:time_horizon, 2] ./ res_se.lms[1:time_horizon, 2],
        nothing,
        "Years since labor market entry",
        "Ratio of Probabilities of being Employee (U/SE)",
        "res/plots/"*label_type*"_prob_exit_to_employee_relative.pdf"
    )

    # ---- Cross-sectional inequality at the terminal period ---------------
    # NPER is the last simulated month — take that cross section from each
    # simulation's panel.
    benchmark_ss     = benchmark.data[benchmark.data.time .== NPER, :]
    init_state_se_ss = init_state_se.data[init_state_se.data.time .== NPER, :]
    init_state_e_ss  = init_state_e.data[init_state_e.data.time .== NPER, :]

    # saving the database for aggregated results
    benchmark_ss.group .= label_type
    append!(db_agg, benchmark_ss)

    # Three groups compared column-wise in res_ineq:
    #   col 1: full benchmark cross section (all workers)
    #   col 2: benchmark workers whose first job was self-employment
    #   col 3: benchmark workers who spent the majority of spells in SE

    # res_ineq rows:
    #   1     mean(income)
    #   2     std(income)
    #   3-5   general_entropy(income, {0,1,2})  
    #   6     gini(income)
    #   7     mean(lifetime_income)
    #   8     std(lifetime_income)
    #   9-11  general_entropy(lifetime_income, {0,1,2})
    #   12    gini(lifetime_income)
    #   13    welfare
    #   14    sample size
    #   15-17 income inequality ratios P90/P10, P90/P50, P50/P10
    #   18-20 lifetime_income inequality ratios P90/P10, P90/P50, P50/P10
    # Note: inequality_ratio(x, top, bot) returns mean of top tail / mean of
    # bottom tail, not the strict quantile ratio.
    
    res_ineq = zeros(Float64, 22, 3)
    db = (
        benchmark_ss,
        benchmark_ss[benchmark_ss.first_job_se .== 1.0, :],
        benchmark_ss[benchmark_ss.most_spells_se .== 1.0, :]
    )

    for i in 1:3

        res_ineq[1,i] = mean(db[i].income)
        res_ineq[2,i] = std(db[i].income)
        res_ineq[3,i] = general_entropy(db[i].income, 0.0)
        res_ineq[4,i] = general_entropy(db[i].income, 1.0)
        res_ineq[5,i] = general_entropy(db[i].income, 2.0)
        res_ineq[6,i] = gini(db[i].income)

        res_ineq[7,i] = mean(db[i].lifetime_income)
        res_ineq[8,i] = std(db[i].lifetime_income)
        res_ineq[9,i] = general_entropy(db[i].lifetime_income, 0.0)
        res_ineq[10,i] = general_entropy(db[i].lifetime_income, 1.0)
        res_ineq[11,i] = general_entropy(db[i].lifetime_income, 2.0)
        res_ineq[12,i] = gini(db[i].lifetime_income)

        res_ineq[13, i] = welfare_measure(db[i])

        res_ineq[14, i] = size(db[i])[1]

        # Income inequality ratios.
        res_ineq[15, i] = inequality_ratio(db[i].income, 0.9, 0.1)
        res_ineq[16, i] = inequality_ratio(db[i].income, 0.9, 0.5)
        res_ineq[17, i] = inequality_ratio(db[i].income, 0.5, 0.1)

        # Lifetime-income inequality ratios.
        res_ineq[18, i] = inequality_ratio(db[i].lifetime_income, 0.9, 0.1)
        res_ineq[19, i] = inequality_ratio(db[i].lifetime_income, 0.9, 0.5)
        res_ineq[20, i] = inequality_ratio(db[i].lifetime_income, 0.5, 0.1)

        # Self-employed who had at least one SE job that has a very low value
        res_ineq[21, i] = mean(db[i].prop_neg_gap)
        res_ineq[22, i] = std(db[i].prop_neg_gap)

    end

    writedlm("res/inequality_"*label_type*".txt", res_ineq)

end

# ---------------------------------------------------------------------------
# Aggregated outcomes (all four worker types pooled together).
# Same three groups and same row layout as the per-type res_ineq above, just
# computed over the concatenated terminal cross sections.
# ---------------------------------------------------------------------------
res_ineq_agg = zeros(Float64, 22, 3)
db = (
    db_agg,
    db_agg[db_agg.first_job_se .== 1.0, :],
    db_agg[db_agg.most_spells_se .== 1.0, :]
)

for i in 1:3

    res_ineq_agg[1,i] = mean(db[i].income)
    res_ineq_agg[2,i] = std(db[i].income)
    res_ineq_agg[3,i] = general_entropy(db[i].income, 0.0)
    res_ineq_agg[4,i] = general_entropy(db[i].income, 1.0)
    res_ineq_agg[5,i] = general_entropy(db[i].income, 2.0)
    res_ineq_agg[6,i] = gini(db[i].income)

    res_ineq_agg[7,i] = mean(db[i].lifetime_income)
    res_ineq_agg[8,i] = std(db[i].lifetime_income)
    res_ineq_agg[9,i] = general_entropy(db[i].lifetime_income, 0.0)
    res_ineq_agg[10,i] = general_entropy(db[i].lifetime_income, 1.0)
    res_ineq_agg[11,i] = general_entropy(db[i].lifetime_income, 2.0)
    res_ineq_agg[12,i] = gini(db[i].lifetime_income)

    res_ineq_agg[13, i] = welfare_measure(db[i])

    res_ineq_agg[14, i] = size(db[i])[1]

    # Income inequality ratios.
    res_ineq_agg[15, i] = inequality_ratio(db[i].income, 0.9, 0.1)
    res_ineq_agg[16, i] = inequality_ratio(db[i].income, 0.9, 0.5)
    res_ineq_agg[17, i] = inequality_ratio(db[i].income, 0.5, 0.1)

    # Lifetime-income inequality ratios.
    res_ineq_agg[18, i] = inequality_ratio(db[i].lifetime_income, 0.9, 0.1)
    res_ineq_agg[19, i] = inequality_ratio(db[i].lifetime_income, 0.9, 0.5)
    res_ineq_agg[20, i] = inequality_ratio(db[i].lifetime_income, 0.5, 0.1)
    #res_ineq_agg[21, i] = mean(db[i].subsistence)
    #res_ineq_agg[22, i] = std(db[i].subsistence)
    res_ineq_agg[21, i] = mean(db[i].prop_neg_gap)
    res_ineq_agg[22, i] = std(db[i].prop_neg_gap)

end
    
writedlm("res/inequality_aggregated.txt", res_ineq_agg)
