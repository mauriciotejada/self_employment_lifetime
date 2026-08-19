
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


###################################
@with_kw struct SearchModel_se_search

    # Mobility Parameters
    λU::Float64    = 0.2
    λE::Float64    = 0.1
    λSE::Float64   = 0.05
    ηU::Float64    = 0.1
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

    # Discount rate
    ρ::Float64 = 0.1

    # Distributions
    Gdist::Distribution = LogNormal(μE, σE)
    Rdist::Distribution = LogNormal(μSE, σSE)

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