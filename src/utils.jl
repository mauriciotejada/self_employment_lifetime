# Funtion to compute a frequency table for a vector
function tab_table(x::Vector, levels::Vector; prop=true)

    # levels = unique(x)
    x = sort(x) # sorted input aligns with temp (lowest to highest)
    t = zeros(length(levels)) # vector for freqs
    # frequency for each value
    for i in 1:length(levels)
        t[i] = sum(x .== levels[i])
    end

    if prop
        return t / sum(t)
    else
        return t
    end

end

# Funtion to compute a two way frequency table for two vectors of the same size
function tab_cross_table(x::Vector, y::Vector, levelsx::Vector, levelsy::Vector; prop="none")

    #levelsx = unique(x)
    #levelsy = unique(y)

    t = zeros(length(levelsx), length(levelsy)) # vector for freqs
    # frequency for each value
    for i in 1:length(levelsx), j in 1:length(levelsy)
        t[i, j] = sum((x .== levelsx[i]) .& (y .== levelsy[j]))
    end

    if prop == "none"
        return t
    elseif prop == "cols"
        return t ./ sum(t, dims=1)
    elseif prop == "rows"
        return t ./ sum(t, dims=2)
    else
        return t ./ sum(t)
    end
end

# Recode a categorical vector
function recode(x, oldcodes, newcodes)

    # Usage  x_recoded = recode(x, old_codes, new_codes)
    N = length(oldcodes)
    out = copy(x)

    for i in 1:N
        out[x.==oldcodes[i]] .= newcodes[i]
    end

    return out
end


# SELIF(x,t) selects the elements of x for which t=1
# x: NxK matrix, t: Nx1 matrix of 0's and 1's
function selif(x::Vector, t::Vector)

    nx = length(x)
    nt = length(t)

    if nx != nt
        error("Size must agree")
    end

    ind = t .== 1

    xs = x[ind, :]

    return xs
end

function selif(x::Matrix, t::Vector)

    nx, kx = size(x)
    nt = length(t)

    if nx != nt
        error("Size must agree")
    end

    ind = t .== 1

    xs = x[ind, :]

    return xs
end

"""
    qtl4(x)

TBW
"""
function qtl4(x)

    p = [i / 4.0 for i = 1:3]
    qtl = quantile(x, p)

    xg = similar(x)

    xg[(x.<=qtl[1])] .= 1
    xg[(x.>qtl[1]).&(x.<=qtl[2])] .= 2
    xg[(x.>qtl[2]).&(x.<=qtl[3])] .= 3
    xg[(x.>qtl[3])] .= 4

    return xg

end

function qtl3(x)

    p = [i / 3.0 for i = 1:2]
    qtl = quantile(x, p)

    xg = similar(x)

    xg[(x.<=qtl[1])] .= 1
    xg[(x.>qtl[1]).&(x.<=qtl[2])] .= 2
    xg[(x.>qtl[2])] .= 3

    return xg

end

function qtl2(x)

    p = 1.0 / 2.0
    qtl = quantile(x, p)

    xg = similar(x)

    xg[(x.<=qtl)] .= 1
    xg[(x.>qtl)] .= 2

    return xg

end

function quartiles(x::Vector{Float64})
    # Sort the vector
    sorted_x = sort(x)
    
    # Compute quartiles
    Q1 = quantile(sorted_x, 0.25)
    Q2 = quantile(sorted_x, 0.50)
    Q3 = quantile(sorted_x, 0.75)
    
    # Function to categorize each observation
    function categorize_observation(value)
        if value <= Q1
            return 1.0
        elseif value <= Q2
            return 2.0
        elseif value <= Q3
            return 3.0
        else
            return 4.0
        end
    end
    
    # Categorize each observation
    categories = map(categorize_observation, x)
    
    return categories
end


function quartiles_by_group(x::Vector{Float64}, groups::Vector{Float64})
    # Unique groups
    unique_groups = unique(groups)
    
    # Initialize a vector for categories
    categories = Vector{Float64}(undef, length(x))
    
    # Loop through each group to compute quartiles and categorize observations
    for group in unique_groups
        # Filter x for the current group
        group_x = x[groups .== group]
        
        # Compute quartiles for the current group
        Q1 = quantile(group_x, 0.25)
        Q2 = quantile(group_x, 0.5)
        Q3 = quantile(group_x, 0.75)
        
        # Function to categorize each observation within the group
        function categorize_observation(value)
            if value <= Q1
                return 1.0
            elseif value <= Q2
                return 2.0
            elseif value <= Q3
                return 3.0
            else
                return 4.0
            end
        end
        
        # Categorize each observation in the current group
        group_categories = map(categorize_observation, group_x)
        
        # Assign categories back to the overall categories vector
        categories[groups .== group] = group_categories
    end
    
    return categories
