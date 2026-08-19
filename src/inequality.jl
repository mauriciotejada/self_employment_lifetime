# name = "Inequality"
# authors = ["Josep Espasa Reig <jespasareig@gmail.com>"]
# version = "0.0.4"

# Theil.jl

###### theil #####
"""
theil(v)

Compute the Theil Index of a vector `v`.

# Examples
```julia
julia> using Inequality
julia> theil([8, 5, 1, 3, 5, 6, 7, 6, 3])
0.10494562214323544
```
"""
theil(v::Array{Float64})::Float64 = sum(v[v.>0] .* log.(v[v.>0] / mean(v[v.>0]))) / sum(v[v.!=0])

###### mld #####
"""
    mld(v)

Compute the Mean log deviation of a vector `v`.

# Examples
```julia
julia> using Inequality
julia> mld([8, 5, 1, 3, 5, 6, 7, 6, 3])
0.1397460530936332
```
"""
mld(v::Array{Float64})::Float64 = log(mean(v[v.>0])) - mean(log.(v[v.>0]))

# Entropy.jl

###### generalized entropy #####
"""
    gen_entropy(v, α)

    Compute the Generalized Entropy Index of a vector `v` at a specified parameter `α`.

# Examples
```julia
julia> using Inequality
julia> gen_entropy([8, 5, 1, 3, 5, 6, 7, 6, 3], 2)
0.09039256198347094
```
"""
#general_entropy(v::Array{Float64}, α::Float64)::Float64 = α == 1 ? theil(v) : (α == 0) ? (mld(v)) : (1 / (α * (α - 1)) * sum(((v ./ mean(v)) .^ α .- 1) * (1 / length(v))))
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

# function decompose_ge_2(x::Vector{Float64}, group::Vector{Int}, α::Float64)
#     # Separate data into two groups
#     groupA = x[group .== 0]
#     groupB = x[group .== 1]
    
#     # Calculate within-group GE for each group
#     geA = general_entropy(groupA, α)
#     geB = general_entropy(groupB, α)
    
#     # Calculate weights for each group
#     N = length(x)
#     NA = length(groupA)
#     NB = length(groupB)

#     totincome = sum(x)
#     totincomeA = sum(groupA)
#     totincomeB = sum(groupB)

#     weightA = ((totincomeA/totincome)^α)*((NA / N)^(1-α))
#     weightB = ((totincomeB/totincome)^α)*((NB / N)^(1-α))
    
#     # Calculate weighted sum of within-group inequalities
#     W = weightA * geA + weightB * geB
    
#     # Calculate overall GE
#     GE_total = general_entropy(x, α)
    
#     # Calculate between-group inequality
#     B = GE_total - W
    
#     return (GE = GE_total, GE_A = geA, GE_B = geB, GE_Wit = W, GE_Bet = B)
# end


"""
Create group indices from group labels
Returns a vector of integers where each unique group gets a sequential index
"""
function create_group_indices(groups::Vector)
    unique_groups = unique(groups)
    group_dict = Dict(group => i for (i, group) in enumerate(unique_groups))
    indices = [group_dict[group] for group in groups]
    return indices, unique_groups
end

"""
Create combined group indices from multiple grouping vectors
"""
function create_combined_groups(groups_list::Vector{Vector{T}}) where T <: Integer
    n = length(groups_list[1])
    combined = fill("", n)
    
    for i in 1:n
        parts = [string(groups[i]) for groups in groups_list]
        combined[i] = join(parts, "_")
    end
    
    return create_group_indices(combined)
end

