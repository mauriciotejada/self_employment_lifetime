# Asymptotic standard errors of the SMM estimator. The estimator minimizes
#     L(θ) = (m_B(θ) - m)' W (m_B(θ) - m),
# with m the 34 data moments, m_B(θ) the simulated moments (B = 15,000 careers, NWIN = 5 windows,
# simulation seed MY_SEED) and W the diagonal matrix of `moment_weights`. Its asymptotic variance is
#     V = A (Σ_data + Σ_sim) A',   A = (G' W G)^{-1} G' W,
# where G = ∂m_B/∂θ' at the estimate (34 × 17), Σ_data the covariance of the data moments and
# Σ_sim that of the simulated moments. G' W G is the Hessian of L/2 in its Gauss-Newton form; the
# sandwich around it is needed because W is not the inverse of Σ_data + Σ_sim (the multipliers
# of `moment_weights` up-weight some moments), and then the inverse Hessian alone is not the
# variance. The Gauss-Newton form is used instead of a numerical Hessian of L because second
# differences of a simulated objective amplify its simulation noise; G needs first differences only.
#
#   Σ_data: covariance of the 500 bootstrap replications of the data moments
#           (`bootstrap_variance_of_moments`, seed 170678, the draws that set W).
#   Σ_sim : covariance of the simulated moments at the estimate across independent simulation
#           seeds. It enters because the estimate is computed with one fixed set of draws.
#   G     : central differences with common random numbers. The simulation draws the same
#           random numbers every period whatever θ is (simulate_model.jl, one uniform and one
#           offer of each kind per worker and month), so within a seed the differences move only
#           through θ. They are still noisy, because a small change in θ flips discrete events
#           (an offer accepted or not, a shock in one month or the next) and the career of each
#           flipped worker then diverges: on the first run (one seed, 2026-11-25) the standard
#           errors moved by factors of 0.3-1.8 between steps of 2.5, 5 and 10 percent, and fell
#           with the step, the sign of noise in G (noise inflates G'WG). G is therefore the
#           AVERAGE of the CRN differences over several seeds (main_asymptotic_se.jl, NJSEEDS),
#           an estimate of the derivative of the expected moments, which is the G of the formula.
#           Step h_j = rel · max(|θ_j|, JACOBIAN_SCALE[j]); a parameter restricted to be positive
#           whose lower point θ_j - h_j would not be positive gets a forward difference (an
#           estimate at the lower bound of zero).
#
# Implied values (Table 3, `table_implied_values`): `implied_values(θ)` gives the same 14 numbers
# the table shows; their standard errors follow from V by the delta method (`delta_method`).

# Scale below which the Jacobian step stops shrinking with |θ_j| (natural units). Order of
# `search_model_from_vector`: λU, λE, λSE, δU, δE, δSE, ηE_0, ηSE_0, ηE_1, ηSE_1, μE, σE, μSE,
# σSE, b, γ, βs.
const JACOBIAN_SCALE = [0.5, 0.5, 0.5, 0.5, 0.5, 0.5, 0.05, 0.05, 0.1, 0.1,
                        0.5, 0.5, 0.5, 0.5, 0.5, 0.5, 0.5]
# Parameters the estimation keeps positive (exp in `trans`).
const POSITIVE_PARAMS = [1, 2, 3, 4, 5, 6, 7, 8, 12, 14, 16]

const PARAM_NAMES = ["lamU", "lamE", "lamSE", "delU", "delE", "delSE", "etaE0", "etaSE0",
                     "etaE1", "etaSE1", "muE", "sigE", "muSE", "sigSE", "b", "gamma", "betas"]

"""
    simulated_moments(p, fp, gp; sim_seed = MY_SEED)

The 34 simulated moments at the natural parameter vector `p`, exactly as `loss_function`
computes them (same solution, simulation and `compute_moments_model` defaults).
"""
function simulated_moments(p::AbstractVector, fp, gp; sim_seed::Int = MY_SEED)
    model = search_model_from_vector(p, fp, gp)
    sol = solve_model(model, flag_print_iter = false)
    sol.conv || error("simulated_moments: the model did not converge at p = $p")
    panel = simulate_model_participants(model, sol; sim_seed = sim_seed)
    return compute_moments_model(panel, sol.NPrate)
end

