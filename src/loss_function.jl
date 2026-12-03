function loss_function(param_raw::Vector{T},
    fixed_param::AbstractVector{T},
    global_param::AbstractVector{T},
    mom_data::AbstractVector{T},
    weightmat::AbstractMatrix{T};
    Nsim = 1.0,
    flag_print_sol_iter = false,
    flag_return_loss=true,
    sim_seed::Int = MY_SEED) where T<:AbstractFloat   # default keeps every other call unchanged

    param = trans(param_raw)

    model = search_model_from_vector(param, fixed_param, global_param)

    model_sol = solve_model(model, flag_print_iter=flag_print_sol_iter)

    if !(model_sol.conv)
        println("Model did not converge")
        loss = 99999999.0
        return loss
    end

    # Use optimized simulation
    model_sim = simulate_model_participants(model, model_sol, sim_seed = sim_seed)
    mom_model = compute_moments_model(model_sim, model_sol.NPrate)

    if sum(isnan.(mom_model)) >= 1
        println("Model moments are NaN")
        loss = 99999999.0
        return loss
    end

    mom_error = (mom_model - mom_data)

    Ω = (1/Nsim)*(mom_error*mom_error')

    loss = (mom_error'*weightmat*mom_error)[1]

    if isnan(loss)
        loss = 99999999.0
        return loss
    end

    # Return of the function
    if flag_return_loss
        return loss
    else
        return [mom_model mom_data mom_error diag(weightmat)], Ω
    end

end # function
