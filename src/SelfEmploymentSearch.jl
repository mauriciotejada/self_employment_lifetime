module SelfEmploymentSearch

    # Dependencies
    using Parameters

    using Distributions: Distribution, LogNormal, Normal, Exponential, truncated, cdf, pdf, rand

    using Random

    using Interpolations: LinearInterpolation, Line

    using DataFrames

    using Statistics: mean, std, var, quantile, median
    
    using LinearAlgebra

    using DelimitedFiles: readdlm, writedlm

    using QuadGK

    using LaTeXStrings

    # Constantes
    const MAX_ITER::Int = 5000
    const TOL::Float64 = 1e-4
    const STEP::Float64 = 0.75
    const NPER::Int = 600
    const NWIN::Int = 5     # cross-section pairs averaged in compute_moments_model (12 months apart, last five years)
    const TOP_TRIM::Float64 = 0.001   # income above the 99.9th percentile of each state is left out of the mean and SD moments (rows 5-6, 8-9), in data and model
    const NIND::Int = 15000 # use for estimation, computational burden with nelder-mead
    const DT::Float64 = 1.0 / 12.0
    const MY_SEED::Int = 170678

    # Export types
    export MAX_ITER, TOL, STEP, NPER, NWIN, TOP_TRIM, NIND, DT, MY_SEED    

    export SearchModel
    export search_model_from_vector

    # export function
    export discrete_probability
    export solve_model
    export simulate_model_participants
    export starting_se_versus_e, evolution_dist_lms, welfare_measure, classify_se_paths
    export ex_ante_welfare, equivalent_variation
    export compute_moments_model
    export read_data, compute_moments_data, bootstrap_variance_of_moments
    export loss_function, trans, inv_trans
    export moment_weights
    # Asymptotic standard errors (src/asymptotic_se.jl)
    export simulated_moments, smm_jacobian, smm_sandwich, implied_values, delta_method
    export JACOBIAN_SCALE, POSITIVE_PARAMS, PARAM_NAMES, IMPLIED_NAMES
    export plot_lines_versus_time

    # Export useful functions
    export tab_table, tab_cross_table, qtl2, life_time_income,
    counterfactual_experiments, mean_bottom_percentile, trim_top, inequality_ratio,
    cumulative_value_gap
    # Inequality measures
    export general_entropy, gini
    
    export table_descriptive_stats, table_transition_matrices, table_estimated_params,
    table_implied_values, table_fit, tables_lifetime_cross_section,
    table_counterfactual_lm, table_counterfactual_ineq
    # Generator of the headline and appendix scenario tables.
    export table_scenarios
    
    # Contains
    include("model_type.jl")
    include("discrete_probability.jl")
    include("solve_model.jl")
    include("simulate_model.jl")
    include("utils.jl")
    include("inequality.jl")
    include("compute_moments_model.jl")
    include("read_data.jl")
    include("compute_moments_data.jl")
    include("loss_function.jl")
    include("estimation_weights.jl")   # shared W0
    include("transformations.jl")
    include("life_time_income.jl")
    include("counterfactual_experiments.jl")
    include("asymptotic_se.jl")        # sandwich SEs and delta method
    include("plots.jl")
    include("tables.jl")

end # module SelfEmploymentSearch
