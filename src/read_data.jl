function read_data()

    cross_section = readdlm("data/ecu_cross_section.txt", ',', Float64, skipstart=1)

    ## Columns
    # 1 women, 2 skilled, 3 lms_full, 4 hourly_income, 5 duration, 6 pct_income

    trans_matrix = readdlm("data/ecu_transition_matrix.txt", ',', Float64, skipstart=1)  

    ## Columns
    # 1 women, 2 skilled, 3 lms_full_t1, 4 lms_full_t2, 5 hourly_income, 6 pct_income

    cs_m_u = subset_data(cross_section, trans_matrix, 0.0, 0.0)
    cs_m_s = subset_data(cross_section, trans_matrix, 0.0, 1.0)
    cs_w_u = subset_data(cross_section, trans_matrix, 1.0, 0.0)
    cs_w_s = subset_data(cross_section, trans_matrix, 1.0, 1.0)

    return cs_m_u, cs_m_s, cs_w_u, cs_w_s 

end


# choose a subset of the data
function subset_data(cs, tm, gender_choice, skill_choice)

    subset_cross_section = cs[(cs[:, 1] .== gender_choice).&(cs[:, 2] .== skill_choice), 3:end]
    subset_trans_matrix = tm[(tm[:, 1] .== gender_choice).&(tm[:, 2] .== skill_choice), 3:end]

    return (cs = subset_cross_section, tm = subset_trans_matrix, num_per = size(subset_cross_section,1))

end

