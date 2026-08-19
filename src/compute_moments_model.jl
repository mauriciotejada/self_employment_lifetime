function compute_moments_model(sim_panel::DataFrame, NPrate)

    # Initialize vector of moments
    mom = Vector{Float64}(undef, 31)
    
    # Prepare simulated data - more efficient extraction
    final_data = @view sim_panel[sim_panel.time .== NPER, :]
    lagged_data = @view sim_panel[sim_panel.time .== NPER-1, :]
    
    # Extract columns directly as vectors
    lms = final_data.lmstate
    lms_l = lagged_data.lmstate
    income = final_data.income
    income_l = lagged_data.income 
    duration = final_data.duration

    # Compute growth once
    income_growth = income ./ income_l .- 1.0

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
    if !isempty(income_e)
        mom[5] = mean(income_e)
        mom[6] = std(income_e)
        mom[7] = mean_bottom_percentile(collect(income_e), 0.05) # 5th percentile E
    else
        mom[5] = NaN64
        mom[6] = NaN64
        mom[7] = NaN64
    end

    if !isempty(income_se)
        mom[8] = mean(income_se)
        mom[9] = std(income_se)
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
    
    # 17: transitions u-u
    # 18: transitions u-e
    # 19: transitions u-se
    # 20: transitions e-u
    # 21: transitions e-e
    # 22: transitions e-se
    # 23: transitions se-u
    # 24: transitions se-e
    # 25: transitions se-se

    # Mean duration by income quintiles
    if !isempty(income_e) && !isempty(q_e)
        q1_mask_e = q_e .== 1.0
        q2_mask_e = q_e .== 2.0
        mom[26] = any(q1_mask_e) ? mean(@view duration_e[q1_mask_e])/12 : NaN64
        mom[27] = any(q2_mask_e) ? mean(@view duration_e[q2_mask_e])/12 : NaN64
    else
        mom[26] = NaN64
        mom[27] = NaN64
    end

    if !isempty(income_se) && !isempty(q_se)
        q1_mask_se = q_se .== 1.0
        q2_mask_se = q_se .== 2.0
        mom[28] = any(q1_mask_se) ? mean(@view duration_se[q1_mask_se])/12 : NaN64
        mom[29] = any(q2_mask_se) ? mean(@view duration_se[q2_mask_se])/12 : NaN64
    else
        mom[28] = NaN64
        mom[29] = NaN64
    end

    # 26: mean duration employed Q1 (in years)
    # 27: mean duration employed Q2 (in years)
    # 28: mean duration self-employed Q1 (in years)
    # 29: mean duration self-employed Q2 (in years)

    # Income growth - using pre-computed masks
    mask_ee = mask_e_l .& mask_e  # E to E transitions
    mask_sese = mask_se_l .& mask_se  # SE to SE transitions
    
    mom[30] = any(mask_ee) ? mean(@view income_growth[mask_ee]) : NaN64  # Growth E
    mom[31] = any(mask_sese) ? mean(@view income_growth[mask_sese]) : NaN64  # Growth SE

    # 30: mean income growth employed (E to E)
    # 31: mean income growth self-employed (SE to SE)
    
    # ---- Return moments ---- 
    return mom

end # function


