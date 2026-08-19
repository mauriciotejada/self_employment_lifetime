function counterfactual_experiments(model_parameters, 
    fixed_parameters, 
    global_parameters;
    flag_print_sol_iter = false,
    aditional_variables = true,
    starting_state = "U",
    num_individuals = nothing)

    # starting_state: U, E, SE

    # Set the model definition
        model = SearchModel(
        # Mobility Parameters
        λU    = model_parameters[1],
        λE    = model_parameters[2],
        λSE   = model_parameters[3],
        δU    = model_parameters[4],
        δE    = model_parameters[5],
        δSE   = model_parameters[6],
        ηE_0  = model_parameters[7],
        ηSE_0 = model_parameters[8],
        ηE_1  = model_parameters[9],
        ηSE_1 = model_parameters[10],

        # Earnings Parameters
        μE    = model_parameters[11],
        σE    = model_parameters[12],
        μSE   = model_parameters[13],
        σSE   = model_parameters[14],
        b     = model_parameters[15],

        # Value of non participation
        γ     = model_parameters[16],

        # Discount rate
        ρ = fixed_parameters[1],

        # Grids
        N = Int(global_parameters[1]),
        xmax = global_parameters[2]
    )

    # Solving model
    model_sol = solve_model(model, flag_print_iter=flag_print_sol_iter)

    if !(model_sol.conv)
        println("Model did not converge")
    end

    # Model simulations
    if isnothing(num_individuals)
        model_sim = simulate_model_participants(model, model_sol, initial_state = starting_state)
    else
        model_sim = simulate_model_participants(model, model_sol, initial_state = starting_state,
            num_individuals = num_individuals)
    end

    # Moments of simulated data
    mom_model = compute_moments_model(model_sim, model_sol.NPrate)

    # Lifetime income
    cross_sec_inc = life_time_income(model_sim, fixed_parameters[1], model_parameters[15])

    if starting_state == "U"
        model_sim = innerjoin(model_sim, cross_sec_inc, on=:id)
    end

    if aditional_variables
        if starting_state == "U"
            model_sim = innerjoin(model_sim, classify_se_paths(model_sim), on = :id)
        end

        # Calcualting gaps in value to categorize in SE of necesity or SE of opportunity
        gaps = cumulative_value_gap(model_sim, fixed_parameters[1])
        model_sim = innerjoin(model_sim, gaps, on=:id)
        model_sim.subsistence = model_sim.cum_gap .< 0
        #model_sim.opportunity = model_sim.cum_gap .> 0
    end

    # Panel
    panel = Matrix(model_sim[model_sim.time.==NPER, 3:end])

    # Columns
    # 1. lmstate  
    # 2. chgstate  
    # 3. income   
    # 4. duration
    # 5. value function

    lms = panel[:, 1]
    income = panel[:, 3]
    duration = panel[:, 4]
    valuefun = panel[:, 5]

    # Labor market status
    # 0: Unemployed
    # 1: Employed
    # 2: Self-employed 

    # ---- Welfare measures ----
    welfare = Array{Float64}(undef, 4)
    _temp_1 = mean(valuefun[lms.==0.0])
    _temp_2 = mean(valuefun[lms.==1.0])
    _temp_3 = mean(valuefun[lms.==2.0])

    if isnan(_temp_1)
        _temp_1 = 0.0
    end

    if isnan(_temp_2)
        _temp_2 = 0.0
    end

    if isnan(_temp_3)
        _temp_3 = 0.0
    end

    welfare[1] = mom_model[1] * _temp_1 +
                 mom_model[2] * _temp_2 +
                 mom_model[3] * _temp_3

    welfare[2] = _temp_1 # 100
    welfare[3] = _temp_2 # 101
    welfare[4] = _temp_3 # 102

    model_sim.welfare    .= welfare[1]
    model_sim.welfare_u  .= welfare[2]
    model_sim.welfare_e  .= welfare[3]
    model_sim.welfare_se .= welfare[4]

    #return (stats=mom_model, modsol=model_sol, data=model_sim, cross_sec_inc=income,
    #    cross_sec_inc2=income2, life_time_inc=cross_sec_inc, welfare=welfare,
    #    first_job_se = first_job_se, most_spells_se = most_spells_se)

    return (stats=mom_model, modsol=model_sol, data=model_sim)
    #return model_sim

end

