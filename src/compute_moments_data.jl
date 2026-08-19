function compute_moments_data(db; perc_drop_obs = 0.1)

    mom = Vector{Float64}(undef, 31)

    # Cross section moments
    lms_full = db[1][:, 1]
    lms = db[1][lms_full .!= 0.0, 1]
    hourly_income = db[1][lms_full .!= 0.0, 2]
    duration = db[1][lms_full .!= 0.0, 3]
    pct_income = db[1][lms_full .!= 0.0, 4]
    med_income = db[1][lms_full .!= 0.0, 5]

    # Transition matrix moments
    lms_full_1 = db[2][:, 1]
    lms_full_2 = db[2][:, 2]
    lms_1 = db[2][(lms_full_1 .!= 0.0).&(lms_full_2 .!= 0.0), 1]
    lms_2 = db[2][(lms_full_1 .!= 0.0).&(lms_full_2 .!= 0.0), 2]
    hourly_income_1 = db[2][(lms_full_1 .!= 0.0).&(lms_full_2 .!= 0.0), 3]
    hourly_income_2 = db[2][(lms_full_1 .!= 0.0).&(lms_full_2 .!= 0.0), 4]
    pct_income_1 = db[2][(lms_full_1 .!= 0.0).&(lms_full_2 .!= 0.0), 5]
    g_hourly_income = (hourly_income_2./hourly_income_1).^(1.0/12.0) .- 1.0

    annual_tm = tab_cross_table(lms_1, lms_2, [1.0, 2.0, 3.0], [1.0, 2.0, 3.0], prop="rows")
    monthly_tm = annual_to_monthly(annual_tm)
    
    # Computing moments

    # Labor market states
    mom[1]   = mean(lms_full .== 0.0)
    mom[2:4] = tab_table(lms, [1.0, 2.0, 3.0])

    # Income employees
    mom[5]  = mean(hourly_income[lms .== 2.0]) 
    mom[6]  = std(hourly_income[lms .== 2.0])
    #mom[7]  = quantile(hourly_income[lms .== 2.0], 0.05)
    mom[7] = mean_bottom_percentile(hourly_income[lms .== 2.0], 0.05)

    # Income self-employed
    mom[8]  = mean(hourly_income[lms .== 3.0]) 
    mom[9]  = std(hourly_income[lms .== 3.0])
    #mom[10] = quantile(hourly_income[lms .== 3.0], 0.05)
    mom[10] = mean_bottom_percentile(hourly_income[lms .== 3.0], 0.05)

    # Duration unemployed
    mom[11] = mean(duration[lms .== 1.0]) 
    mom[12] = std(duration[lms .== 1.0])

    # Duration employed (in years)
    mom[13] = mean(duration[lms .== 2.0])/12
    mom[14] = std(duration[lms .== 2.0])/12

    # Duration self-employed (in years)
    mom[15] = mean(duration[lms .== 3.0])/12
    mom[16] = std(duration[lms .== 3.0])/12

    # Transition matrix
    mom[17:25] = transpose(monthly_tm)[:]

    # mom[26:28] = tab_cross_table(lms_1[(pct_income_1.==1.0).&(lms_1 .== 2.0)], 
    #                     lms_2[(pct_income_1.==1.0).&(lms_1 .== 2.0)], 
    #                     [2.0], [1.0, 2.0, 3.0], prop="rows")[:]

    # mom[29:31] = tab_cross_table(lms_1[(pct_income_1.==2.0).&(lms_1 .== 2.0)], 
    #                     lms_2[(pct_income_1.==2.0).&(lms_1 .== 2.0)], 
    #                     [2.0], [1.0, 2.0, 3.0], prop="rows")[:]

    # mom[32:34] = tab_cross_table(lms_1[(pct_income_1.==1.0).&(lms_1 .== 3.0)], 
    #                     lms_2[(pct_income_1.==1.0).&(lms_1 .== 3.0)], 
    #                     [3.0], [1.0, 2.0, 3.0], prop="rows")[:]

    # mom[35:37] = tab_cross_table(lms_1[(pct_income_1.==2.0).&(lms_1 .== 3.0)], 
    #                     lms_2[(pct_income_1.==2.0).&(lms_1 .== 3.0)], 
    #                     [3.0], [1.0, 2.0, 3.0], prop="rows")[:]

    mom[26] = mean(duration[(lms .== 2.0).&(med_income .== 1.0)])/12
    mom[27] = mean(duration[(lms .== 2.0).&(med_income .== 2.0)])/12

    mom[28] = mean(duration[(lms .== 3.0).&(med_income .== 1.0)])/12
    mom[29] = mean(duration[(lms .== 3.0).&(med_income .== 2.0)])/12


    mom[30] = mean(drop_percent_obs(g_hourly_income[(lms_1.==2.0).&(lms_2.==2.0)], perc_drop_obs))
    mom[31] = mean(drop_percent_obs(g_hourly_income[(lms_1.==3.0).&(lms_2.==3.0)], perc_drop_obs))

    return mom

end

# drop top and bottom percent of observations
function drop_percent_obs(xvec, perc)
    sorted_index = sortperm(xvec)
    nbot = Int(round(0.05*length(xvec)))
    ntop = Int(round((1.0-perc)*length(xvec)))
    trim_xvec = xvec[sort(sorted_index[nbot:ntop])]
    return trim_xvec
end

# Draw a random sample
function sample_draw(x::AbstractMatrix{T}) where T<:AbstractFloat

    draw = rand(1:size(x)[1], size(x)[1])
    return x[draw, :]

end

function bootstrap_variance_of_moments(db, niter = 500, rseed = 170678)

    Random.seed!(rseed)

    nmom = length(compute_moments_data(db))
    mom_boot = Matrix{Float64}(undef, nmom, niter)

    for i in 1:niter

    db_iter = (sample_draw(db.cs), sample_draw(db.tm))
    mom_boot[:, i] = compute_moments_data(db_iter)

    end

    mom_std = sqrt.(var(mom_boot, dims=2))

    mom_std, mom_boot

end

function compute_minimum_income(db; perc_drop_obs = 0.1)

    lms_full = db[1][:, 1]
    hourly_income = db[1][lms_full .!= 0.0, 2]

    return quantile(hourly_income, 0.05)

end