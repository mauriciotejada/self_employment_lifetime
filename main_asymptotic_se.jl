## main_asymptotic_se.jl
##
## Asymptotic standard errors of the SMM estimates. Method and formulas:
## src/asymptotic_se.jl. For each worker type, at res/param_<type>.txt:
##   1. checks that the simulated moments reproduce res/moments_<type>.txt (same seed, same code);
##   2. Σ_data = covariance of the 500 bootstrap replications of the data moments (the draws that
##      set the weighting matrix); Σ_sim = covariance of the simulated moments across NSEEDS
##      independent simulation seeds (1001, 1002, ...);
##   3. the Jacobian G of the simulated moments by central differences with common random numbers,
##      averaged over NJSEEDS = 16 seeds (one seed gives a noisy G; src/asymptotic_se.jl), at
##      relative steps 0.10 (reported) and 0.05 (check);
##   4. V = A (Σ_data + Σ_sim) A', A = (G'WG)^{-1} G'W, with W from `moment_weights`;
##   5. the implied values of Table 3 and their delta-method standard errors.
##
## Worker-type index (order of `read_data()`): 1 m_usk, 2 m_sk, 3 w_usk, 4 w_sk.
## Usage:  julia --project=@. main_asymptotic_se.jl [types...]      (default: all four)
##         make run-asymptotic-se                                   (the four types, four processes)
## Env  :  NSEEDS (default 30), NJSEEDS (default 16);  SMOKE=1 (2 seeds, one step, outputs to res/smoke_*).
## Time :  about 1,100 simulations of 15,000 careers per type, 3-4 s each; the seed loops are
##         threaded, so `julia --threads 2` (one process per type) takes about 40 minutes.
##
## Outputs (res/, or res/smoke_ with SMOKE=1):
##   se_asym_<type>.txt        17 standard errors (data + simulation), read by main_tables.jl
##   se_asym_parts_<type>.txt  17 × 4: SE data, SE simulation, SE total, SE total at the check step 0.05
##   vcov_asym_<type>.txt      17 × 17 covariance matrix V
##   jacobian_<type>.txt       34 × 17 Jacobian G (rel = 0.10, averaged over the seeds)
##   jacobian_seeds_<type>.txt 34 × (17 · NJSEEDS): the Jacobian of each seed
##   implied_se_<type>.txt     14 × 2: implied value, delta-method standard error
## The log (stdout) goes to res/logs/asymptotic_se_<date>_<types>.txt when run through make.

using SelfEmploymentSearch
using DelimitedFiles, LinearAlgebra, Statistics, Printf

const IDS = ["m_usk", "m_sk", "w_usk", "w_sk"]
const FP = [0.1]
const GP = [500, 100.0]

smoke  = get(ENV, "SMOKE", "0") == "1"
NSEEDS = smoke ? 2 : parse(Int, get(ENV, "NSEEDS", "30"))
NJSEEDS = smoke ? 2 : parse(Int, get(ENV, "NJSEEDS", "16"))  # seeds averaged in the Jacobian (≤ NSEEDS + 1)
# Step 0.10 reported, 0.05 as the check. The noise of a difference falls with the step
# (∝ 1/h) and the binding function is smooth at 10 percent; with 8 seeds the two steps
# still disagreed by up to ±50% on the weakest directions.
RELS   = smoke ? [0.10] : [0.10, 0.05]            # the first is the one reported
prefix = smoke ? "res/smoke_" : "res/"
types  = isempty(ARGS) ? [1, 2, 3, 4] : parse.(Int, ARGS)
smoke && println("SMOKE run: $NSEEDS seeds, step $(RELS[1]) only, outputs to res/smoke_*")

data = read_data()