"""
Unified decomposition function - handles cases 1, 2, and 3
Works with any group indices vector
"""
function decompose_ge(incomes::Vector{Float64}, group_indices::Vector{Int}, α::Float64)
    n_total = length(incomes)
    overall_mean = mean(incomes)
    overall_ge = general_entropy(incomes, α)
    
    # Find unique groups and calculate statistics
    unique_groups = unique(group_indices)
    n_groups = length(unique_groups)
    
    # Pre-allocate arrays for group statistics
    group_sizes = zeros(Int, n_groups)
    group_means = zeros(Float64, n_groups)
    group_ges = zeros(Float64, n_groups)
    group_shares = zeros(Float64, n_groups)
    
    # Calculate group statistics
    for (idx, group) in enumerate(unique_groups)
        mask = group_indices .== group
        group_incomes = incomes[mask]
        
        group_sizes[idx] = length(group_incomes)
        group_means[idx] = mean(group_incomes)
        group_ges[idx] = general_entropy(group_incomes, α)
        group_shares[idx] = group_sizes[idx] / n_total
    end
    
    # Calculate between-group inequality
    if α ≈ 0.0
        ge_between = sum(group_shares .* log.(overall_mean ./ group_means))
    elseif α ≈ 1.0
        ge_between = sum(group_shares .* (group_means ./ overall_mean) .* 
                        log.(group_means ./ overall_mean))
    else
        ge_between = (1 / (α * (α - 1))) * 
                    sum(group_shares .* ((group_means ./ overall_mean).^α .- 1))
    end
    
    # Calculate within-group inequality
    if α ≈ 0.0
        ge_within = sum(group_shares .* group_ges)
    elseif α ≈ 1.0
        ge_within = sum(group_shares .* (group_means ./ overall_mean) .* group_ges)
    else
        ge_within = sum(group_shares .* ((group_means ./ overall_mean).^(α-1)) .* group_ges)
    end
    
    return (
        overall = overall_ge,
        between = ge_between,
        within = ge_within,
        between_share = ge_between / overall_ge,
        within_share = ge_within / overall_ge,
        group_sizes = group_sizes,
        group_means = group_means,
        group_ges = group_ges,
        group_shares = group_shares,
        n_groups = n_groups
    )
end

"""
Sequential decomposition using vectors
"""
function decompose_sequential(incomes::Vector{Float64}, 
                            first_groups::Vector, second_groups::Vector, α::Float64)
    
    n_total = length(incomes)
    overall_mean = mean(incomes)
    
    # Step 1: Get first dimension group indices
    first_indices, first_labels = create_group_indices(first_groups)
    
    # Decompose by first dimension
    step1 = decompose_ge(incomes, first_indices, α)
    
    # Step 2: Decompose within each first-dimension group by second dimension
    unique_first = unique(first_indices)
    n_first_groups = length(unique_first)
    
    # Pre-allocate for second dimension breakdown
    second_breakdown = Vector{NamedTuple}()
    
    total_between_second_within_first = 0.0
    total_within_final_groups = 0.0
    
    for (first_idx, first_group_id) in enumerate(unique_first)
        # Get mask for this first-dimension group
        first_mask = first_indices .== first_group_id
        
        if sum(first_mask) > 1  # Need multiple observations
            # Get data for this group
            group_incomes = incomes[first_mask]
            group_second_groups = second_groups[first_mask]
            
            # Create second dimension indices for this subgroup
            second_indices, second_labels = create_group_indices(group_second_groups)
            
            # Decompose this subgroup by second dimension
            group_decomp = decompose_ge(group_incomes, second_indices, α)
            
            # Calculate weight for this group's contribution
            group_size = sum(first_mask)
            group_share = group_size / n_total
            group_mean = mean(group_incomes)
            
            # Weight depends on α parameter
            if α ≈ 0.0
                weight = group_share
            elseif α ≈ 1.0
                weight = group_share * (group_mean / overall_mean)
            else
                weight = group_share * ((group_mean / overall_mean)^(α-1))
            end
            
            # Weighted contributions
            weighted_between_second = group_decomp.between * weight
            weighted_within_final = group_decomp.within * weight
            
            total_between_second_within_first += weighted_between_second
            total_within_final_groups += weighted_within_final
            
            # Store breakdown
            push!(second_breakdown, (
                first_group_label = first_labels[first_idx],
                first_group_id = first_group_id,
                group_size = group_size,
                group_share = group_share,
                group_mean = group_mean,
                weight = weight,
                within_group_ge = group_decomp.overall,
                between_second_dim = group_decomp.between,
                within_second_dim = group_decomp.within,
                weighted_between_second = weighted_between_second,
                weighted_within_final = weighted_within_final,
                second_labels = second_labels,
                second_group_sizes = group_decomp.group_sizes,
                second_group_means = group_decomp.group_means
            ))
        end
    end
    
    # Verification
    total_check = step1.between + total_between_second_within_first + total_within_final_groups
    
    return (
        overall_inequality = step1.overall,
        between_first_dim = step1.between,
        between_second_within_first = total_between_second_within_first,
        within_final_groups = total_within_final_groups,
        
        # As percentages
        between_first_pct = 100 * step1.between / step1.overall,
        between_second_within_first_pct = 100 * total_between_second_within_first / step1.overall,
        within_final_pct = 100 * total_within_final_groups / step1.overall,
        
        # Verification and details
        sum_check = total_check,
        decomposition_error = abs(total_check - step1.overall),
        first_dim_labels = first_labels,
        first_dim_breakdown = (
            group_sizes = step1.group_sizes,
            group_means = step1.group_means,
            group_ges = step1.group_ges,
            group_shares = step1.group_shares
        ),
        second_dim_breakdown = second_breakdown
    )
end