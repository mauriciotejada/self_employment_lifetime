## main_bootstrap.jl
##
## Bootstrap standard errors for the SMM estimator from `main_estimation.jl`.
## For each of the four worker types, draws `bsamples` bootstrap replications
## of the empirical moment vector (from `bootstrap_variance_of_moments`) and
## re-estimates the parameters against each replication, starting from the
## point estimate saved in `res/init_<type>.txt`. The standard deviation of
## the parameter estimates across (converged) replications is the bootstrap
## standard error.
##
## The weighting matrix W0 must match the one used in `main_estimation.jl`
## so that the re-estimation reproduces the same estimator.
##
## Worker-type index (matches the order returned by `read_data()`):
##   1  m_usk  Male   Unskilled
##   2  m_sk   Male   Skilled
##   3  w_usk  Female Unskilled
##   4  w_sk   Female Skilled
##
## Inputs  : `data/ecu_cross_section.txt`, `data/ecu_transition_matrix.txt`,
##           `res/init_<type>.txt` (point estimate used as warm start).
## Outputs : `res/std_err_<type>.txt`     — per-parameter bootstrap SEs.
##           `res/param_boot_<type>.txt`  — matrix of per-replication estimates
##                                          (converged columns only).

using OccupationalChoiceInequality
using Optim, DelimitedFiles, LinearAlgebra, Statistics

function main(group, groud_id)

  # Number of bootstrap replications per worker type.
  bsamples = 30

  # -----------------------------------------------------------------
  # Data, bootstrap moment draws, and moment variance
  # -----------------------------------------------------------------
  data = read_data()
  mom_std, mom_boot = bootstrap_variance_of_moments(data[group])

  # -----------------------------------------------------------------
  # Initial parameter guess (transformed/bounded → unconstrained real
  # line). `init_<type>.txt` stores the point estimate from the main run.
  # -----------------------------------------------------------------
  x0_trans = readdlm("res/init_" * groud_id * ".txt", ',', Float64)[:]
  x0 = inv_trans(x0_trans)

  # Fixed and global (non-estimated) parameters; see main_estimation.jl.
  fp = [0.1]
  gp = [500, 100.0]

  # -----------------------------------------------------------------
  # Diagonal weighting matrix — MUST match `main_estimation.jl` so that
  # bootstrap replications reproduce the exact point-estimator.
  # -----------------------------------------------------------------
  scale_mom_importance = ones(Float64, length(mom_std))

  if group == 1      # m_usk
    scale_mom_importance[5:10] = [(1.0 / 2.0), 7.0, (1.0 / 3.0), 1.0, 200.0, (1.0 / 20.0)]
    scale_mom_importance[17:19] .= 100.0
  elseif group == 2  # m_sk
    scale_mom_importance[5:10] = [1.0, 5.0, (1.0 / 3.0), 1.0, 300.0, (1.0 / 40.0)]
    scale_mom_importance[17:19] .= 100.0
  elseif group == 3  # w_usk
    scale_mom_importance[5:10] = [1.0, 20.0, (1.0 / 3.0), 1.0, 400.0, (1.0 / 20.0)]
    scale_mom_importance[17:19] .= 100.0
  else               # group == 4, w_sk
    scale_mom_importance[5:10] = [1.0, 5.0, (1.0 / 3.0), 1.0, 25.0, (1.0 / 40.0)]
    scale_mom_importance[17:19] .= 100.0
  end

  W0 = diagm(scale_mom_importance .* (1.0 ./ (mom_std .^ 2)[:]))

  # -----------------------------------------------------------------
  # Bootstrap loop. Each replication minimizes the SMM objective
  # against a resampled moment vector `mom_boot[:, i]`. Replications
  # that fail to converge (Optim flag) or hit the loss sentinel
  # (99999999.0, returned by `loss_function` on model-solve / NaN
  # failures) are dropped before computing SEs.
  # -----------------------------------------------------------------
  res_bootstrap = fill(NaN, length(x0), bsamples)
  converged_flags = fill(false, bsamples)
  loss_sentinel = 9.0e7  # anything ≥ this flags a failed replication

  Threads.@threads for i in 1:bsamples
    println("****  Bootstrap iteration $i, thread $(Threads.threadid())")

    res = optimize(x -> loss_function(x, fp, gp, mom_boot[:, i], W0,
        flag_return_loss=true,
        flag_print_sol_iter=false),
      x0,
      NelderMead(),
      Optim.Options(show_trace=false,
        g_tol=1e-3,
        f_reltol=1e-3,
        x_abstol=1e-3,
        iterations=8000))

    if Optim.converged(res) && res.minimum < loss_sentinel
      res_bootstrap[:, i] = trans(res.minimizer)
      converged_flags[i] = true
    else
      println("!! Bootstrap iteration $i for $groud_id did not converge " *
              "(min=$(res.minimum)) — dropped")
    end
  end

  n_ok = sum(converged_flags)
  println("Converged: $n_ok / $bsamples bootstrap replications for $groud_id")
  if n_ok < 2
    error("Fewer than 2 converged bootstrap replications for $groud_id; " *
          "cannot compute standard errors.")
  end

  # Keep only converged columns before writing.
  successful = res_bootstrap[:, converged_flags]
  writedlm("res/std_err_" * groud_id * ".txt", std(successful, dims=2))
  writedlm("res/param_boot_" * groud_id * ".txt", successful)

end

# Drive the bootstrap for every worker type. See header for the index map.
type_worker = [1, 2, 3, 4]
groud_id = ["m_usk", "m_sk", "w_usk", "w_sk"]

#for i in eachindex(type_worker)
  i = parse(Int, ARGS[1])
  println("=============================================")
  println("Bootstrapping group: ", type_worker[i])
  println("=============================================")
  main(type_worker[i], groud_id[i])
#end
