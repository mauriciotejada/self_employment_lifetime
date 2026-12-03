## main_screen.jl
##
## Search for starting values before the estimation. For one worker type the driver
##   1. evaluates the SMM loss (no optimization) at `SCREEN_N` candidate parameter
##      vectors: the current estimate with βs = 0 (res/init_<type>.txt) and a
##      Latin-hypercube sample around it, wide on the parameters that govern the
##      duration misses (arrival rates out of unemployment, termination
##      parameters, on-the-job rates) and on βs ∈ [-1, 1] dollars per hour;
##   2. keeps the `SCREEN_KEEP` best and runs `SCREEN_ITER` Nelder-Mead iterations
##      from each;
##   3. writes the best point to res/init_<type>.txt (the starting value of
##      main_estimation.jl) and every candidate with its loss to
##      res/logs/screen_<type>.csv, so the choice is reproducible.
##
## Usage:  julia --project=@. main_screen.jl <type>     type: 1 m_usk 2 m_sk 3 w_usk 4 w_sk
## Env:    SCREEN_N (200)  SCREEN_KEEP (3)  SCREEN_ITER (300)  SCREEN_SEED (20261117)
##         The screen behind the paper's estimates was run with SCREEN_N=300 SCREEN_KEEP=4
##         SCREEN_ITER=400 (res/logs/screen_summary_2026-11-18.md); the defaults here are smaller.
## Budget: (SCREEN_N + SCREEN_KEEP*SCREEN_ITER) loss evaluations; time one evaluation
##         before choosing them. `make run-screen` runs the four types in parallel.

using SelfEmploymentSearch
using Optim, DelimitedFiles, LinearAlgebra, Random, Statistics, Printf

const IDS = ["m_usk", "m_sk", "w_usk", "w_sk"]
g  = parse(Int, ARGS[1])
id = IDS[g]
N_SCREEN = parse(Int, get(ENV, "SCREEN_N", "200"))
N_KEEP   = parse(Int, get(ENV, "SCREEN_KEEP", "3"))
N_ITER   = parse(Int, get(ENV, "SCREEN_ITER", "300"))
SEED     = parse(Int, get(ENV, "SCREEN_SEED", "20261117"))

data = read_data()
mom = compute_moments_data(data[g])
mom_std, _ = bootstrap_variance_of_moments(data[g])
W0 = moment_weights(g, mom_std)
fp = [0.1]
gp = [500, 100.0]

p0 = vec(readdlm("res/init_" * id * ".txt", ',', Float64))
length(p0) == 17 || error("res/init_$id.txt must have 17 entries")

# Perturbation ranges in the natural parameter space. (:mult, lo, hi) multiplies
# the current value by a factor in [lo, hi]; (:add, lo, hi) adds a draw in [lo, hi].
#   1 λU  2 λE  3 λSE  4 δU  5 δE  6 δSE  7 ηE_0  8 ηSE_0  9 ηE_1  10 ηSE_1
#   11 μE  12 σE  13 μSE  14 σSE  15 b  16 γ  17 βs
ranges = Dict(
    1  => (:mult, 0.5, 1.5),  4  => (:mult, 0.5, 1.5),             # arrival rates out of U (U durations)
    7  => (:mult, 0.5, 1.5),  8  => (:mult, 0.5, 1.5),             # termination floors
    9  => (:mult, 0.5, 1.5),  10 => (:mult, 0.5, 1.5),             # termination slopes (durations by income)
    2  => (:mult, 0.5, 1.5),  6  => (:mult, 0.5, 1.5),             # on-the-job rates (stayers' growth)
    3  => (:mult, 0.8, 1.2),  5  => (:mult, 0.8, 1.2),
    11 => (:add, -0.2, 0.2),  13 => (:add, -0.2, 0.2),             # log-locations (about ±20% in levels)
    12 => (:mult, 0.8, 1.2),  14 => (:mult, 0.8, 1.2),
    15 => (:mult, 0.8, 1.2),  16 => (:mult, 0.8, 1.2),
    17 => (:add, -1.0, 1.0),                                        # βs, dollars per hour
)

# Latin-hypercube sample: for each parameter a random permutation of the strata.
function lhs_candidates(p0, ranges, n, rng)
    K = length(p0)
    cand = repeat(p0', n, 1)
    for k in 1:K
        kind, lo, hi = ranges[k]
        strata = (randperm(rng, n) .- rand(rng, n)) ./ n        # one draw per stratum, shuffled
        draws = lo .+ (hi - lo) .* strata
        cand[:, k] = kind == :mult ? p0[k] .* draws : p0[k] .+ draws
    end
    return cand
end

rng = MersenneTwister(SEED)
cand = vcat(p0', lhs_candidates(p0, ranges, N_SCREEN - 1, rng))   # row 1 = res/init_<type>.txt (2026-11-22: the round-2 estimates)

lossf(x) = loss_function(x, fp, gp, mom, W0; flag_return_loss = true, flag_print_sol_iter = false)

println("Screening $(size(cand, 1)) candidates for $id ..."); flush(stdout)
losses = fill(NaN, size(cand, 1))
t_first = 0.0
for i in 1:size(cand, 1)
    t = @elapsed losses[i] = lossf(inv_trans(cand[i, :]))
    i == 1 && (global t_first = t)
    i % 10 == 0 && (@printf("  %4d / %d  loss = %12.2f  best so far = %12.2f  (%.1f s/eval)\n",
                             i, size(cand, 1), losses[i], minimum(losses[1:i]), t); flush(stdout))
end
@printf("Loss at the starting point (res/init_%s.txt): %.2f  (%.1f s per evaluation)\n", id, losses[1], t_first)

mkpath("res/logs")
order = sortperm(losses)
writedlm("res/logs/screen_" * id * ".csv", hcat(losses[order], cand[order, :]), ',')

# Short Nelder-Mead runs from the best candidates.
best_loss = Inf
best_x = p0
for (r, i) in enumerate(order[1:min(N_KEEP, length(order))])
    @printf("Nelder-Mead (%d iterations) from candidate %d, loss %.2f ...\n", N_ITER, i, losses[i]); flush(stdout)
    res = optimize(lossf, inv_trans(cand[i, :]), NelderMead(),
                   Optim.Options(show_trace = false, g_tol = 1e-3, f_reltol = 1e-3,
                                 x_abstol = 1e-3, iterations = N_ITER))
    @printf("  -> loss %.2f\n", res.minimum); flush(stdout)
    if res.minimum < best_loss
        global best_loss = res.minimum
        global best_x = trans(res.minimizer)
    end
end

@printf("Best starting value for %s: loss %.2f (starting point: %.2f)\n", id, best_loss, losses[1])
open("res/init_" * id * ".txt", "w") do io
    for v in best_x; println(io, v); end
end
writedlm("res/logs/screen_best_" * id * ".txt", [best_loss; best_x])
println("Wrote res/init_" * id * ".txt")
