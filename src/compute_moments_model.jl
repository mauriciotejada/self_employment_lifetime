# 34 moments, with the transitions (rows 17-25) and the income growth of stayers
# (rows 30-31) measured between simulated cross sections TWELVE months apart, the
# horizon at which the panel observes them. Time aggregation is therefore part of
# the model moment: a worker who leaves and re-enters a state within the year is a
# stayer here as in the data. Rows 32-34 are the income changes of E<->SE movers
# over the year.
#
# The moments are the AVERAGE over NWIN (= 5) pairs of cross sections
# (t_end, t_end - 12) with t_end = NPER, NPER-12, ..., NPER-12*(NWIN-1), i.e. the
# last five years of the simulated careers, where the state distribution is
# invariant (the paper, Section 3.2: "cross-sections taken 12 months apart over the
# portion of the horizon in which the distribution of labor market states has
# become invariant"). With a single pair the transition probabilities out of
# unemployment (about 500 unemployed among 15,000 careers) had a simulation
# standard deviation of 0.02 and, with their weights, made the loss at a fixed
# parameter vector vary by 13-35% across seeds; Nelder-Mead then converged to the
# seed's lucky draw. Averaging over five pairs costs nothing in simulation time
# and divides that variance by about five.
#
# `dcol` picks the duration column, `:duration` (targeted: job tenure in wage
# employment, time in self-employment) or `:duration_alt` (the opposite convention,
# from simulate_model_participants(...; alt_duration = true)), so that the
# untargeted duration moments use exactly the same definitions as the targeted ones.
function compute_moments_model(sim_panel::DataFrame, NPrate; nwin::Int = NWIN, dcol::Symbol = :duration,
                               top_trim::Float64 = TOP_TRIM,     # see moments_at_window
                               split26::Symbol = :separations,   # rows 26-29, see moments_at_window
                               urow::Symbol = :spells,           # rows 17-19
                               detrend::Bool = true)             # rows 30-34
    mom = zeros(Float64, 34)
    for k in 0:(nwin - 1)
        mom .+= moments_at_window(sim_panel, NPrate, NPER - 12 * k, dcol, top_trim, split26, urow, detrend)
    end
    return mom ./ nwin
end

