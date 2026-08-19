function life_time_income(simuldata, discrate, b; 
                            propt = 1.0, 
                            zero_income_unemployment = false)

    N = Int(maximum(simuldata.id))
    T = Int(maximum(simuldata.time))

    T2 = Int(T*propt) 
    tindex = simuldata.time[T-T2+1:T, 1] .- (T-T2) .- 1.0

    inc = reshape(simuldata.income, T, N)
    if zero_income_unemployment
        inc[inc .== b] .= 0.0
    end

    inc2 = inc[T-T2+1:T, :]

    discountmat = (1-(discrate*DT)).^repeat(tindex, 1, N)

    cross_sec_inc = sum(inc2.*discountmat, dims = 1)[:]

    return DataFrame(id = 1:N, lifetime_income = cross_sec_inc)

end

function cumulative_value_gap(simuldata, discrate)
    # 1. Calculate Average Value of Employment (V_EMP_Avg) for each time period
    # Filter for Employed workers (lmstate == 1)
    emp_data = simuldata[simuldata.lmstate .== 1, :]
    avg_val_emp = combine(groupby(emp_data, :time), :value => mean => :v_emp_avg)

    # 2. Filter for Self-Employed spells (lmstate == 2)
    se_data = simuldata[simuldata.lmstate .== 2, [:id, :time, :value]]

    # 3. Join with V_EMP_Avg to calculate the gap
    se_data = leftjoin(se_data, avg_val_emp, on=:time)
    
    # Gap = V_SE (current value) - V_EMP_Avg
    se_data.gap = se_data.value .- se_data.v_emp_avg
    se_data.negative_gap = (se_data.value .- se_data.v_emp_avg) .< 0.0

    # 4. Discount and Sum
    se_data.discounted_gap = se_data.gap .* ((1.0 - (discrate * DT)) .^ se_data.time)

    return combine(groupby(se_data, :id),
                   :discounted_gap => sum => :cum_gap,
                   :negative_gap => mean => :prop_neg_gap)
end