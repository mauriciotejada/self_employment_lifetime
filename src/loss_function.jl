function loss_function(param_raw::Vector{T},
    fixed_param::AbstractVector{T},
    global_param::AbstractVector{T},
    mom_data::AbstractVector{T},
    weightmat::AbstractMatrix{T};
    Nsim = 1.0,
    flag_print_sol_iter = false,
    flag_return_loss=true) where T<:AbstractFloat

    param = trans(param_raw)

    model = SearchModel(
        # Mobility Parameters
        λU    = param[1],
        λE    = param[2],
        λSE   = param[3],
        δU    = param[4],
        δE    = param[5],
        δSE   = param[6],
        ηE_0  = param[7],
        ηSE_0 = param[8],
        ηE_1  = param[9],
        ηSE_1 = param[10],

        # Earnings Parameters
        μE    = param[11],
        σE    = param[12],
        μSE   = param[13],
        σSE   = param[14],
        b     = param[15],

        # Value of non participation
        γ     = param[16],

        # Discount rate
        ρ = fixed_param[1],

        # Grids
        N = Int(global_param[1]),
        xmax = global_param[2]
    )

    model_sol = solve_model(model, flag_print_iter=flag_print_sol_iter)

    if !(model_sol.conv)
        println("Model did not converge")
        loss = 99999999.0
        return loss
    end

    # Use optimized simulation
    model_sim = simulate_model_participants(model, model_sol)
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
