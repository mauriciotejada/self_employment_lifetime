# name = "Inequality"
# authors = ["Josep Espasa Reig <jespasareig@gmail.com>"]
# version = "0.0.4"

# Entropy.jl

###### generalized entropy #####
"""
    general_entropy(x, α)

Compute the Generalized Entropy Index of a vector `x` at parameter `α`. `α = 0` and `α = 1`
are the mean log deviation and the Theil index, respectively.
"""
function general_entropy(x::Vector{Float64}, α::Float64)
    N = length(x)
    μ = mean(x)
    
    if α == 0
        # Mean log deviation
        return mean(log.(μ ./ x[x.>0]))
    elseif α == 1
        # Theil index
        return mean((x[x.>0] ./ μ) .* log.(x[x.>0] ./ μ))
    else
        # General case
        return (1 / (α * (α - 1))) * (mean((x[x.>0] ./ μ).^α) - 1)
    end
end

function gini(x::Vector{Float64})
    n = length(x)
    
    # Sort the incomes in ascending order
    sorted_x = sort(x)
    
    # Calculate using the standard formula:
    # G = (2 * Σ(i * x_i)) / (n * Σx_i) - (n+1)/n
    
    total_x = sum(sorted_x)
    weighted_sum = sum(i * sorted_x[i] for i in 1:n)
    
    gini = (2.0 * weighted_sum) / (n * total_x) - (n + 1.0) / n
    
    return gini
end