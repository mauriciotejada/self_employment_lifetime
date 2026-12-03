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

function qtl2(x)

    p = 1.0 / 2.0
    qtl = quantile(x, p)

    xg = similar(x)

    xg[(x.<=qtl)] .= 1
    xg[(x.>qtl)] .= 2

    return xg

end

# The observations at or below the (1 - p) quantile of x. Used for the mean and SD
# income moments (rows 5-6, 8-9) in data and model alike, so that a few extreme
# incomes in the survey (up to 480 $/h for skilled self-employed men) do not drive
# the dispersion targets. p = 0 returns x unchanged.
function trim_top(x::AbstractVector, p::Float64)
    (p <= 0.0 || isempty(x)) && return collect(x)
    xc = collect(x)
    return xc[xc .<= quantile(xc, 1.0 - p)]
end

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