for g in types
    id = IDS[g]; t0 = time()
    println("\n=================== $id ===================")

    # --- data moments, their bootstrap replications, weights -------------------------------
    mom = compute_moments_data(data[g])
    mom_std, mom_boot = bootstrap_variance_of_moments(data[g])
    W = moment_weights(g, mom_std)
    Σd = cov(permutedims(mom_boot))

    # --- estimate and reproduction check ------------------------------------------------------
    p = vec(readdlm("res/param_" * id * ".txt", Float64))
    length(p) == 17 || error("res/param_$id.txt has $(length(p)) entries, expected 17")
    m0 = simulated_moments(p, FP, GP)
    saved = readdlm("res/moments_" * id * ".txt", Float64)
    @printf("reproduction: max |m_B(θ) - saved model moments| = %.2e, max |m - saved data moments| = %.2e\n",
            maximum(abs.(m0 .- saved[:, 1])), maximum(abs.(mom .- saved[:, 2])))
    @printf("loss at the estimate: %.1f (res/loss_fun_%s.txt: %.1f)\n",
            dot(m0 .- mom, W * (m0 .- mom)), id, readdlm("res/loss_fun_" * id * ".txt", Float64)[1])

    # --- simulation covariance ----------------------------------------------------------------
    sims = zeros(Float64, 34, NSEEDS)
    Threads.@threads for s in 1:NSEEDS       # each task seeds its own (task-local) RNG
        sims[:, s] = simulated_moments(p, FP, GP; sim_seed = 1000 + s)
    end
    Σs = cov(permutedims(sims))
    @printf("Σ_sim from %d seeds (%.0f s so far)\n", NSEEDS, time() - t0); flush(stdout)

    # --- Jacobians and sandwiches -------------------------------------------------------------
    # G at each step is the average over NJSEEDS seeds of the CRN differences (src/asymptotic_se.jl:
    # one seed gives a noisy G). Seeds: MY_SEED and the first NJSEEDS-1 seeds of Σ_sim, whose
    # moments at θ are already in `sims` (needed for the forward differences).
    jseeds = vcat(MY_SEED, 1000 .+ (1:(NJSEEDS - 1)))
    m0s = hcat(m0, sims[:, 1:(NJSEEDS - 1)])
    res = Dict{Float64, Any}()
    for rel in RELS
        out = Vector{Any}(undef, length(jseeds))
        Threads.@threads for k in eachindex(jseeds)
            out[k] = smm_jacobian(p, FP, GP; rel = rel, m0 = m0s[:, k], sim_seed = jseeds[k])
        end
        Gs = Matrix{Float64}[o[1] for o in out]
        h, onesided = out[1][2], out[1][3]
        G = sum(Gs) ./ length(Gs)
        Vd = smm_sandwich(G, W, Σd); Vs = smm_sandwich(G, W, Σs)
        se_single = reduce(hcat, [sqrt.(diag(smm_sandwich(Gk, W, Σd + Σs))) for Gk in Gs])   # 17 × NJSEEDS
        res[rel] = (G = G, Gs = Gs, h = h, onesided = onesided, Vd = Vd, Vs = Vs, V = Vd + Vs, se_single = se_single)
        @printf("Jacobian at rel = %.3f done, %d seeds (%.0f s so far)\n", rel, length(jseeds), time() - t0); flush(stdout)
    end
    r = res[RELS[1]]
    se_d = sqrt.(diag(r.Vd)); se_s = sqrt.(diag(r.Vs)); se = sqrt.(diag(r.V))
    se_alt(rel) = haskey(res, rel) ? sqrt.(diag(res[rel].V)) : fill(NaN, 17)
    se_chk = se_alt(RELS[end])                      # the check step (0.05)

    # --- identification diagnostics -----------------------------------------------------------
    B = r.G' * W * r.G
    D = Diagonal(1.0 ./ sqrt.(diag(B)))
    ev = eigen(Symmetric(D * B * D))
    @printf("G'WG (scaled to unit diagonal): condition number %.3g; smallest eigenvalue %.3g\n",
            ev.values[end] / ev.values[1], ev.values[1])
    vmin = ev.vectors[:, 1]; top = sortperm(abs.(vmin), rev = true)[1:4]
    println("  weakest direction, largest loadings: ",
            join([@sprintf("%s %+.2f", PARAM_NAMES[k], vmin[k]) for k in top], ", "))

    println("\nSE_total uses G averaged over the seeds; 'one seed' is the range of SE_total/SE over the seeds when G")
    println("comes from that seed alone; SE(check)/SE is the ratio at step $(RELS[end]) with G averaged likewise.")
    println("param      estimate      step  1side   SE_data    SE_sim  SE_total   t-stat   one seed: min..max  SE(check)/SE")
    for j in 1:17
        q = r.se_single[j, :] ./ se[j]
        @printf("%-8s %10.4f %9.5f %5s %9.4f %9.4f %9.4f %8.2f   %8.2f..%-8.2f %10.2f\n", PARAM_NAMES[j], p[j], r.h[j],
                r.onesided[j] ? "yes" : "", se_d[j], se_s[j], se[j], p[j] / se[j], minimum(q), maximum(q), se_chk[j] / se[j])
    end
    if length(RELS) > 1
        # how much of the step sensitivity is noise: entries of G that differ between the steps by more than
        # twice the standard error of their seed average
        Gse = sqrt.((reduce((a, b) -> a .+ b, [(Gk .- r.G) .^ 2 for Gk in r.Gs]) ./ (length(r.Gs) - 1)) ./ length(r.Gs))
        rel_noise = median(filter(isfinite, vec(Gse ./ abs.(r.G))))
        @printf("median |SE of the seed-averaged G entry| / |G entry| at step %.3f: %.3f\n", RELS[1], rel_noise)
    end

    C = r.V ./ (se * se')
    @printf("\ncorr(betas, muSE) = %+.3f   corr(betas, sigSE) = %+.3f   corr(muSE, sigSE) = %+.3f   corr(betas, b) = %+.3f\n",
            C[17, 13], C[17, 14], C[13, 14], C[17, 15])
    println("correlations above 0.8 in absolute value:")
    for i in 1:17, j in (i+1):17
        abs(C[i, j]) > 0.8 && @printf("  %-7s %-7s %+.3f\n", PARAM_NAMES[i], PARAM_NAMES[j], C[i, j])
    end

    # --- delta method: implied values ---------------------------------------------------------
    iv = implied_values(p)
    se_iv, _, _ = delta_method(implied_values, p, r.V)
    println("\nimplied value                              value        SE")
    for k in eachindex(iv)
        @printf("%-38s %10.3f %9.3f\n", IMPLIED_NAMES[k], iv[k], se_iv[k])
    end

    # --- write --------------------------------------------------------------------------------
    writedlm(prefix * "se_asym_" * id * ".txt", se)
    writedlm(prefix * "se_asym_parts_" * id * ".txt", hcat(se_d, se_s, se, se_chk))
    writedlm(prefix * "vcov_asym_" * id * ".txt", r.V)
    writedlm(prefix * "jacobian_" * id * ".txt", r.G)
    writedlm(prefix * "jacobian_seeds_" * id * ".txt", reduce(hcat, r.Gs))   # 34 × (17 · NJSEEDS), seed by seed
    writedlm(prefix * "implied_se_" * id * ".txt", hcat(iv, se_iv))
    @printf("\nwrote %sse_asym_%s.txt and companions (%.0f s for %s)\n", prefix, id, time() - t0, id)
    flush(stdout)
end
