"""
    solve_model(m::SearchModel;
    flag_print_iter::Bool = true,
    anderson_mixing::Bool = true)

TBW
"""
function solve_model(
    m::SearchModel;
    flag_print_iter::Bool = true,
    anderson_mixing::Bool = true,
    tol::Float64 = TOL   # stopping tolerance on the Bellman residual
)

    # Starting iteration parameters
    diff_val = 1
    count_iter = 1

    # Unpacking parameters
    @unpack λU, λE, λSE, δU, δE, δSE, ηE, ηSE, γ, Gdist, Rdist, Qdist, b, βs, ρ, xgrid, N = m

    # grids
    w = xgrid
    y = xgrid

    # Distributions (precompute once)
    Pr_G = discrete_probability(xgrid, Gdist)
    Pr_R = discrete_probability(xgrid, Rdist)
    
    # Precompute vectors for efficiency
    ones_N = ones(N)
    ηE_vals = ηE.(w)
    ηSE_vals = ηSE.(y)

    # Initial guess
    U_0 = b / ρ
    E_0 = w / ρ
    SE_0 = y / ρ
    
    # Anderson mixing parameters
    anderson_m = 3  # mixing depth
    anderson_history_V = Vector{Vector{Float64}}()
    anderson_history_G = Vector{Vector{Float64}}()
    
    while diff_val > tol

        # Update value functions with vectorized operations
        U_1 = ( b + λU * sum(max.(E_0, U_0 * ones_N) .* Pr_G) +
               δU * sum(max.(SE_0, U_0 * ones_N) .* Pr_R) ) / (ρ + λU + δU)

        # Vectorized computation for E and SE
        E_1 = Vector{Float64}(undef, N)
        SE_1 = Vector{Float64}(undef, N)
        
        for i in 1:N
            # Update value functions
            E_1[i] = (w[i] + λE * sum(max.(E_0, E_0[i] * ones_N) .* Pr_G) + ηE_vals[i] * U_0 + 
                     δE * sum(max.(SE_0, E_0[i] * ones_N) .* Pr_R) ) / (ρ + λE + δE + ηE_vals[i])

            # Flow payoff of self-employment is y + βs.
            SE_1[i] = (y[i] + βs + λSE * sum(max.(E_0, SE_0[i] * ones_N) .* Pr_G) + ηSE_vals[i] * U_0 + 
                    δSE * sum(max.(SE_0, SE_0[i] * ones_N) .* Pr_R)  ) / (ρ + λSE + δSE + ηSE_vals[i])
        end

        # diff_val is the Bellman residual max|T(V) − V| at the current guess, BEFORE mixing.
        # Measuring it after mixing instead (with simple mixing, (1 − STEP)·|T(V) − V| =
        # 0.25·|T(V) − V|) would stop the loop at an actual residual of 4·TOL, not TOL.
        diff_val = maximum([abs(U_1 - U_0); abs.(E_1 - E_0); abs.(SE_1 - SE_0)])

        # Note (audit 2026-11-22): as written, the Anderson branch below never runs. Its
        # history is filled only inside the branch, which requires a history of length 2
        # or more, so every iteration takes simple mixing with STEP. Activating it would
        # change the iteration path; the residual-based stopping rule above bounds the
        # accuracy of the result either way.
        if anderson_mixing

            # Combine solution vector for Anderson mixing
            V_new = [U_1; E_1; SE_1]
            V_old = [U_0; E_0; SE_0]
            
            # Anderson mixing acceleration (after 5 iterations)
            if count_iter >= 5 && length(anderson_history_V) >= 2
                # Apply Anderson mixing
                try
                    # Compute G(V) = V_new - V_old (fixed point residual)
                    G_current = V_new - V_old
                    
                    # Store history
                    push!(anderson_history_V, copy(V_old))
                    push!(anderson_history_G, copy(G_current))
                    
                    # Keep only last m iterations
                    if length(anderson_history_V) > anderson_m
                        anderson_history_V = anderson_history_V[end-anderson_m+1:end]
                        anderson_history_G = anderson_history_G[end-anderson_m+1:end]
                    end
                    
                    if length(anderson_history_V) >= 2
                        # Build matrices for Anderson mixing
                        m_hist = length(anderson_history_V) - 1
                        ΔV = hcat([anderson_history_V[i+1] - anderson_history_V[i] for i in 1:m_hist]...)
                        ΔG = hcat([anderson_history_G[i+1] - anderson_history_G[i] for i in 1:m_hist]...)
                        
                        # Solve least squares problem
                        if rank(ΔG) == size(ΔG, 2)  # Full rank check
                            γ_coeff = -(ΔG \ G_current)
                            
                            # Anderson update
                            V_anderson = V_old + G_current + ΔV * γ_coeff + ΔG * γ_coeff
                            
                            # Extract components
                            U_0 = V_anderson[1] 
                            E_0 = V_anderson[2:N+1]
                            SE_0 = V_anderson[N+2:end]
                        else
                            # Fallback to simple mixing
                            U_0 = STEP * U_1 + (1 - STEP) * U_0
                            E_0 = STEP * E_1 + (1 - STEP) * E_0
                            SE_0 = STEP * SE_1 + (1 - STEP) * SE_0
                        end
                    else
                        # Simple mixing for first few iterations
                        U_0 = STEP * U_1 + (1 - STEP) * U_0
                        E_0 = STEP * E_1 + (1 - STEP) * E_0
                        SE_0 = STEP * SE_1 + (1 - STEP) * SE_0
                    end
                catch
                    # Fallback to simple mixing if Anderson fails
                    U_0 = STEP * U_1 + (1 - STEP) * U_0
                    E_0 = STEP * E_1 + (1 - STEP) * E_0
                    SE_0 = STEP * SE_1 + (1 - STEP) * SE_0
                end
            else
                # Simple mixing for first few iterations or when Anderson is not ready
                U_0 = STEP * U_1 + (1 - STEP) * U_0
                E_0 = STEP * E_1 + (1 - STEP) * E_0
                SE_0 = STEP * SE_1 + (1 - STEP) * SE_0
            end

        else

            # Simple mixing for first few iterations or when Anderson is not ready
            U_0 = STEP * U_1 + (1 - STEP) * U_0
            E_0 = STEP * E_1 + (1 - STEP) * E_0
            SE_0 = STEP * SE_1 + (1 - STEP) * SE_0

        end

        # Update iteration counter
        count_iter += 1

        # Check convergence: diff_val (the residual before mixing) is computed above.

        # Print iteration
        if flag_print_iter
            println("Convergence criteria: $diff_val")
        end

        # Break if maximum iterations is reached
        if count_iter > MAX_ITER
            println("Maximum iterations reached")
            flag_convergence = false
            return (conv=flag_convergence, iterations=count_iter)
        end

    end

    if isnan(diff_val) == 1
        flag_convergence = false
    else
        flag_convergence = true
    end

    return (U=U_0, E=E_0, SE=SE_0, NPrate = 1.0-cdf(Qdist, ρ*U_0), grid=xgrid, N=N,
        conv=flag_convergence, iterations=count_iter)
        
end # function solve_model