function starting_se_versus_e(db, mean_year = false)

    db_se = db[(db.first_job_se .== 1.0), :]
    db_e = db[(db.first_job_se .== 0.0), :]

    lms_se = zeros(Float64, Int(db.time[end]), 3)
    lms_e = zeros(Float64, Int(db.time[end]), 3)
    income_se = zeros(Float64, Int(db.time[end]))
    income_e = zeros(Float64, Int(db.time[end]))
    std_inc_se = zeros(Float64, Int(db.time[end]))
    std_inc_e = zeros(Float64, Int(db.time[end]))

    years_index = collect(12:12:Int(db.time[end]))

    for t in 1:db.time[end]
        lms_se[t, :] = tab_table(
            db_se.lmstate[db_se.time .== t],  [0.0,1.0,2.0]
            )
        income_se[t] = mean(db_se.income[db_se.time .== t])
        std_inc_se[t] = std(db_se.income[db_se.time .== t])
        lms_e[t, :] = tab_table(
            db_e.lmstate[db_e.time .== t],  [0.0,1.0,2.0]
            )
        income_e[t] = mean(db_e.income[db_e.time .== t])
        std_inc_e[t] = std(db_e.income[db_e.time .== t])
    end

    lms_se_y = zeros(Float64, length(years_index), 3)
    lms_e_y = zeros(Float64, length(years_index), 3)
    income_se_y = zeros(Float64, length(years_index))
    income_e_y = zeros(Float64, length(years_index))
    std_inc_se_y = zeros(Float64, length(years_index))
    std_inc_e_y = zeros(Float64, length(years_index))

    if mean_year
        for i in eachindex(years_index)
            t = years_index[i]
            lms_se_y[i, :] = mean(lms_se[t-11:t, :], dims = 1)
            income_se_y[i] = mean(income_se[t-11:t])
            std_inc_se_y[i] = mean(std_inc_se[t-11:t])
            lms_e_y[i, :] = mean(lms_e[t-11:t, :], dims = 1)
            income_e_y[i] = mean(income_e[t-11:t])
            std_inc_e_y[i] = mean(std_inc_e[t-11:t])
        end
    else
        lms_se_y = lms_se[years_index, :]
        income_se_y = income_se[years_index]
        std_inc_se_y = std_inc_se[years_index]
        lms_e_y = lms_e[years_index, :]
        income_e_y = income_e[years_index]
        std_inc_e_y = std_inc_e[years_index]
    end

    return (lms_se = lms_se_y,
            income_se = income_se_y,
            std_inc_se = std_inc_se_y,
            lms_e = lms_e_y,
            income_e = income_e_y,
            std_inc_e = std_inc_e_y
    )

end

function evolution_dist_lms(db; mean_year = false)

    lms = zeros(Float64, Int(db.time[end]), 3)
    income = zeros(Float64, Int(db.time[end]))
    std_inc = zeros(Float64, Int(db.time[end]))

    years_index = collect(12:12:Int(db.time[end]))

    for t in 1:db.time[end]
        lms[t, :] = tab_table(
            db.lmstate[db.time .== t],  [0.0,1.0,2.0]
            )
        income[t] = mean(db.income[db.time .== t])
        std_inc[t] = std(db.income[db.time .== t])
    end

    lms_y = zeros(Float64, length(years_index), 3)
    income_y = zeros(Float64, length(years_index))
    std_inc_y = zeros(Float64, length(years_index))

    if mean_year
        for i in eachindex(years_index)
            t = years_index[i]
            lms_y[i, :] = mean(lms[t-11:t, :], dims = 1)
            income_y[i] = mean(income[t-11:t])
            std_inc_y[i] = mean(std_inc[t-11:t])
        end
    else
        lms_y = lms[years_index, :]
        income_y = income[years_index]
        std_inc_y = std_inc[years_index]
    end

    return (lms = lms_y,
            income = income_y,
            std_inc = std_inc_y
    )

end

function welfare_measure(db)
    dist = tab_table(db.lmstate, [0.0,1.0,2.0])
    return dist[1]*mean(db.value[db.lmstate.==0.0]) +
        dist[2]*mean(db.value[db.lmstate.==1.0]) +
        dist[3]*mean(db.value[db.lmstate.==2.0])
end

function classify_se_paths(model_sim::DataFrame; horizon_months::Int = 180)
    # Per-id flags derived from the spell sequence (spells delimited by chgstate == 1.0,
    # so SE -> SE job changes count as two spells).
    spell_flags = combine(groupby(model_sim, :id)) do g
        starts = vcat(true, g.chgstate[2:end] .== 1.0)
        spell_states = g.lmstate[starts]

        first_job_se = length(spell_states) >= 2 && spell_states[2] == 2.0 ? 1.0 : 0.0
        most_spells_se = count(==(2.0), spell_states) / length(spell_states) > 0.5 ? 1.0 : 0.0

        (first_job_se = first_job_se, most_spells_se = most_spells_se)
    end

    # SE share of monthly states over the first horizon_months.
    horizon_flags = combine(groupby(model_sim[model_sim.time .<= horizon_months, :], :id)) do g
        share_se = count(==(2.0), g.lmstate) / length(g.lmstate)
        (most_time_se = share_se > 0.5 ? 1.0 : 0.0,)
    end

    return innerjoin(spell_flags, horizon_flags, on = :id)
end
