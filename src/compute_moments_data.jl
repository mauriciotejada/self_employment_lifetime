# 34 moments. The transition matrix (rows 17-25) and the income growth of stayers
# (rows 30-31) are the ANNUAL objects the rotating panel observes. Rows 32-34 are
# the income changes of workers who move between wage employment and self-employment,
# which identify the non-pecuniary value βs.
function compute_moments_data(db; top_trim::Float64 = TOP_TRIM,
                              split26::Symbol = :separations,   # see rows 26-29
                              urow::Symbol = :spells,           # see rows 17-19
                              detrend::Bool = true)             # see rows 30-34

    mom = Vector{Float64}(undef, 34)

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
    search_weeks_2 = db[2][(lms_full_1 .!= 0.0).&(lms_full_2 .!= 0.0), 6]   # p33 at t2 (99999999 = missing)
    g_hourly_income = hourly_income_2 ./ hourly_income_1 .- 1.0   # annual growth

    annual_tm = tab_cross_table(lms_1, lms_2, [1.0, 2.0, 3.0], [1.0, 2.0, 3.0], prop="rows")

    # Computing moments

    # Labor market states
    mom[1]   = mean(lms_full .== 0.0)
    mom[2:4] = tab_table(lms, [1.0, 2.0, 3.0])

    # Mean and SD of income below the 99.9th percentile of the state (`top_trim` = TOP_TRIM),
    # as in the model (compute_moments_model.jl). Untrimmed, the top 0.1% (10-35 workers per
    # type and state) raised the SD of self-employment income by 12-32% and of wages by 4-11%,
    # and the means by 1-3%. The bottom-5% means (rows 7, 10) use every observation.
    y_e  = trim_top(hourly_income[lms .== 2.0], top_trim)
    y_se = trim_top(hourly_income[lms .== 3.0], top_trim)

    # Income employees
    mom[5]  = mean(y_e)
    mom[6]  = std(y_e)
    #mom[7]  = quantile(hourly_income[lms .== 2.0], 0.05)
    mom[7] = mean_bottom_percentile(hourly_income[lms .== 2.0], 0.05)

    # Income self-employed
    mom[8]  = mean(y_se)
    mom[9]  = std(y_se)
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

    # Transition matrix (annual, conditional on participation at both dates)
    mom[17:25] = transpose(annual_tm)[:]

    # The unemployment row is measured in SPELLS. 80% of the workers unemployed at both
    # interviews have searched for less than a year at the second (Data/scripts/check_p33_panel.R):
    # they are new spells after a short job or a period out of the labor force, which the model
    # does not produce, so the raw u->u cell would make the model slow its exits from unemployment.
    #   row 17: still in the same search a year later, i.e. unemployed at t2 with p33 >= 52 weeks,
    #           among the unemployed at t1 (model: unemployed at t with duration >= 12 months);
    #   rows 18-19: shares in wage employment and in self-employment among the unemployed at t1
    #           who work at t2 (complements; each carries half the weight of one row).
    # The exit rate itself is pinned by row 17 and the search durations (rows 11-12), which agree
    # with a constant hazard (pooled: 6% still searching after a year; 4.4-month mean search
    # implies 6.5%). The hidden unemployed (condact 8) are asked no p33 and count as not still
    # searching. `urow = :transitions` returns the raw u->u, u->e, u->s (untargeted report).
    if urow == :spells
        u1 = lms_1 .== 1.0
        mom[17] = mean((lms_2[u1] .== 1.0) .& (search_weeks_2[u1] .>= 52.0) .& (search_weeks_2[u1] .< 9.9e7))
        w2 = u1 .& (lms_2 .!= 1.0)
        mom[18] = mean(lms_2[w2] .== 2.0)
        mom[19] = mean(lms_2[w2] .== 3.0)
    elseif urow != :transitions
        error("compute_moments_data: urow must be :spells or :transitions")
    end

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

    # Rows 26-29 are the ANNUAL SEPARATION RATES into unemployment of the employed and of the
    # self-employed below and above the median income of their state at the first interview
    # (pct_income_t1, within type x state), among participants
    # at both dates: Pr[u | e, low], Pr[u | e, high], Pr[u | s, low], Pr[u | s, high]. They identify
    # the income slope of the termination rates (eta_1) against its level, which rows 20 and 23
    # give on average. They replace the mean durations below and above the median: p45 measures
    # years in the OCCUPATION, which does not restart on moves between states or after
    # unemployment (Data/scripts/check_p45_movers.R), so its split by current income has no model
    # counterpart. `split26 = :durations` returns the old rows for the untargeted fit report.
    if split26 == :separations
        mom[26] = mean(lms_2[(lms_1 .== 2.0) .& (pct_income_1 .== 1.0)] .== 1.0)
        mom[27] = mean(lms_2[(lms_1 .== 2.0) .& (pct_income_1 .== 2.0)] .== 1.0)
        mom[28] = mean(lms_2[(lms_1 .== 3.0) .& (pct_income_1 .== 1.0)] .== 1.0)
        mom[29] = mean(lms_2[(lms_1 .== 3.0) .& (pct_income_1 .== 2.0)] .== 1.0)
    elseif split26 == :durations
        mom[26] = mean(duration[(lms .== 2.0).&(med_income .== 1.0)])/12
        mom[27] = mean(duration[(lms .== 2.0).&(med_income .== 2.0)])/12
        mom[28] = mean(duration[(lms .== 3.0).&(med_income .== 1.0)])/12
        mom[29] = mean(duration[(lms .== 3.0).&(med_income .== 2.0)])/12
    else
        error("compute_moments_data: split26 must be :separations or :durations")
    end


    # Positive hourly income at both dates (the panel file carries sentinel values for
    # missing income, e.g. of the unemployed).
    valid = (hourly_income_1 .> 0.0) .& (hourly_income_2 .> 0.0) .&
            (hourly_income_1 .< 9.9e7) .& (hourly_income_2 .< 9.9e7)
    dlog = log.(hourly_income_2 ./ hourly_income_1)

    # Stayers' income growth is the MEAN CHANGE IN LOG hourly income, untrimmed, exactly as in
    # the model (compute_moments_model.jl). A mean growth RATIO trimmed at the bottom 5% and
    # top 10% is not used: trimming the model moment the same way is not an
    # option, since only 5-18% of simulated stayers change income within a year, so the top-10%
    # trim removes them and the moment is 0 whatever the parameters; and an untrimmed ratio is
    # not an option either, since measurement error inflates the mean of a ratio (Jensen), and
    # the untrimmed data means are 15-23% (E) and 55-70% (SE). Measurement error that is
    # independent across the two interviews cancels in the mean log change (a 1% trim moves
    # it by at most 0.5 points).
    # Income changes are net of the aggregate trend. Between
    # the interviews (2021-22, 2022-23) the mean log income of everyone in a state rose by 1-5% (E)
    # and 10-12% (SE), the post-COVID recovery; the model is stationary. Stayers' changes are net of
    # the change in their state's mean log income; movers' changes are net of the average change of
    # the two states (the stationary gap between the states taken as its average over the two
    # dates). The same correction is applied to the simulated cross sections, where the change is
    # about 0.001. `detrend = false` returns the raw changes.
    ok1 = (hourly_income_1 .> 0.0) .& (hourly_income_1 .< 9.9e7)
    ok2 = (hourly_income_2 .> 0.0) .& (hourly_income_2 .< 9.9e7)
    trend(s) = detrend ? mean(log.(hourly_income_2[ok2 .& (lms_2 .== s)])) - mean(log.(hourly_income_1[ok1 .& (lms_1 .== s)])) : 0.0
    tr_e = trend(2.0); tr_s = trend(3.0); tr_m = 0.5 * (tr_e + tr_s)

    mom[30] = mean(dlog[valid .& (lms_1 .== 2.0) .& (lms_2 .== 2.0)]) - tr_e
    mom[31] = mean(dlog[valid .& (lms_1 .== 3.0) .& (lms_2 .== 3.0)]) - tr_s

    # Movers between wage employment (2) and self-employment (3)
    # between the two interviews, with positive hourly income at both dates.
    mask_es = valid .& (lms_1 .== 2.0) .& (lms_2 .== 3.0)
    mask_se = valid .& (lms_1 .== 3.0) .& (lms_2 .== 2.0)
    mom[32] = mean(dlog[mask_es] .- tr_m .< 0.0)   # share of E->S movers with an income cut (net of trend)
    mom[33] = median(dlog[mask_es]) - tr_m         # median dlog income, E->S movers (net of trend)
    mom[34] = median(dlog[mask_se]) - tr_m         # median dlog income, S->E movers (net of trend)

    return mom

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