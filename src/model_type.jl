
@with_kw struct SearchModel

    # Mobility Parameters
    λU::Float64    = 0.2
    λE::Float64    = 0.1
    λSE::Float64   = 0.05
    δU::Float64    = 0.05
    δE::Float64    = 0.05
    δSE::Float64   = 0.05
    ηE_0::Float64  = 0.05
    ηSE_0::Float64 = 0.1
    ηE_1::Float64  = 0.0
    ηSE_1::Float64 = 0.0

    # Earnings Parameters
    μE::Float64  = 1.0
    σE::Float64  = 0.8
    μSE::Float64 = 0.5
    σSE::Float64 = 0.9
    b::Float64   = 0.1
    # Non-pecuniary flow value of self-employment. A self-employed worker earning y
    # receives y + βs in utility; income stays y. The value of wage work is
    # normalized to βe = 0, so βs is the utility differential of self-employment
    # relative to wage work (either sign).
    βs::Float64  = 0.0

    # value of participation in the labor market
    γ::Float64 = 0.1

    # Discount rate
    ρ::Float64 = 0.1

    # Distributions
    Gdist::Distribution = LogNormal(μE, σE)
    Rdist::Distribution = LogNormal(μSE, σSE)
    Qdist::Distribution = Exponential(1.0/γ)

    # Auxiliary pareameters to handle extreme points
    small_num::Float64 = 1e-6
    big_num::Float64 = 9e10

    # Functions
    ηE = x -> ηE_0 + ηE_1 * exp( - ηE_1 * x )
    ηSE = x -> ηSE_0 + ηSE_1 * exp( - ηSE_1 * x )

    # Grids
    N::Int = 500
    xmin::Float64 = small_num
    xmax::Float64 = 100.0
    xgrid::Vector{Float64} = collect(range(xmin, stop=xmax, length=N))

end # struct

# The one place that maps the 17-element parameter vector
#   (λU, λE, λSE, δU, δE, δSE, ηE_0, ηSE_0, ηE_1, ηSE_1, μE, σE, μSE, σSE, b, γ, βs)
# to a `SearchModel`. `loss_function` and `counterfactual_experiments` both call it.
# `fixed_param[1]` is ρ; `global_param` is (N, xmax). The arguments may be
# vectors or the n×1 matrices that `CSV.read(...) |> Matrix` returns.
function search_model_from_vector(param, fixed_param, global_param)
    length(param) == 17 || error("search_model_from_vector: expected 17 parameters, got $(length(param))")
    return SearchModel(
        λU = param[1], λE = param[2], λSE = param[3],
        δU = param[4], δE = param[5], δSE = param[6],
        ηE_0 = param[7], ηSE_0 = param[8], ηE_1 = param[9], ηSE_1 = param[10],
        μE = param[11], σE = param[12], μSE = param[13], σSE = param[14],
        b = param[15], γ = param[16], βs = param[17],
        ρ = fixed_param[1],
        N = Int(global_param[1]), xmax = global_param[2])
end
