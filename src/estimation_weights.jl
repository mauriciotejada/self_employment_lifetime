# The diagonal SMM weighting matrix in one place; `main_estimation.jl` calls this.
#
#   W0 = diag( s_k / Var(mom_k) ),
#
# where Var(mom_k) is the bootstrap variance of data moment k and s_k are
# type-specific importance multipliers. Moment indices (see
# `src/compute_moments_model.jl`):
#   5:10   income moments (mean, std, bottom-5% mean of wages and of
#          self-employment income),
#   17:19  transitions out of unemployment (U->U, U->E, U->SE),
#   22, 24 annual E->SE and SE->E transitions (multiplier 5 for every type; at
#          multiplier 1 the two rows carried about 2% of the loss each while the
#          model underpredicted both flows by half for unskilled men at the
#          screened starting values),
#   32:34  E<->SE mover income changes (multiplier 10 for every type; these are
#          the moments that identify βs when every self-employment offer is
#          acceptable, and at multiplier 1 they carried 0-4% of the loss each
#          despite misses of 0.2-0.8 log points, so βs would have been pinned
#          down by the duration rows instead).
# Every moment not set below has multiplier 1.
#
# NOTE (Mauricio, 2026-12-01). Some moments are rescaled to obtain a better fit.
# Without the rescaling (all s_k = 1, re-estimated from the estimates reported in the
# paper) the main parameters survive, 61 of the 68 moving by less than one standard
# error, but the fit is worse, above all for the destinations of the unemployed
# (rows 17:19) and for the dispersion of self-employment income (row 9) of skilled men
# and unskilled women.
#
# Worker-type index (order of `read_data()`): 1 m_usk, 2 m_sk, 3 w_usk, 4 w_sk.
# Rows 5, 6, 8, 9 are the mean and SD of income below the 99.9th percentile of each
# state (TOP_TRIM), which makes them far more precise (the bootstrap SD of the SD of
# self-employment income falls by 1.5-7 times). Their multipliers were tuned on the
# untrimmed moments, so each is rescaled by the ratio of the trimmed to the untrimmed
# bootstrap variance (three significant digits): the effective weight of every row is
# the one chosen before, and the trim changes only the targets (computed with
# bootstrap_variance_of_moments, 500 draws, seed 170678); the untrimmed values are in
# the comments.
function moment_weights(group::Int, mom_std::AbstractArray)   # n-vector or n×1 matrix (bootstrap_variance_of_moments returns the latter)
    s = ones(Float64, length(mom_std))
    if group == 1      # m_usk
        s[5:10] = [0.464, 2.88, (1.0 / 3.0), 0.650, 13.6, (1.0 / 20.0)]   # untrimmed: [1/2, 7, 1/3, 1, 200, 1/20]
        s[17] = 100.0; s[18:19] .= 50.0   # u row in spells; 18-19 are complements
    elseif group == 2  # m_sk
        s[5:10] = [0.981, 3.98, (1.0 / 3.0), 0.531, 5.85, (1.0 / 40.0)]   # untrimmed: [1, 5, 1/3, 1, 300, 1/40]
        s[17] = 100.0; s[18:19] .= 50.0   # u row in spells; 18-19 are complements
    elseif group == 3  # w_usk
        s[5:10] = [0.864, 2.89, (1.0 / 3.0), 0.648, 9.48, (1.0 / 20.0)]   # untrimmed: [1, 20, 1/3, 1, 400, 1/20]
        s[17] = 100.0; s[18:19] .= 50.0   # u row in spells; 18-19 are complements
    elseif group == 4  # w_sk
        s[5:10] = [0.974, 3.85, (1.0 / 3.0), 0.877, 10.9, (1.0 / 40.0)]   # untrimmed: [1, 5, 1/3, 1, 25, 1/40]
        s[17] = 100.0; s[18:19] .= 50.0   # u row in spells; 18-19 are complements
    else
        error("moment_weights: unknown worker-type index $group")
    end
    s[22] = 5.0; s[24] = 5.0        # annual E->SE, SE->E flows (item 7)
    s[32:34] .= 10.0                # E<->SE mover income changes (item 4)
    s[26:29] .= 10.0                # separations into u by income half (at 1 they carried 0.5-1.6% of the loss)
    s[30:31] .= 50.0                # stayers' income growth net of trend. At 1 the SE row carried 0.0-0.2%
                                    # of the loss although the model missed it by 7 bootstrap SDs (m_usk, w_usk, w_sk); at 50 it carries 3-7% at the
                                    # start (0.4% for m_sk, miss 1.5 SDs). The E row gets the same weight so the ladder is held in both states.
    s[31] = 100.0                   # SE stayers' growth still missed by 3-7 bootstrap SDs
                                    # (m_usk, w_usk, w_sk; 7-12% of the loss); at 100 it carries 10-16% at the start. Row 30 (E) fits and stays at 50.
    s[2] = 5.0                      # unemployment rate. With the spell row fitted, the model's u rate was 35-46% short (16-26
                                    # bootstrap SDs, 2-12% of the loss); at 5 it carries 9-37% at the start. Kept moderate: part of the gap is
                                    # churning (annual u->u 0.24-0.35 in the data, 80% new spells) and o->u entry, which the model does not have.
    return diagm(s .* (1.0 ./ (vec(mom_std) .^ 2)))
end
