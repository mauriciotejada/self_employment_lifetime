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

# The benchmark is the value of a wage job at the mean accepted wage, E(w̄), as
# equation (12) of the paper states. Values are recomputed from the stored income
# with the interpolated value functions passed in, so the same simulated careers
# can be evaluated with the estimated value functions (Π^β, in which self-employment
# pays y + βs) or with the value functions of the model re-solved at βs = 0
# (Π^0, income only).
#   S_fun, E_fun : interpolants of S(·) and E(·) on the income grid
#   wbar         : mean accepted wage in the steady-state cross section
# Returns one row per worker with at least one self-employment month:
#   cum_gap      : discounted sum of S(y) − E(w̄) over self-employment months
#   prop_neg_gap : share of self-employment months with S(y) < E(w̄), i.e. Π_k
function cumulative_value_gap(simuldata, discrate, S_fun, E_fun, wbar)
    se_data = simuldata[simuldata.lmstate .== 2.0, [:id, :time, :income]]
    bench = E_fun(wbar)
    se_data.gap = S_fun.(se_data.income) .- bench
    se_data.negative_gap = se_data.gap .< 0.0
    se_data.discounted_gap = se_data.gap .* ((1.0 - (discrate * DT)) .^ se_data.time)
    return combine(groupby(se_data, :id),
                   :discounted_gap => sum => :cum_gap,
                   :negative_gap => mean => :prop_neg_gap)
end