end



# function life_time_income(simuldata, discrate;
#     dt=1 / 12, propt=1.0)

#     N = Int(maximum(simuldata.id))
#     T = Int(maximum(simuldata.time))

#     T2 = Int(T * propt)
#     tindex = simuldata.time[T-T2+1:T, 1] .- (T - T2) .- 1.0

#     cons = reshape(simuldata.consum, T, N)

#     cons2 = cons[T-T2+1:T, :]

#     discountmat = (1 - (discrate * dt)) .^ repeat(tindex, 1, N)

#     cross_sec_cons = sum(cons2 .* discountmat, dims=1)[:]

#     return cross_sec_cons

# end

function mean_bottom_percentile(x::Vector, percentile::Float64;
                               min_observations::Int = 1)
    
    # Check if vector is empty
    if isempty(x)
        return NaN64
    end
    
    # Remove missing values
    x_clean = collect(skipmissing(x))
    
    # Check if all values were missing
    if isempty(x_clean)
        return NaN64
    end
    
    # Check minimum observations requirement
    if length(x_clean) < min_observations
        return NaN64
    end
    
    # Calculate percentile threshold
    p_threshold = quantile(x_clean, percentile)
    
    # Get observations in bottom percentile
    bottom_pct = x_clean[x_clean .<= p_threshold]
        
    # Calculate mean
    result = mean(bottom_pct)
    
    return result
end

function inequality_ratio(x::Vector, top_pct::Float64, bottom_pct::Float64)
    
    # Remove missing values
    x_clean = collect(skipmissing(x))
    
    if isempty(x_clean)
        return NaN
    end
    
    # Calculate thresholds
    q_top = quantile(x_clean, top_pct)
    q_bottom = quantile(x_clean, bottom_pct)
    
    # Calculate means
    mean_top = mean(x_clean[x_clean .>= q_top])
    mean_bottom = mean(x_clean[x_clean .<= q_bottom])
    
    return mean_top / mean_bottom
end

function annual_to_monthly(TM::Matrix{T}; tol=1e-10) where T<:AbstractFloat
    # Check if matrix is square
    n, m = size(TM)
    if n != m
        throw(ArgumentError("Transition matrix must be square"))
    end
    
    # Check if T is a valid transition matrix (rows sum to 1)
    row_sums = sum(TM, dims=2)
    if !all(abs.(row_sums .- 1) .< tol)
        @warn "Input matrix rows don't sum to 1. This may not be a valid transition matrix."
    end
    
    # Perform eigendecomposition
    eigen_decomp = eigen(TM)
    U = eigen_decomp.vectors
    λ = eigen_decomp.values
    
    # Check for negative eigenvalues (shouldn't happen for valid transition matrices)
    if any(real(λ) .< -tol)
        @warn "Negative eigenvalues detected. Results may be complex."
    end
    
    # Compute D^(1/12)
    D_monthly = Diagonal(λ .^ (1/12))
    
    # Compute T^(1/12)
    TM_monthly = U * D_monthly * inv(U)
    
    # Clean up numerical errors
    if maximum(abs.(imag(TM_monthly))) < tol
        TM_monthly = real(TM_monthly)
    else
        @warn "Result has significant imaginary components. Matrix may not be valid."
        return TM_monthly
    end
    
    # Ensure non-negative entries (small negative values due to numerical errors)
    TM_monthly[(TM_monthly .< 0.0) .& (TM_monthly .> -tol)] .= 0.0

    # Normalize rows to sum to 1 (fixing numerical errors)
    row_sums_monthly = sum(TM_monthly, dims=2)
    TM_monthly = TM_monthly ./ row_sums_monthly

    return TM_monthly
end

function moving_average(x, window_size)
    n = length(x)
    smoothed = similar(x)
    for i in 1:n
        start_idx = max(1, i - window_size ÷ 2)
        end_idx = min(n, i + window_size ÷ 2)
        smoothed[i] = mean(x[start_idx:end_idx])
    end
    return smoothed
end