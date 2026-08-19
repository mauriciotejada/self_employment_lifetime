## main_estimation.jl
##
## Estimates the structural search model by the method of simulated moments
## (SMM), separately for each of the four worker types. For each type the
## driver:
##   1. Loads the cross-section and transition-matrix data via `read_data()`
##      and computes the 19 empirical target moments.
##   2. Bootstraps standard errors for those moments (used to build the
##      diagonal weighting matrix W0).
##   3. Reads a transformed initial-parameter vector from
##      `res/init_<type>.txt`, un-transforms it to the optimizer's real line.
##   4. Minimizes (mom_model - mom_data)' W0 (mom_model - mom_data) with
##      Nelder-Mead and writes parameters, moments, loss, and convergence
##      flags to `res/*_<type>.txt`.
##
## Worker-type index (matches the order returned by `read_data()`):
##   1  m_usk  Male   Unskilled
##   2  m_sk   Male   Skilled
##   3  w_usk  Female Unskilled
##   4  w_sk   Female Skilled
##
## Weighting matrix: W0 = diag(s_k * 1 / mom_std_k^2), where `s_k` are
## type-specific importance multipliers that up-weight the moments that the
## baseline spec otherwise fits poorly (employment-share / transition-rate
## moments at rows 5:10 and the first three income dispersion moments at
## rows 17:19).
##
## Inputs  : `data/ecu_cross_section.txt`, `data/ecu_transition_matrix.txt`,
##           `res/init_<type>.txt`.
## Outputs : `res/param_<type>.txt`, `res/loss_fun_<type>.txt`,
##           `res/convergence_<type>.txt`, `res/moments_<type>.txt`,
##           `res/fixed_param.txt`, `res/global_param.txt`.

using OccupationalChoiceInequality
using Optim, DelimitedFiles, LinearAlgebra

function main(group, groud_id; estimate_flag=true)

  # -----------------------------------------------------------------
  # Data and empirical target moments (+ bootstrap std. errors)
  # -----------------------------------------------------------------
  data = read_data()
  mom = compute_moments_data(data[group])
  mom_std, mom_boot = bootstrap_variance_of_moments(data[group])

  # -----------------------------------------------------------------
  # Initial parameter guess (stored in the transformed/bounded space;
  # `inv_trans` maps back to the unconstrained real line used by Optim).
  # -----------------------------------------------------------------
  x0_trans = readdlm("res/init_" * groud_id * ".txt", ',', Float64)[:]
  x0 = inv_trans(x0_trans)

  # Fixed and global (non-estimated) parameters consumed by `loss_function`:
  #   fp[1] = ρ, monthly discount rate.
  #   gp[1] = N, number of grid points for the productivity state.
  #   gp[2] = xmax, upper bound of the productivity grid.
  fp = [0.1]
  gp = [500, 100.0]

  # -----------------------------------------------------------------
  # Diagonal weighting matrix.
  #   Base weight for moment k is 1 / Var(mom_k) from the bootstrap.
  #   `scale_mom_importance` applies type-specific multipliers to
  #   up- or down-weight moments that the model otherwise fits poorly.
  #   Indices 5:10 cover employment/transition-rate moments; indices
  #   17:19 are the first three income-dispersion moments.
  # -----------------------------------------------------------------
  scale_mom_importance = ones(Float64, length(mom))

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
  # Estimation (or evaluation at the initial guess when estimate_flag=false)
  # -----------------------------------------------------------------
  if estimate_flag

    res = optimize(x -> loss_function(x, fp, gp, mom, W0,
        flag_return_loss=true,
        flag_print_sol_iter=false),
      x0,
      NelderMead(),
      Optim.Options(show_trace=true,
        g_tol=1e-3,
        f_reltol=1e-3,
        x_abstol=1e-3,
        iterations=8000))

    # Recompute moments at the minimizer so we can write the full
    # [mom_model mom_data mom_error diag(W0)] diagnostic table. Ω is the
    # (1/Nsim)*mom_error*mom_error' matrix returned for possible use in
    # two-step efficient weighting; currently unused downstream.
    mom_res, Ω = loss_function(res.minimizer, fp, gp, mom, W0,
      flag_return_loss=false,
      flag_print_sol_iter=false)

    println("Writing files")
    writedlm("res/param_" * groud_id * ".txt", trans(res.minimizer))
    writedlm("res/loss_fun_" * groud_id * ".txt", res.minimum)
    writedlm("res/convergence_" * groud_id * ".txt", Optim.converged(res))
    writedlm("res/fixed_param.txt", fp)
    writedlm("res/global_param.txt", gp)
    writedlm("res/moments_" * groud_id * ".txt", mom_res)

  else

    mom_res, Ω = loss_function(x0, fp, gp, mom, W0,
      flag_return_loss=false,
      flag_print_sol_iter=false)

    # Print each moment row as [mom_model mom_data mom_error diag(W0)].
    for i in eachindex(mom_res[:, 1])
      println(mom_res[i, 1:4])
    end

    # Loss evaluated at x0: (mom_error)' W0 (mom_error).
    loss = (mom_res[:, 3]' * W0 * mom_res[:, 3])[1]
    println("loss = ", loss)

  end

end

# Drive the estimation for every worker type. See header for the index map.
type_worker = [1, 2, 3, 4]
groud_id = ["m_usk", "m_sk", "w_usk", "w_sk"]

for i in eachindex(type_worker)
  println("Estimating group: ", type_worker[i])
  main(type_worker[i], groud_id[i]; estimate_flag=true)
end