"""
    smm_jacobian(p, fp, gp; rel = 0.05, m0 = nothing)

34 × 17 Jacobian of the simulated moments at `p` with common random numbers (seed `sim_seed`,
default MY_SEED). Returns `(G, h, onesided)`. `m0`, the moments at `p` under the same seed, is
needed for forward differences and is computed if not given.
"""
function smm_jacobian(p::AbstractVector, fp, gp; rel::Float64 = 0.05, m0 = nothing, sim_seed::Int = MY_SEED)
    n = length(p)
    h = rel .* max.(abs.(p), JACOBIAN_SCALE)
    onesided = [(j in POSITIVE_PARAMS) && (p[j] - h[j] <= 0.0) for j in 1:n]
    if any(onesided) && m0 === nothing
        m0 = simulated_moments(p, fp, gp; sim_seed = sim_seed)
    end
    G = zeros(Float64, 34, n)
    for j in 1:n
        qp = copy(p); qp[j] += h[j]
        mp = simulated_moments(qp, fp, gp; sim_seed = sim_seed)
        if onesided[j]
            G[:, j] = (mp .- m0) ./ h[j]
        else
            qm = copy(p); qm[j] -= h[j]
            G[:, j] = (mp .- simulated_moments(qm, fp, gp; sim_seed = sim_seed)) ./ (2.0 * h[j])
        end
    end
    return G, h, onesided
end

"""
    smm_sandwich(G, W, S)

`A S A'` with `A = (G' W G)^{-1} G' W`: the variance of the estimator due to moment noise of
covariance `S`.
"""
function smm_sandwich(G::AbstractMatrix, W::AbstractMatrix, S::AbstractMatrix)
    A = (G' * W * G) \ (G' * W)
    V = A * S * A'
    return (V + V') ./ 2.0
end

const IMPLIED_NAMES = ["12/lamU (months)", "12/lamE (months)", "12/lamSE (months)",
                       "12/delU (months)", "12/delE (months)", "12/delSE (months)",
                       "1/etaE(mean offer) (years)", "1/etaSE(mean offer) (years)",
                       "mean wage offer", "SD wage offer", "mean SE income offer", "SD SE income offer",
                       "betas (USD/hour)", "betas (% of mean SE income offer)"]

"""
    implied_values(p)

The 14 implied values of Table 3 (`table_implied_values`), in its row order: mean months between
job offers in U, E, SE; mean months between self-employment opportunities in U, E, SE; mean years
to a termination shock at the mean offer in E and SE; mean and SD of the wage-offer and of the
self-employment-income distributions; βs in dollars per hour and as a percentage of the mean
self-employment income offer.
"""
function implied_values(p::AbstractVector)
    mw = exp(p[11] + 0.5 * p[12]^2)
    sw = sqrt((exp(p[12]^2) - 1.0) * exp(2.0 * p[11] + p[12]^2))
    ms = exp(p[13] + 0.5 * p[14]^2)
    ss = sqrt((exp(p[14]^2) - 1.0) * exp(2.0 * p[13] + p[14]^2))
    te = 1.0 / (p[7] + p[9] * exp(-p[9] * mw))
    ts = 1.0 / (p[8] + p[10] * exp(-p[10] * ms))
    return [12.0 / p[1], 12.0 / p[2], 12.0 / p[3], 12.0 / p[4], 12.0 / p[5], 12.0 / p[6],
            te, ts, mw, sw, ms, ss, p[17], 100.0 * p[17] / ms]
end

"""
    delta_method(f, p, V)

Standard errors of `f(p)` by the delta method, `J V J'` with `J` the central-difference
Jacobian of the smooth function `f` (step 1e-6 · max(|p_j|, 1)). Returns `(se, cov, J)`.
"""
function delta_method(f, p::AbstractVector, V::AbstractMatrix)
    f0 = f(p)
    J = zeros(Float64, length(f0), length(p))
    for j in eachindex(p)
        hj = 1e-6 * max(abs(p[j]), 1.0)
        qp = copy(p); qp[j] += hj
        qm = copy(p); qm[j] -= hj
        J[:, j] = (f(qp) .- f(qm)) ./ (2.0 * hj)
    end
    C = J * V * J'
    return sqrt.(max.(diag(C), 0.0)), C, J
end
