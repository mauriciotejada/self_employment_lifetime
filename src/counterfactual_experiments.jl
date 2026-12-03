function counterfactual_experiments(model_parameters, 
    fixed_parameters, 
    global_parameters;
    flag_print_sol_iter = false,
    aditional_variables = true,
    starting_state = "U",
    num_individuals = nothing)

    # starting_state: U, E, SE

    # Set the model definition (the parameter vector has 17 elements, βs last)
    model = search_model_from_vector(model_parameters, fixed_parameters, global_parameters)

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
    # Untrimmed (top_trim = 0.0): rows 5, 6, 8, 9 are reported as the mean and SD of
    # income in each scenario (main_counterfactual.jl, rows 5-8).
    mom_model = compute_moments_model(model_sim, model_sol.NPrate; top_trim = 0.0)

    # Lifetime income
    cross_sec_inc = life_time_income(model_sim, fixed_parameters[1], model_parameters[15])

    if starting_state == "U"
        model_sim = innerjoin(model_sim, cross_sec_inc, on=:id)
    end

    if aditional_variables
        if starting_state == "U"
            model_sim = innerjoin(model_sim, classify_se_paths(model_sim), on = :id)
        end

        # Low-value share of self-employment time.
        # Benchmark job: a wage job at the mean accepted wage of the terminal cross
        # section, E(w̄). Π^β (`prop_neg_gap`) uses the estimated value functions,
        # in which self-employment pays y + βs. Π^0 (`prop_neg_gap0`) evaluates the
        # SAME simulated careers with the value functions of the model re-solved at
        # βs = 0, so that positions are compared on income alone. Their difference
        # is the share of self-employment time that is low-value in income but held
        # for the non-pecuniary value of self-employment.
        wbar  = mean(model_sim.income[(model_sim.time .== NPER) .& (model_sim.lmstate .== 1.0)])
        E_fun = LinearInterpolation(model.xgrid, model_sol.E,  extrapolation_bc=Line())
        S_fun = LinearInterpolation(model.xgrid, model_sol.SE, extrapolation_bc=Line())
        gaps  = cumulative_value_gap(model_sim, fixed_parameters[1], S_fun, E_fun, wbar)

        param0 = vcat(vec(model_parameters)[1:16], 0.0)
        sol0 = solve_model(search_model_from_vector(param0, fixed_parameters, global_parameters),
                           flag_print_iter=flag_print_sol_iter)
        sol0.conv || println("Model with βs = 0 did not converge")
        E0_fun = LinearInterpolation(model.xgrid, sol0.E,  extrapolation_bc=Line())
        S0_fun = LinearInterpolation(model.xgrid, sol0.SE, extrapolation_bc=Line())
        gaps0  = cumulative_value_gap(model_sim, fixed_parameters[1], S0_fun, E0_fun, wbar)
        rename!(gaps0, :cum_gap => :cum_gap0, :prop_neg_gap => :prop_neg_gap0)

        # LEFT joins, so careers that are never self-employed stay in the benchmark
        # sample: `gaps` has one row per worker with at least one self-employment month,
        # and an inner join would drop every other worker from all benchmark statistics
        # (lifetime income, inequality, and the mean hourly income that scales every EV).
        # For those workers the gap columns are `missing`; the low-value shares and the
        # subsistence share are averaged over workers with self-employment months
        # (`skipmissing` in main_lifetime.jl and main_counterfactual.jl).
        model_sim = leftjoin(model_sim, gaps, on=:id, order=:left)
        model_sim = leftjoin(model_sim, gaps0, on=:id, order=:left)
        model_sim.subsistence = model_sim.cum_gap .< 0   # missing for never-self-employed workers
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

    # The weights are the state shares of participants, `mom_model[2:4]` (u, e, se);
    # `mom_model[1]` is the non-participation rate (see `compute_moments_model`), so it
    # does not belong here. This feeds only the `welfare` column and row 26 of the
    # `outcomes_*.txt` files; the welfare reported in the paper comes from
    # `welfare_measure` below.
    welfare[1] = mom_model[2] * _temp_1 +
                 mom_model[3] * _temp_2 +
                 mom_model[4] * _temp_3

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

    return (stats=mom_model, modsol=model_sol, data=model_sim,
            welfare_ex_ante=ex_ante_welfare(model, model_sol.U), U=model_sol.U)
    #return model_sim

end

# Ex-ante welfare, measured BEFORE the participation decision, so that it is defined on the
# same population in every scenario (the welfare measure above conditions on
# participants, whose composition changes when self-employment is removed).
#
# A worker draws the flow value of non-market activity z ~ Q and participates
# iff z <= ρU. Non-participation is worth z/ρ, participation is worth U (every
# career starts in unemployment). Ex-ante welfare is therefore
#
#     W = E[ max{ z/ρ , U } ].
#
# In the code Q = Exponential(1/γ) (see `src/model_type.jl`), an exponential
# with MEAN θ = 1/γ, so P(z > a) = exp(-a/θ) and E[z·1{z > a}] = exp(-a/θ)(a + θ):
#
#     W = U·(1 - exp(-ρU/θ)) + (1/ρ)·exp(-ρU/θ)·(ρU + θ)
#       = U + (θ/ρ)·exp(-ρU/θ).
#
# exp(-ρU/θ) is the non-participation rate, `NPrate` in `solve_model`.
function ex_ante_welfare(m::SearchModel, U::Float64)
    θ = 1.0 / m.γ
    return U + (θ / m.ρ) * exp(-m.ρ * U / θ)
end

# Equivalent variation in flow income (US$ per hour) of moving from the benchmark to a scenario.
# Adding a constant flow Δ to income in EVERY state (unemployment, wage
# employment, self-employment and non-participation) raises every value
# function by Δ/ρ and changes no decision, so the flow transfer that makes a
# benchmark worker exactly as well off as in the scenario is
#
#     EV = ρ·(W_scenario - W_benchmark),
#
# with no need to re-solve the model. Negative values are losses.
equivalent_variation(W_scenario, W_benchmark, ρ) = ρ * (W_scenario - W_benchmark)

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
