# Draws `n` offers from `dist` and redraws every offer the worker would reject
# out of unemployment, i.e. every draw x with value(x) < U. The result is a sample
# from the offer distribution truncated at the reservation value, which is the
# income distribution of workers who have just accepted a job out of unemployment.
function draw_accepted_offers(dist, value, U, n::Int; max_rounds::Int = 10_000)
    draws = rand(dist, n)
    rejected = findall(value.(draws) .< U)
    rounds = 0
    while !isempty(rejected)
        rounds += 1
        rounds > max_rounds && error("draw_accepted_offers: no acceptable offer after $max_rounds rounds; " *
                                     "the acceptance probability is (numerically) zero.")
        draws[rejected] .= rand(dist, length(rejected))
        rejected = rejected[value.(draws[rejected]) .< U]
    end
    return draws
end

function simulate_model_participants(
    m::SearchModel,
    sol::NamedTuple;
    num_individuals::Int = NIND,
    flag_seed::Bool = true,
    initial_state = "U",
    sim_seed::Int = MY_SEED,
    alt_duration::Bool = false   # also return `duration_alt` (see the end of the function)
)

    # Set seed. `sim_seed` defaults to MY_SEED, so every existing call is unchanged;
    # the keyword is for diagnostics of simulation noise.
    if flag_seed
        Random.seed!(sim_seed)
    end

    # Unpacking parameters
    @unpack λU, λE, λSE, δU, δE, δSE, ηE, ηSE, Gdist, Rdist, b, ρ, xgrid, N = m

    # Interpolating value functions
    U = sol.U
    E = LinearInterpolation(xgrid, sol.E, extrapolation_bc=Line())
    SE = LinearInterpolation(xgrid, sol.SE, extrapolation_bc=Line())

    # Distributions
    GT = truncated(Gdist, xgrid[1], xgrid[N])
    RT = truncated(Rdist, xgrid[1], xgrid[N])

    # Initialize arrays
    EE = Matrix{Float64}(undef, num_individuals, NPER) # labor market state
    DE = Matrix{Float64}(undef, num_individuals, NPER) # change in labor market state
    WW = Matrix{Float64}(undef, num_individuals, NPER) # wages/earningns
    DD = Matrix{Float64}(undef, num_individuals, NPER) # ongoing duration
    VV = Matrix{Float64}(undef, num_individuals, NPER) # value function

    # Labor market status
    # 0: Unemployed
    # 1: Employed
    # 2: Self-employed 

    # initial state
    if initial_state == "U"
        EE[:, 1] .= 0.0
        DE[:, 1] .= 0.0
        WW[:, 1] .= b
        DD[:, 1] .= 0.0
        VV[:, 1] .= U
    # Initial draws for the "E" and "SE" starts are screened with the same acceptance
    # rule used for offers received in unemployment (E(w) >= U, SE(y) >= U), so the
    # starting cohort excludes jobs and businesses no worker in the model would accept
    # out of unemployment. The "U" branch needs no such screen.
    elseif initial_state == "E"
        EE[:, 1] .= 1.0
        DE[:, 1] .= 0.0
        wages_init = draw_accepted_offers(GT, E, U, num_individuals)
        WW[:, 1] .= wages_init
        DD[:, 1] .= 0.0
        VV[:, 1] .= E.(wages_init)
    elseif initial_state == "SE"
        EE[:, 1] .= 2.0
        DE[:, 1] .= 0.0
        wages_init = draw_accepted_offers(RT, SE, U, num_individuals)
        WW[:, 1] .= wages_init
        DD[:, 1] .= 0.0
        VV[:, 1] .= SE.(wages_init)
    else
        error("Invalid initial state specified.")
    end

    # Vectorized simulation - process all individuals simultaneously
    for t in 2:NPER
        
        # Generate all random numbers at once
        shocks = rand(num_individuals)
        offers_G = rand(GT, num_individuals)
        offers_R = rand(RT, num_individuals)
        
        # Get current state vectors
        state_prev = @view EE[:, t-1]
        wage_prev = @view WW[:, t-1] 
        duration_prev = @view DD[:, t-1]
        
        # Initialize current state as previous (no change default)
        EE[:, t] .= state_prev
        WW[:, t] .= wage_prev
        DD[:, t] .= duration_prev .+ 1.0
        DE[:, t] .= 0.0
        VV[:, t] .= @view VV[:, t-1]
        
        # Unemployed (state 0) transitions
        unemployed = state_prev .== 0.0
        if any(unemployed)
            u_shocks = shocks[unemployed]
            
            # Job offers from employment 
            job_offer = u_shocks .<= λU * DT
            if any(job_offer)
                u_indices = findall(unemployed)
                job_indices = u_indices[job_offer]
                accept = E.(offers_G[job_indices]) .>= U
                
                accepted_indices = job_indices[accept]
                EE[accepted_indices, t] .= 1.0
                WW[accepted_indices, t] .= offers_G[accepted_indices] 
                DD[accepted_indices, t] .= 0.0
                DE[accepted_indices, t] .= 1.0
                VV[accepted_indices, t] .= E.(WW[accepted_indices, t])
            end
            
            # Self-employment offers
            se_offer = (u_shocks .> λU * DT) .& (u_shocks .<= λU * DT + δU * DT)
            if any(se_offer)
                u_indices = findall(unemployed) 
                se_indices = u_indices[se_offer]
                accept = SE.(offers_R[se_indices]) .>= U
                
                accepted_indices = se_indices[accept]
                EE[accepted_indices, t] .= 2.0
                WW[accepted_indices, t] .= offers_R[accepted_indices]
                DD[accepted_indices, t] .= 0.0 
                DE[accepted_indices, t] .= 1.0
                VV[accepted_indices, t] .= SE.(WW[accepted_indices, t])
            end
        end
        
        # Employed (state 1) transitions
        employed = state_prev .== 1.0
        if any(employed)
            e_indices = findall(employed)
            e_wages = wage_prev[employed]
            e_shocks = shocks[employed]
            
            # Job destruction
            destroy = e_shocks .<= ηE.(e_wages) .* DT
            if any(destroy)
                destroyed_indices = e_indices[destroy]
                EE[destroyed_indices, t] .= 0.0
                WW[destroyed_indices, t] .= b
                DD[destroyed_indices, t] .= 0.0
                DE[destroyed_indices, t] .= 1.0
                VV[destroyed_indices, t] .= U
            end
            
            # Transition to self-employment
            to_se = (e_shocks .> ηE.(e_wages) .* DT) .& 
                    (e_shocks .<= ηE.(e_wages) .* DT .+ δE * DT)
            if any(to_se)
                se_indices = e_indices[to_se]
                current_values = E.(e_wages[to_se])
                accept = SE.(offers_R[se_indices]) .>= current_values
                
                accepted_indices = se_indices[accept]
                EE[accepted_indices, t] .= 2.0
                WW[accepted_indices, t] .= offers_R[accepted_indices]
                DD[accepted_indices, t] .= 0.0
                DE[accepted_indices, t] .= 1.0 
                VV[accepted_indices, t] .= SE.(WW[accepted_indices, t])
            end
            
            # Job-to-job mobility 
            job_move = (e_shocks .> ηE.(e_wages) .* DT .+ δE * DT) .&
                       (e_shocks .<= ηE.(e_wages) .* DT .+ δE * DT .+ λE * DT)
            if any(job_move)
                move_indices = e_indices[job_move]
                current_values = E.(e_wages[job_move])
                accept = E.(offers_G[move_indices]) .>= current_values
                
                accepted_indices = move_indices[accept]
                EE[accepted_indices, t] .= 1.0
                WW[accepted_indices, t] .= offers_G[accepted_indices]
                # A job-to-job move is a change of employer, so the wage-employment duration
                # RESETS (job tenure). The time-in-wage-employment alternative is `duration_alt`.
                DD[accepted_indices, t] .= 0.0
                DE[accepted_indices, t] .= 1.0
                VV[accepted_indices, t] .= E.(WW[accepted_indices, t])
            end
        end
        
        # Self-employed (state 2) transitions  
        self_employed = state_prev .== 2.0
        if any(self_employed)
            se_indices = findall(self_employed)
            se_wages = wage_prev[self_employed]
            se_shocks = shocks[self_employed]
            
            # Exit to unemployment
            exit_u = se_shocks .<= ηSE.(se_wages) .* DT
            if any(exit_u)
                exit_indices = se_indices[exit_u]
                EE[exit_indices, t] .= 0.0
                WW[exit_indices, t] .= b
                DD[exit_indices, t] .= 0.0
                DE[exit_indices, t] .= 1.0
                VV[exit_indices, t] .= U
            end
            
            # Self-employment mobility
            se_move = (se_shocks .> ηSE.(se_wages) .* DT) .&
                      (se_shocks .<= ηSE.(se_wages) .* DT .+ δSE * DT)
            if any(se_move)
                move_indices = se_indices[se_move] 
                current_values = SE.(se_wages[se_move])
                accept = SE.(offers_R[move_indices]) .>= current_values
                
                accepted_indices = move_indices[accept]
                EE[accepted_indices, t] .= 2.0
                WW[accepted_indices, t] .= offers_R[accepted_indices]
                # Moving to a better self-employment activity does NOT reset the duration
                # (DD is left as is, unlike the wage-employment branch above). The self-employed
                # do not distinguish activities; they report how long they have been self-employed,
                # so the model counterpart is the time since the worker entered self-employment,
                # whatever the income changes within it. The activity-tenure alternative (reset
                # on every upgrade) is `duration_alt`.
                DE[accepted_indices, t] .= 1.0
                VV[accepted_indices, t] .= SE.(WW[accepted_indices, t])
            end
            
            # Transition to employment
            to_emp = (se_shocks .> ηSE.(se_wages) .* DT .+ δSE * DT) .&
                     (se_shocks .<= ηSE.(se_wages) .* DT .+ δSE * DT .+ λSE * DT)
            if any(to_emp)
                emp_indices = se_indices[to_emp]
                current_values = SE.(se_wages[to_emp])
                accept = E.(offers_G[emp_indices]) .>= current_values
                
                accepted_indices = emp_indices[accept]
                EE[accepted_indices, t] .= 1.0
                WW[accepted_indices, t] .= offers_G[accepted_indices]
                DD[accepted_indices, t] .= 0.0
                DE[accepted_indices, t] .= 1.0
                VV[accepted_indices, t] .= E.(WW[accepted_indices, t])
            end
        end
        
    end # loop over time

    time_index = collect(1:NPER)
    ind_index = collect(1:num_individuals)

    panel = DataFrame(
        time=repeat(time_index, num_individuals),
        id=transpose(repeat(ind_index, 1, NPER))[:],
        lmstate=transpose(EE)[:],
        chgstate=transpose(DE)[:],
        income=transpose(WW)[:],
        duration=transpose(DD)[:],
        value=transpose(VV)[:]
    )

    # `duration_alt` is the opposite convention within each state, for
    # reporting (not targeted). `duration` (targeted) is job tenure in wage employment (resets
    # on a job-to-job move) and time in the state in self-employment (no reset on an upgrade).
    # `duration_alt` is time in the state in wage employment and activity tenure in
    # self-employment (resets on an upgrade). Both reset on every change of state; they agree
    # in unemployment. Built from the state and move records, so the simulation is unchanged.
    # Off by default: one more column costs about 0.7 GB at 150,000 careers.
    if alt_duration
        DA = similar(DD)
        DA[:, 1] .= 0.0
        for t in 2:NPER
            for i in 1:num_individuals
                restart = (EE[i, t] != EE[i, t-1]) || (EE[i, t] == 2.0 && DE[i, t] == 1.0)
                DA[i, t] = restart ? 0.0 : DA[i, t-1] + 1.0
            end
        end
        panel.duration_alt = transpose(DA)[:]
    end

    return panel

end # function

