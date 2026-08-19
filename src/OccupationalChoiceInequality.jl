module OccupationalChoiceInequality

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
    const NIND::Int = 15000 # use for estimation, computational burden with nelder-mead
    const DT::Float64 = 1.0 / 12.0
    const MY_SEED::Int = 170678

    # Export types
    export MAX_ITER, TOL, STEP, NPER, NIND, DT, MY_SEED    

    export SearchModel, SearchModel_se_search

    # export function
    export discrete_probability
    export solve_model
    export simulate_model_participants
    export starting_se_versus_e, evolution_dist_lms, welfare_measure, classify_se_paths
    export compute_moments_model, compute_minimum_income
    export read_data, compute_moments_data, bootstrap_variance_of_moments
    export loss_function,loss_function_se_search, 
    trans, inv_trans, clear_loss_cache!
    export plot_lines_versus_time

    # Export useful functions
    export tab_table, tab_cross_table, recode, selif, gen_entropy, theil, mld, qtl4, qtl3, qtl2, 
    decompose_ge, quartiles, quartiles_by_group, initial_param_log_normal, life_time_income,
    counterfactual_experiments, gradient, jacobian, mean_bottom_percentile, inequality_ratio, annual_to_monthly,
    decompose_ge_2, moving_average, cumulative_value_gap
    # Inequality measures
    export general_entropy, gini, create_group_indices, create_combined_groups
    
    export table_descriptive_stats, table_transition_matrices, table_estimated_params,
    table_implied_values, table_fit, tables_lifetime_cross_section,
    table_counterfactual_lm, table_counterfactual_ineq
    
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
    include("transformations.jl")
    include("initial_param_log_normal.jl")
    include("life_time_income.jl")
    include("counterfactual_experiments.jl")
    include("derivatives.jl")
    include("plots.jl")
    include("tables.jl")

end # module OccupationalChoiceInequality