function moments_at_window(sim_panel::DataFrame, NPrate, t_end::Int, dcol::Symbol = :duration,
                           top_trim::Float64 = TOP_TRIM, split26::Symbol = :separations,
                           urow::Symbol = :spells, detrend::Bool = true)

    # Initialize vector of moments
    mom = Vector{Float64}(undef, 34)
    
    # Prepare simulated data - more efficient extraction
    final_data = @view sim_panel[sim_panel.time .== t_end, :]
    lagged_data = @view sim_panel[sim_panel.time .== t_end - 12, :]   # annual lag
    
    # Extract columns directly as vectors
    lms = final_data.lmstate
    lms_l = lagged_data.lmstate
    income = final_data.income
    income_l = lagged_data.income 
    duration = final_data[!, dcol]

    # The growth ratio `income_growth` (rows 30-31) is replaced by the mean log change
    # on the stayer subsets, below.

    # Create boolean masks for efficiency (avoiding repeated filtering)
    mask_u = lms .== 0.0
    mask_e = lms .== 1.0  
    mask_se = lms .== 2.0
    mask_e_l = lms_l .== 1.0
    mask_se_l = lms_l .== 2.0

    # Extract state-specific data using views
    income_e = @view income[mask_e]
    duration_e = @view duration[mask_e]
    income_se = @view income[mask_se] 
    duration_se = @view duration[mask_se]
    duration_u = @view duration[mask_u]
    
    # Compute quantiles only if data exists
    if !isempty(income_e)
        q_e = qtl2(collect(income_e))  
    else
        q_e = Int64[]
    end

    if !isempty(income_se)
        q_se = qtl2(collect(income_se))  
    else
        q_se = Int64[]
    end

    
    # ---- Compute moments ----
    # Labor market states
    mom[1] = NPrate
    mom[2:4] = tab_table(collect(lms), [0.0, 1.0, 2.0])
    
    # 1: non participation rate
    # 2: unemployment rate
    # 3: employment rate
    # 4: self-employment rate

    # Income - using pre-computed views
    # Mean and SD below the 99.9th percentile of the state (`top_trim`), exactly as in
    # the data (compute_moments_data.jl). Rows 7 and 10 use every observation.
    # counterfactual_experiments passes top_trim = 0.0, so the scenario outputs keep the
    # untrimmed mean and SD.
    if !isempty(income_e)
        y_e = trim_top(income_e, top_trim)
        mom[5] = mean(y_e)
        mom[6] = std(y_e)
        mom[7] = mean_bottom_percentile(collect(income_e), 0.05) # 5th percentile E
    else
        mom[5] = NaN64
        mom[6] = NaN64
        mom[7] = NaN64
    end

    if !isempty(income_se)
        y_se = trim_top(income_se, top_trim)
        mom[8] = mean(y_se)
        mom[9] = std(y_se)
        mom[10] = mean_bottom_percentile(collect(income_se), 0.05) # 5th percentile SE
    else
        mom[8] = NaN64
        mom[9] = NaN64
        mom[10] = NaN64
    end

    # 5: mean income employed
    # 6: std income employed
    # 7: 5th percentile income employed
    # 8: mean income self-employed
    # 9: std income self-employed
    # 10: 5th percentile income self-employed

    # Duration - using pre-computed views
    if !isempty(duration_u)
        mom[11] = mean(duration_u)
        mom[12] = std(duration_u)
    else
        mom[11] = NaN64
        mom[12] = NaN64
    end

    if !isempty(duration_e)
        mom[13] = mean(duration_e)/12
        mom[14] = std(duration_e)/12
    else
        mom[13] = NaN64
        mom[14] = NaN64
    end

    if !isempty(duration_se)
        mom[15] = mean(duration_se)/12
        mom[16] = std(duration_se)/12
    else
        mom[15] = NaN64
        mom[16] = NaN64
    end

    # 11: mean duration unemployed
    # 12: std duration unemployed
    # 13: mean duration employed (in years)
    # 14: std duration employed (in years)
    # 15: mean duration self-employed (in years)
    # 16: std duration self-employed (in years)

    # Transition matrix
    mom[17:25] = transpose(tab_cross_table(collect(lms_l), collect(lms), [0.0, 1.0, 2.0],[0.0, 1.0, 2.0], prop="rows"))[:]

    # Unemployment row in spells, as in the data (compute_moments_data.jl, where the
    # reasons are given). Row 17: unemployed twelve months
    # earlier and still in that spell (the duration counter is 0 in the first month of a spell, so
    # duration >= 12); rows 18-19: shares in E and in SE among those unemployed twelve months
    # earlier who work now. `urow = :transitions` keeps the raw cells.
    if urow == :spells
        u_l = lms_l .== 0.0
        mom[17] = any(u_l) ? mean((@view(lms[u_l]) .== 0.0) .& (@view(final_data.duration[u_l]) .>= 12.0)) : NaN64
        w_now = u_l .& (lms .!= 0.0)
        mom[18] = any(w_now) ? mean(@view(lms[w_now]) .== 1.0) : NaN64
        mom[19] = any(w_now) ? mean(@view(lms[w_now]) .== 2.0) : NaN64
    elseif urow != :transitions
        error("compute_moments_model: urow must be :spells or :transitions")
    end
    
    # 17: transitions u-u
    # 18: transitions u-e
    # 19: transitions u-se
    # 20: transitions e-u
    # 21: transitions e-e
    # 22: transitions e-se
    # 23: transitions se-u
    # 24: transitions se-e
    # 25: transitions se-se

    # Rows 26-29 are the annual separation rates into unemployment below and above the
    # median income of the state twelve months earlier, as in
    # the data (compute_moments_data.jl, where the reasons are given): Pr[u | e, low],
    # Pr[u | e, high], Pr[u | s, low], Pr[u | s, high]. The two cross sections are in id order,
    # as for rows 17-25. `split26 = :durations` gives the old duration split (untargeted report).
    if split26 == :separations
        for (r, st) in ((26, 1.0), (28, 2.0))
            ms_l = lms_l .== st
            if any(ms_l)
                med_l = median(@view income_l[ms_l])
                lo = ms_l .& (income_l .<= med_l)
                hi = ms_l .& (income_l .> med_l)
                mom[r]     = any(lo) ? mean(@view(lms[lo]) .== 0.0) : NaN64
                mom[r + 1] = any(hi) ? mean(@view(lms[hi]) .== 0.0) : NaN64
            else
                mom[r] = NaN64; mom[r + 1] = NaN64
            end
        end
    elseif split26 != :durations
        error("compute_moments_model: split26 must be :separations or :durations")
    # Mean duration by income quintiles
    elseif !isempty(income_e) && !isempty(q_e)
        q1_mask_e = q_e .== 1.0
        q2_mask_e = q_e .== 2.0
        mom[26] = any(q1_mask_e) ? mean(@view duration_e[q1_mask_e])/12 : NaN64
        mom[27] = any(q2_mask_e) ? mean(@view duration_e[q2_mask_e])/12 : NaN64
    else
        mom[26] = NaN64
        mom[27] = NaN64
    end

    if split26 == :separations
        # rows 28-29 set above
    elseif !isempty(income_se) && !isempty(q_se)
        q1_mask_se = q_se .== 1.0
        q2_mask_se = q_se .== 2.0
        mom[28] = any(q1_mask_se) ? mean(@view duration_se[q1_mask_se])/12 : NaN64
        mom[29] = any(q2_mask_se) ? mean(@view duration_se[q2_mask_se])/12 : NaN64
    else
        mom[28] = NaN64
        mom[29] = NaN64
    end

    # 26-29 (split26 = :separations, targeted): Pr[u|e,low], Pr[u|e,high], Pr[u|s,low], Pr[u|s,high]
    # 26-29 (split26 = :durations, reported only): mean E duration below / above the median,
    #        mean SE duration below / above the median (years)

    # Income growth - using pre-computed masks
    mask_ee = mask_e_l .& mask_e  # E to E transitions
    mask_sese = mask_se_l .& mask_se  # SE to SE transitions
    
    # Mean change in LOG income of stayers, as in the data (compute_moments_data.jl, where
    # the reasons are given), not the mean growth ratio. The logs are taken on the stayer
    # subsets only, where incomes are wages or self-employment incomes and so positive:
    # over the full cross section they would include unemployment income b, which can be
    # negative at trial parameters (DomainError, cf. the mover moments below).
    # Net of the change in the state's mean log income between the two cross sections
    # (movers: average of the two states), as in the data. In the stationary model the
    # change is about 0.001; it is subtracted so the definitions are identical.
    trend_m(st) = detrend ? mean(log.(@view income[lms .== st])) - mean(log.(@view income_l[lms_l .== st])) : 0.0
    tr_e = trend_m(1.0); tr_s = trend_m(2.0); tr_m = 0.5 * (tr_e + tr_s)
    mom[30] = any(mask_ee) ? mean(log.(income[mask_ee] ./ income_l[mask_ee])) - tr_e : NaN64    # E stayers
    mom[31] = any(mask_sese) ? mean(log.(income[mask_sese] ./ income_l[mask_sese])) - tr_s : NaN64  # SE stayers

    # 30: mean annual change in log income, employed at both dates (E to E)
    # 31: mean annual change in log income, self-employed at both dates (SE to SE)

    # Movers between wage employment (1) and self-employment (2) over the year. Incomes
    # are positive in both working states by construction (lognormal offers), so the log
    # ratio is taken on the mover subsets only: the unemployed carry income b, which is
    # unrestricted in sign during the optimization, and a transient b < 0 would make
    # log.(income ./ income_l) throw a DomainError over the full panel.
    mask_es = mask_e_l .& mask_se      # E at NPER-12, SE at NPER
    mask_se_e = mask_se_l .& mask_e    # SE at NPER-12, E at NPER
    dlog_es = log.(@view(income[mask_es]) ./ @view(income_l[mask_es]))
    dlog_se_e = log.(@view(income[mask_se_e]) ./ @view(income_l[mask_se_e]))
    mom[32] = isempty(dlog_es) ? NaN64 : mean(dlog_es .- tr_m .< 0.0)
    mom[33] = isempty(dlog_es) ? NaN64 : median(dlog_es) - tr_m
    mom[34] = isempty(dlog_se_e) ? NaN64 : median(dlog_se_e) - tr_m

    # 32: share of E->SE movers with an income cut
    # 33: median dlog income of E->SE movers
    # 34: median dlog income of SE->E movers
    
    # ---- Return moments ---- 
    return mom

end # function


