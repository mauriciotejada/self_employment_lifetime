# ---------------------------------------------------------------------
# Two small helpers used by the table generators below.
#
# `fixed_dec(x, d)` renders a number with exactly `d` decimals (the generators
# interpolated `round(x, digits=d)`, which drops trailing zeros: 3.17 next to
# 6.218). NaN renders as "$-$"; negative numbers are set in math mode so the
# minus sign is typeset correctly. Written without Printf, which is not a
# dependency of this package.
#
# `strip_math_wrap(t)` undoes a side effect of LaTeXStrings: `L"..."` wraps the
# whole string in `$ ... $` when the string itself contains no `$`, so tables
# with no math in them were written as `$\begin{table} ... \end{table}$` and
# had to be fixed by hand in the paper's copy.
# ---------------------------------------------------------------------
function fixed_dec(x::Real, d::Int)
    isnan(x) && return raw"$-$"
    r = round(Float64(x), digits = d)
    r == 0.0 && (r = 0.0)                       # avoid "-0.0"
    neg = r < 0
    a = abs(r)
    ip = floor(Int, a)
    fp = round(Int, (a - ip) * 10.0^d)
    if fp >= 10^d                               # guard against 0.9999… rounding up
        ip += 1
        fp -= 10^d
    end
    body = d == 0 ? string(ip) : string(ip) * "." * lpad(string(fp), d, '0')
    return neg ? "\$-" * body * "\$" : body
end

# Table style: every table body and note is set in \footnotesize (captions keep the normal
# size); main.tex sets the tables single-spaced. Without it, the 1.3 line spread of the paper
# and the normal/small sizes would make Tables 5, B.1, B.4 and B.5 taller than the page and
# Tables 6 and B.4 wider.
function strip_math_wrap(t)
    str = String(t)
    if startswith(str, "\$\\begin{table}")
        str = str[nextind(str, 1):end]
        str = rstrip(str)
        endswith(str, "\$") && (str = str[1:prevind(str, lastindex(str))])
        str = String(rstrip(str)) * "\n"
    end
    return str
end

function table_descriptive_stats(data; dec = 3, file_name = "DescStats")

    # `data` is the 16 × 4 matrix written to `res/descriptive_stats.txt` by
    # `main_descriptive_stats.jl`. Columns are worker types in the order
    # (m_usk, m_sk, w_usk, w_sk); row layout matches the table below.
    # Cells are rendered with a fixed number of decimals. The durations header states the
    # units, and the table note explains what the survey question measures (years in the
    # occupation, ENEMDU p45, taken at the midpoint of the completed year, not restarting
    # on a change of state) and how the model counterparts are defined.
    d = fixed_dec.(data, dec)
    m_usk = d[:, 1]
    m_sk  = d[:, 2]
    w_usk = d[:, 3]
    w_sk  = d[:, 4]

    # Row 16 is a count — render as Int (from the unrounded input).
    n_m_usk = Int(round(data[16, 1], digits=0))
    n_m_sk  = Int(round(data[16, 2], digits=0))
    n_w_usk = Int(round(data[16, 3], digits=0))
    n_w_sk  = Int(round(data[16, 4], digits=0))

    file_full_path = "res/tables/" * file_name * ".tex"
    io = open(file_full_path, "w")

    table = L"""
    \begin{table}
        \centering
        \begin{threeparttable}
        \caption{Descriptive Statistics of the Cross-Section} \label{tab:desc_stats}
        \footnotesize
        \begin{tabular}{lccccc}\toprule
        Statistic &\multicolumn{2}{c}{Men} &\multicolumn{2}{c}{Women} \\\cmidrule{1-5}
        &Unskilled &Skilled &Unskilled &Skilled \\\midrule
        \multicolumn{5}{c}{Labor Market States (Proportions)} \\ \midrule
        Non-participation                        &%$(m_usk[1]) &%$(m_sk[1]) &%$(w_usk[1]) &%$(w_sk[1]) \\
        Unemployment                             &%$(m_usk[2]) &%$(m_sk[2]) &%$(w_usk[2]) &%$(w_sk[2]) \\
        Employment                               &%$(m_usk[3]) &%$(m_sk[3]) &%$(w_usk[3]) &%$(w_sk[3]) \\
        Self-Employment                          &%$(m_usk[4]) &%$(m_sk[4]) &%$(w_usk[4]) &%$(w_sk[4]) \\ \midrule
        \multicolumn{5}{c}{Labor Income (US dollars per hour)} \\ \midrule
        Mean of Wage in Employment               &%$(m_usk[5]) &%$(m_sk[5]) &%$(w_usk[5]) &%$(w_sk[5]) \\
        Std of Wages in Employment               &%$(m_usk[6]) &%$(m_sk[6]) &%$(w_usk[6]) &%$(w_sk[6]) \\
        Mean of Earnings in Self-Employment      &%$(m_usk[7]) &%$(m_sk[7]) &%$(w_usk[7]) &%$(w_sk[7]) \\
        Std of Net Earnings in Self-Employment   &%$(m_usk[8]) &%$(m_sk[8]) &%$(w_usk[8]) &%$(w_sk[8]) \\ \midrule
        \multicolumn{5}{c}{Elapsed Durations (years, except unemployment in months)} \\ \midrule
        Unemployment                             &%$(m_usk[9]) &%$(m_sk[9]) &%$(w_usk[9]) &%$(w_sk[9]) \\
        Employment                               &%$(m_usk[10]) &%$(m_sk[10]) &%$(w_usk[10]) &%$(w_sk[10]) \\
        Employment (with wages below the median) &%$(m_usk[11]) &%$(m_sk[11]) &%$(w_usk[11]) &%$(w_sk[11]) \\
        Employment (with wages above the median) &%$(m_usk[12]) &%$(m_sk[12]) &%$(w_usk[12]) &%$(w_sk[12]) \\
        Self-Employment                                  &%$(m_usk[13]) &%$(m_sk[13]) &%$(w_usk[13]) &%$(w_sk[13]) \\
        Self-Employment (with earnings below the median) &%$(m_usk[14]) &%$(m_sk[14]) &%$(w_usk[14]) &%$(w_sk[14]) \\
        Self-Employment (with earnings above the median) &%$(m_usk[15]) &%$(m_sk[15]) &%$(w_usk[15]) &%$(w_sk[15]) \\ \midrule
        Number of Observations                           &%$(n_m_usk) &%$(n_m_sk)  &%$(n_w_usk) &%$(n_w_sk) \\
        \bottomrule
        \end{tabular}
        \begin{tablenotes}
        \footnotesize
        \item \textsc{Note:} Pooled ENEMDU cross sections, 2022--2024, urban residents aged 25--55. Labor-market state proportions are shares of each group's population. Durations are not computed from the panel: they are self-reported in the cross section and refer to spells in progress at the interview date. For wage employees and the self-employed, duration is the number of years the respondent reports having worked in the current occupation; it does not seem to restart when a worker moves between wage employment and self-employment within an occupation. For the unemployed, it is the number of weeks the respondent has been searching for work. ``Below'' and ``above the median'' split each working state at the median hourly income of the group. The means and standard deviations of income use every worker; those in Table~\ref{tab:moments_fit} leave out the top 0.1 percent of incomes of each state.
        \end{tablenotes}
        \end{threeparttable}
    \end{table}
    """

    write(io, strip_math_wrap(table))
    close(io)

end

function table_transition_matrices(data; dec = 3, file_name = "TransMatrix")

    # `data` is the 12 × 3 matrix written to `res/transition_matrices.txt` by
    # `main_descriptive_stats.jl`: four 3×3 row-normalized transition matrices
    # stacked in the order (m_usk, m_sk, w_usk, w_sk); within each block the
    # rows/cols index origin/destination in {U, E, SE}.
    d = fixed_dec.(data, dec)
    m_usk = d[1:3,   :]
    m_sk  = d[4:6,   :]
    w_usk = d[7:9,   :]
    w_sk  = d[10:12, :]

    file_full_path = "res/tables/" * file_name * ".tex"
    io = open(file_full_path, "w")

    table = L"""
    \begin{table}
        \centering
        \begin{threeparttable}
        \caption{Yearly Transition Matrix}
        \footnotesize

        \begin{tabular}{lcccc}\toprule
        From / To &Unemployment &Employment &Self-Employment \\\midrule
        \multicolumn{4}{c}{Men, Unskilled} \\ \midrule
        Unemployment    &%$(m_usk[1,1]) &%$(m_usk[1,2]) &%$(m_usk[1,3]) \\
        Employment      &%$(m_usk[2,1]) &%$(m_usk[2,2]) &%$(m_usk[2,3]) \\
        Self-Employment &%$(m_usk[3,1]) &%$(m_usk[3,2]) &%$(m_usk[3,3]) \\ \midrule
        \multicolumn{4}{c}{Men, Skilled} \\\midrule
        Unemployment    &%$(m_sk[1,1]) &%$(m_sk[1,2]) &%$(m_sk[1,3]) \\
        Employment      &%$(m_sk[2,1]) &%$(m_sk[2,2]) &%$(m_sk[2,3]) \\
        Self-Employment &%$(m_sk[3,1]) &%$(m_sk[3,2]) &%$(m_sk[3,3]) \\\midrule
        \multicolumn{4}{c}{Women, Unskilled} \\\midrule
        Unemployment    &%$(w_usk[1,1]) &%$(w_usk[1,2]) &%$(w_usk[1,3]) \\
        Employment      &%$(w_usk[2,1]) &%$(w_usk[2,2]) &%$(w_usk[2,3]) \\
        Self-Employment &%$(w_usk[3,1]) &%$(w_usk[3,2]) &%$(w_usk[3,3]) \\\midrule
        \multicolumn{4}{c}{Women, Skilled} \\\midrule
        Unemployment    &%$(w_sk[1,1]) &%$(w_sk[1,2]) &%$(w_sk[1,3]) \\
        Employment      &%$(w_sk[2,1]) &%$(w_sk[2,2]) &%$(w_sk[2,3]) \\
        Self-Employment &%$(w_sk[3,1]) &%$(w_sk[3,2]) &%$(w_sk[3,3]) \\
        \bottomrule
        \end{tabular}

        \label{tab:trans_matrix}
        \begin{tablenotes}
        \footnotesize
        \item \textsc{Note:} ENEMDU, two waves of the rotating panel, 2021--2022 and 2022--2023, urban residents aged 25--55. Each individual is observed at two interviews approximately twelve months apart. Probabilities are conditional on participating in the labor market at both interviews.
        \end{tablenotes}
        \end{threeparttable}
    \end{table}
    """

    write(io, strip_math_wrap(table))
    close(io)

end

function table_estimated_params(data; dec = 3, file_name = "EstimatedParameters")

    # Parameter point estimates (col 1) and asymptotic standard errors (col 2) per worker
    # type. Vectors of length 17 in the order used by `search_model_from_vector` (βs is
    # the 17th).
    # Every rate is reported in ANNUAL units, the units in which the model is solved and
    # simulated (ρ = 0.1 per year; the monthly probability of an event is rate × DT,
    # DT = 1/12). η1 enters η(x) = η0 + η1 exp(-η1 x) both as a rate and as the decay in
    # income and so has no monthly counterpart.
    p_m_usk = fixed_dec.(data[1][:,1], dec)
    s_m_usk = round.(data[1][:,2], digits=dec+1)
    p_m_sk  = fixed_dec.(data[2][:,1], dec)
    s_m_sk  = round.(data[2][:,2], digits=dec+1)
    p_w_usk = fixed_dec.(data[3][:,1], dec)
    s_w_usk = round.(data[3][:,2], digits=dec+1)
    p_w_sk  = fixed_dec.(data[4][:,1], dec)
    s_w_sk  = round.(data[4][:,2], digits=dec+1)

    # If any standard error is NaN (main_tables.jl sets them to NaN when
    # res/se_asym_<type>.txt is missing), NO standard error is shown and the note says they
    # are pending.
    se_pending = any(isnan, vcat(s_m_usk, s_m_sk, s_w_usk, s_w_sk))
    fmt_se(x) = (se_pending || isnan(x)) ? "--" : fixed_dec(x, dec + 1)
    se_note = se_pending ?
        "Standard errors are pending." :
        # Asymptotic standard errors (main_asymptotic_se.jl); the lower bounds are mentioned
        # in the footnote of Section 3.4.
        "Asymptotic standard errors. They include the sampling variance of the data moments, estimated with 500 bootstrap samples of the data, and the simulation variance, estimated with 30 independent simulations at the estimates."

    # Loss values at the minimum, one per worker type (cast to Int so they
    # render as e.g. 33099 rather than 33099.0).
    loss_m_usk = Int(round(data[5][1], digits=0))
    loss_m_sk  = Int(round(data[6][1], digits=0))
    loss_w_usk = Int(round(data[7][1], digits=0))
    loss_w_sk  = Int(round(data[8][1], digits=0))

    # Fixed (non-estimated) parameters. fp[1] = ρ, annual discount rate.
    fp = round.(data[9], digits=dec)

    file_full_path = "res/tables/" * file_name * ".tex"
    io = open(file_full_path, "w")

    # `L"..."` (from LaTeXStrings) keeps LaTeX syntax as-is: bare `\` and
    # `$` are literal. Interpolation uses `%$(...)` instead of `$(...)`.
    table = L"""
    \begin{table}[!htp]
        \centering
        \begin{threeparttable}
        \caption{Estimated Parameters}\label{tab:estimates}
        \footnotesize
        %\resizebox{\textwidth}{!}{ % use this if the table is too large
        \begin{tabular}{lccccccccc}\toprule
        Parameter &\multicolumn{4}{c}{Men} &\multicolumn{4}{c}{Women} \\\cmidrule{2-9}
        &\multicolumn{2}{c}{Unskilled} &\multicolumn{2}{c}{Skilled} &\multicolumn{2}{c}{Unskilled} &\multicolumn{2}{c}{Skilled} \\\cmidrule{2-9}
        &Value &Std.Err. &Value &Std.Err. &Value &Std.Err. &Value &Std.Err. \\\midrule
        \multicolumn{9}{c}{Panel A. Arrival Rates} \\ \midrule
        $\lambda^u$ &%$(p_m_usk[1])  &%$(fmt_se(s_m_usk[1]))  &%$(p_m_sk[1])  &%$(fmt_se(s_m_sk[1]))  &%$(p_w_usk[1])  &%$(fmt_se(s_w_usk[1]))  &%$(p_w_sk[1])  &%$(fmt_se(s_w_sk[1]))  \\
        $\lambda^e$ &%$(p_m_usk[2])  &%$(fmt_se(s_m_usk[2]))  &%$(p_m_sk[2])  &%$(fmt_se(s_m_sk[2]))  &%$(p_w_usk[2])  &%$(fmt_se(s_w_usk[2]))  &%$(p_w_sk[2])  &%$(fmt_se(s_w_sk[2]))  \\
        $\lambda^s$ &%$(p_m_usk[3])  &%$(fmt_se(s_m_usk[3]))  &%$(p_m_sk[3])  &%$(fmt_se(s_m_sk[3]))  &%$(p_w_usk[3])  &%$(fmt_se(s_w_usk[3]))  &%$(p_w_sk[3])  &%$(fmt_se(s_w_sk[3]))  \\
        $\delta^u$  &%$(p_m_usk[4])  &%$(fmt_se(s_m_usk[4]))  &%$(p_m_sk[4])  &%$(fmt_se(s_m_sk[4]))  &%$(p_w_usk[4])  &%$(fmt_se(s_w_usk[4]))  &%$(p_w_sk[4])  &%$(fmt_se(s_w_sk[4]))  \\
        $\delta^e$  &%$(p_m_usk[5])  &%$(fmt_se(s_m_usk[5]))  &%$(p_m_sk[5])  &%$(fmt_se(s_m_sk[5]))  &%$(p_w_usk[5])  &%$(fmt_se(s_w_usk[5]))  &%$(p_w_sk[5])  &%$(fmt_se(s_w_sk[5]))  \\
        $\delta^s$  &%$(p_m_usk[6])  &%$(fmt_se(s_m_usk[6]))  &%$(p_m_sk[6])  &%$(fmt_se(s_m_sk[6]))  &%$(p_w_usk[6])  &%$(fmt_se(s_w_usk[6]))  &%$(p_w_sk[6])  &%$(fmt_se(s_w_sk[6]))  \\
        \midrule
        \multicolumn{9}{c}{Panel B. Termination Rates} \\ \midrule
        $\eta^e_0$  &%$(p_m_usk[7])  &%$(fmt_se(s_m_usk[7]))  &%$(p_m_sk[7])  &%$(fmt_se(s_m_sk[7]))  &%$(p_w_usk[7])  &%$(fmt_se(s_w_usk[7]))  &%$(p_w_sk[7])  &%$(fmt_se(s_w_sk[7]))  \\
        $\eta^s_0$  &%$(p_m_usk[8])  &%$(fmt_se(s_m_usk[8]))  &%$(p_m_sk[8])  &%$(fmt_se(s_m_sk[8]))  &%$(p_w_usk[8])  &%$(fmt_se(s_w_usk[8]))  &%$(p_w_sk[8])  &%$(fmt_se(s_w_sk[8]))  \\
        $\eta^e_1$  &%$(p_m_usk[9])  &%$(fmt_se(s_m_usk[9]))  &%$(p_m_sk[9])  &%$(fmt_se(s_m_sk[9]))  &%$(p_w_usk[9])  &%$(fmt_se(s_w_usk[9]))  &%$(p_w_sk[9])  &%$(fmt_se(s_w_sk[9]))  \\
        $\eta^s_1$  &%$(p_m_usk[10]) &%$(fmt_se(s_m_usk[10])) &%$(p_m_sk[10]) &%$(fmt_se(s_m_sk[10])) &%$(p_w_usk[10]) &%$(fmt_se(s_w_usk[10])) &%$(p_w_sk[10]) &%$(fmt_se(s_w_sk[10])) \\
        \midrule
        \multicolumn{9}{c}{Panel C. Income Offers} \\ \midrule
        $\mu_e$     &%$(p_m_usk[11]) &%$(fmt_se(s_m_usk[11])) &%$(p_m_sk[11]) &%$(fmt_se(s_m_sk[11])) &%$(p_w_usk[11]) &%$(fmt_se(s_w_usk[11])) &%$(p_w_sk[11]) &%$(fmt_se(s_w_sk[11])) \\
        $\sigma_e$  &%$(p_m_usk[12]) &%$(fmt_se(s_m_usk[12])) &%$(p_m_sk[12]) &%$(fmt_se(s_m_sk[12])) &%$(p_w_usk[12]) &%$(fmt_se(s_w_usk[12])) &%$(p_w_sk[12]) &%$(fmt_se(s_w_sk[12])) \\
        $\mu_s$     &%$(p_m_usk[13]) &%$(fmt_se(s_m_usk[13])) &%$(p_m_sk[13]) &%$(fmt_se(s_m_sk[13])) &%$(p_w_usk[13]) &%$(fmt_se(s_w_usk[13])) &%$(p_w_sk[13]) &%$(fmt_se(s_w_sk[13])) \\
        $\sigma_s$  &%$(p_m_usk[14]) &%$(fmt_se(s_m_usk[14])) &%$(p_m_sk[14]) &%$(fmt_se(s_m_sk[14])) &%$(p_w_usk[14]) &%$(fmt_se(s_w_usk[14])) &%$(p_w_sk[14]) &%$(fmt_se(s_w_sk[14])) \\
        \midrule
        \multicolumn{9}{c}{Panel D. Flow Values and Participation} \\ \midrule
        $\beta^{u}$ &%$(p_m_usk[15]) &%$(fmt_se(s_m_usk[15])) &%$(p_m_sk[15]) &%$(fmt_se(s_m_sk[15])) &%$(p_w_usk[15]) &%$(fmt_se(s_w_usk[15])) &%$(p_w_sk[15]) &%$(fmt_se(s_w_sk[15])) \\
        $\beta^{s}$ &%$(p_m_usk[17]) &%$(fmt_se(s_m_usk[17])) &%$(p_m_sk[17]) &%$(fmt_se(s_m_sk[17])) &%$(p_w_usk[17]) &%$(fmt_se(s_w_usk[17])) &%$(p_w_sk[17]) &%$(fmt_se(s_w_sk[17])) \\
        $\gamma$    &%$(p_m_usk[16]) &%$(fmt_se(s_m_usk[16])) &%$(p_m_sk[16]) &%$(fmt_se(s_m_sk[16])) &%$(p_w_usk[16]) &%$(fmt_se(s_w_usk[16])) &%$(p_w_sk[16]) &%$(fmt_se(s_w_sk[16])) \\
        \midrule
        Loss &\multicolumn{2}{c}{%$(loss_m_usk)} &\multicolumn{2}{c}{%$(loss_m_sk)} &\multicolumn{2}{c}{%$(loss_w_usk)} &\multicolumn{2}{c}{%$(loss_w_sk)} \\
        \bottomrule
        \end{tabular}
        \begin{tablenotes}
        \footnotesize
        \item \textsc{Note:} %$(se_note) In the estimation procedure, 15,000 individuals are simulated over a 50-year period. All rates are annual: the arrival rates $\lambda$ and $\delta$, the termination parameters, with termination rate $\eta(x)=\eta_0+\eta_1 e^{-\eta_1 x}$ per year at hourly income $x$, and the discount rate $\rho$, which is set to %$(fp[1]). $\beta^{u}$ and $\beta^{s}$ are in U.S. dollars per hour; $\beta^{s}$ is the non-pecuniary value of self-employment relative to wage work.
        \end{tablenotes}
        \end{threeparttable}
    \end{table}
    """

    write(io, table)
    close(io)

end

function table_implied_values(data; implied_se = nothing, dec = 3, file_name = "ImpliedValues")

    # `data[i][:,1]` is the length-17 parameter vector for worker type `i` in the order
    # (m_usk, m_sk, w_usk, w_sk), matching `table_estimated_params`.
    # The 14 values come from `implied_values` (src/asymptotic_se.jl), the same function
    # whose derivatives give their delta-method standard errors, so the table and its
    # standard errors cannot drift apart.
    # Row k of `implied_values`: 1-3 mean months between job offers in U, E, SE (12/λ);
    # 4-6 the same for self-employment opportunities (12/δ); 7-8 mean years to a termination
    # shock at the mean offer, 1/(η0 + η1 exp(-η1 · mean offer)), in E and SE; 9-10 mean and SD of the
    # wage-offer distribution LN(μE, σE); 11-12 the same for self-employment income
    # LN(μSE, σSE); 13-14 βs in dollars per hour and as a percentage of the mean
    # self-employment income offer. `implied_se`, if given, is a 4-tuple of 14-vectors of
    # standard errors (res/implied_se_<type>.txt, column 2), shown in parentheses below each
    # value; otherwise the table shows the values only, as before.
    vals = reduce(hcat, [implied_values(vec(data[j][:, 1])) for j in 1:4])           # 14 × 4
    ses  = implied_se === nothing ? fill(NaN, 14, 4) : reduce(hcat, [vec(implied_se[j]) for j in 1:4])
    decs = fill(dec, 14); decs[14] = 1
    show_se = !all(isnan, ses)

    function rows(labels, ks)
        out = ""
        for (label, k) in zip(labels, ks)
            out *= "    " * label * " &" * join(fixed_dec.(vals[k, :], decs[k]), " &") * " \\\\\n"
            if show_se
                out *= "    &" * join([isnan(x) ? "" : "(" * fixed_dec(x, decs[k]) * ")" for x in ses[k, :]], " &") * " \\\\\n"
            end
        end
        return out
    end
    header(title) = "    \\midrule\n    \\multicolumn{5}{c}{" * title * "} \\\\\n    \\midrule\n"

    body = header("Average arrival of job offers (months)") *
           rows(["Unemployed", "Employees", "Self-Employed"], 1:3) *
           header("Average arrival of self-employed opportunities (months)") *
           rows(["Unemployed", "Employees", "Self-Employed"], 4:6) *
           header("Average arrival of termination shocks (years)") *
           rows(["Employees", "Self-Employed"], 7:8) *
           header("Offered wages (U.S. dollars per hour)") *
           rows(["Mean", "Standard Deviation"], 9:10) *
           header("Potential self-employment income (U.S. dollars per hour)") *
           rows(["Mean", "Standard Deviation"], 11:12) *
           header("Non-pecuniary value of self-employment relative to wage work") *
           rows(["U.S. dollars per hour", "Percent of mean potential self-employment income"], 13:14)

    note = show_se ?
        "    \\begin{tablenotes}\n    \\footnotesize\n    \\item \\textsc{Note:} Standard errors in parentheses, by the delta method from the asymptotic covariance matrix of the parameter estimates in Table~\\ref{tab:estimates}. Termination shocks are evaluated at the mean offer.\n    \\end{tablenotes}\n" :
        ""

    table = "\\begin{table}\n" *
            "    \\centering\n" *
            "    \\begin{threeparttable}\n" *
            "    \\caption{Implied Values} \\label{tab:implied_values}\n" *
            "    \\footnotesize\n" *
            "    \\begin{tabular}{lcccc}\\toprule\n" *
            "    Labor Market State &\\multicolumn{2}{c}{Men} &\\multicolumn{2}{c}{Women} \\\\\\cmidrule{2-5}\n" *
            "    &Unskilled &Skilled &Unskilled &Skilled \\\\\n" *
            body *
            "    \\bottomrule\n" *
            "    \\end{tabular}\n" *
            note *
            "    \\end{threeparttable}\n" *
            "\\end{table}\n"

    file_full_path = "res/tables/" * file_name * ".tex"
    io = open(file_full_path, "w")
    write(io, table)   # a plain String: no LaTeXStrings wrapper to strip
    close(io)

end


function table_fit(data; dec = 3, file_name = "MomentsFit")

    # Rows 8-10 are self-employment income moments, conditional on s. The below/above-median
    # duration rows are labelled explicitly instead of through M1/M2.

    # `data[i]` is the 34-row moments matrix for worker type `i`, in the order
    # (m_usk, m_sk, w_usk, w_sk) — same layout written to `res/moments_*.txt`
    # by the estimation driver. Column 1 is the model moment and column 2 is
    # the data moment (columns 3-4 hold the residual and its weight and are
    # not used here). Row order matches `compute_moments_model` /
    # `compute_moments_data`:
    #   1-4   : labor-market shares (np, u, e, s)
    #   5-10  : wage / SE-income mean, std, P5 (E, SE)
    #   11-16 : state-duration mean/std (U, E, SE)
    #   17-25 : 3×3 transition probabilities (rows U/E/SE to cols U/E/SE)
    #   26-29 : annual separation rates into u below/above the median income in E and SE
    #   30-31 : mean annual change in log wage/earnings of stayers (E, SE)
    #   32-34 : E->SE movers: share with an income cut, median dlog income; SE->E movers: median dlog income

    m_m_usk = fixed_dec.(data[1][:, 1], dec)  # model
    d_m_usk = fixed_dec.(data[1][:, 2], dec)  # data
    m_m_sk  = fixed_dec.(data[2][:, 1], dec)
    d_m_sk  = fixed_dec.(data[2][:, 2], dec)
    m_w_usk = fixed_dec.(data[3][:, 1], dec)
    d_w_usk = fixed_dec.(data[3][:, 2], dec)
    m_w_sk  = fixed_dec.(data[4][:, 1], dec)
    d_w_sk  = fixed_dec.(data[4][:, 2], dec)

    file_full_path = "res/tables/" * file_name * ".tex"
    io = open(file_full_path, "w")

    table = L"""
    \begin{table}
        \centering
        \begin{threeparttable}
        \caption{Moments Fit} \label{tab:moments_fit}
        \footnotesize
        \begin{tabular}{lccccccccc}\toprule
        Statistic &\multicolumn{4}{c}{Men} &\multicolumn{4}{c}{Women} \\\cmidrule{2-9}
        &\multicolumn{2}{c}{Unskilled} &\multicolumn{2}{c}{Skilled} &\multicolumn{2}{c}{Unskilled} &\multicolumn{2}{c}{Skilled} \\\cmidrule{2-9}
        &Model &Data &Model &Data &Model &Data &Model &Data \\\midrule
        $np$ &%$(m_m_usk[1]) &%$(d_m_usk[1]) &%$(m_m_sk[1]) &%$(d_m_sk[1]) &%$(m_w_usk[1]) &%$(d_w_usk[1]) &%$(m_w_sk[1]) &%$(d_w_sk[1]) \\
        $u$  &%$(m_m_usk[2]) &%$(d_m_usk[2]) &%$(m_m_sk[2]) &%$(d_m_sk[2]) &%$(m_w_usk[2]) &%$(d_w_usk[2]) &%$(m_w_sk[2]) &%$(d_w_sk[2]) \\
        $e$  &%$(m_m_usk[3]) &%$(d_m_usk[3]) &%$(m_m_sk[3]) &%$(d_m_sk[3]) &%$(m_w_usk[3]) &%$(d_w_usk[3]) &%$(m_w_sk[3]) &%$(d_w_sk[3]) \\
        $s$  &%$(m_m_usk[4]) &%$(d_m_usk[4]) &%$(m_m_sk[4]) &%$(d_m_sk[4]) &%$(m_w_usk[4]) &%$(d_w_usk[4]) &%$(m_w_sk[4]) &%$(d_w_sk[4]) \\
        %\midrule
        $E[w|e]$  &%$(m_m_usk[5])  &%$(d_m_usk[5])  &%$(m_m_sk[5])  &%$(d_m_sk[5])  &%$(m_w_usk[5])  &%$(d_w_usk[5])  &%$(m_w_sk[5])  &%$(d_w_sk[5])  \\
        $SD[w|e]$ &%$(m_m_usk[6])  &%$(d_m_usk[6])  &%$(m_m_sk[6])  &%$(d_m_sk[6])  &%$(m_w_usk[6])  &%$(d_w_usk[6])  &%$(m_w_sk[6])  &%$(d_w_sk[6])  \\
        $P5[w|e]$ &%$(m_m_usk[7])  &%$(d_m_usk[7])  &%$(m_m_sk[7])  &%$(d_m_sk[7])  &%$(m_w_usk[7])  &%$(d_w_usk[7])  &%$(m_w_sk[7])  &%$(d_w_sk[7])  \\
        $E[y|s]$  &%$(m_m_usk[8])  &%$(d_m_usk[8])  &%$(m_m_sk[8])  &%$(d_m_sk[8])  &%$(m_w_usk[8])  &%$(d_w_usk[8])  &%$(m_w_sk[8])  &%$(d_w_sk[8])  \\
        $SD[y|s]$ &%$(m_m_usk[9])  &%$(d_m_usk[9])  &%$(m_m_sk[9])  &%$(d_m_sk[9])  &%$(m_w_usk[9])  &%$(d_w_usk[9])  &%$(m_w_sk[9])  &%$(d_w_sk[9])  \\
        $P5[y|s]$ &%$(m_m_usk[10]) &%$(d_m_usk[10]) &%$(m_m_sk[10]) &%$(d_m_sk[10]) &%$(m_w_usk[10]) &%$(d_w_usk[10]) &%$(m_w_sk[10]) &%$(d_w_sk[10]) \\
        %\midrule
        $E[t|u]$  &%$(m_m_usk[11]) &%$(d_m_usk[11]) &%$(m_m_sk[11]) &%$(d_m_sk[11]) &%$(m_w_usk[11]) &%$(d_w_usk[11]) &%$(m_w_sk[11]) &%$(d_w_sk[11]) \\
        $SD[t|u]$ &%$(m_m_usk[12]) &%$(d_m_usk[12]) &%$(m_m_sk[12]) &%$(d_m_sk[12]) &%$(m_w_usk[12]) &%$(d_w_usk[12]) &%$(m_w_sk[12]) &%$(d_w_sk[12]) \\
        $E[t|e]$  &%$(m_m_usk[13]) &%$(d_m_usk[13]) &%$(m_m_sk[13]) &%$(d_m_sk[13]) &%$(m_w_usk[13]) &%$(d_w_usk[13]) &%$(m_w_sk[13]) &%$(d_w_sk[13]) \\
        $SD[t|e]$ &%$(m_m_usk[14]) &%$(d_m_usk[14]) &%$(m_m_sk[14]) &%$(d_m_sk[14]) &%$(m_w_usk[14]) &%$(d_w_usk[14]) &%$(m_w_sk[14]) &%$(d_w_sk[14]) \\
        $E[t|s]$  &%$(m_m_usk[15]) &%$(d_m_usk[15]) &%$(m_m_sk[15]) &%$(d_m_sk[15]) &%$(m_w_usk[15]) &%$(d_w_usk[15]) &%$(m_w_sk[15]) &%$(d_w_sk[15]) \\
        $SD[t|s]$ &%$(m_m_usk[16]) &%$(d_m_usk[16]) &%$(m_m_sk[16]) &%$(d_m_sk[16]) &%$(m_w_usk[16]) &%$(d_w_usk[16]) &%$(m_w_sk[16]) &%$(d_w_sk[16]) \\
        %\midrule
        $Pr[u_{12}|u]$ &%$(m_m_usk[17]) &%$(d_m_usk[17]) &%$(m_m_sk[17]) &%$(d_m_sk[17]) &%$(m_w_usk[17]) &%$(d_w_usk[17]) &%$(m_w_sk[17]) &%$(d_w_sk[17]) \\
        $Pr[e|u,\,e \cup s]$ &%$(m_m_usk[18]) &%$(d_m_usk[18]) &%$(m_m_sk[18]) &%$(d_m_sk[18]) &%$(m_w_usk[18]) &%$(d_w_usk[18]) &%$(m_w_sk[18]) &%$(d_w_sk[18]) \\
        $Pr[s|u,\,e \cup s]$ &%$(m_m_usk[19]) &%$(d_m_usk[19]) &%$(m_m_sk[19]) &%$(d_m_sk[19]) &%$(m_w_usk[19]) &%$(d_w_usk[19]) &%$(m_w_sk[19]) &%$(d_w_sk[19]) \\
        $Pr[u|e]$ &%$(m_m_usk[20]) &%$(d_m_usk[20]) &%$(m_m_sk[20]) &%$(d_m_sk[20]) &%$(m_w_usk[20]) &%$(d_w_usk[20]) &%$(m_w_sk[20]) &%$(d_w_sk[20]) \\
        $Pr[e|e]$ &%$(m_m_usk[21]) &%$(d_m_usk[21]) &%$(m_m_sk[21]) &%$(d_m_sk[21]) &%$(m_w_usk[21]) &%$(d_w_usk[21]) &%$(m_w_sk[21]) &%$(d_w_sk[21]) \\
        $Pr[s|e]$ &%$(m_m_usk[22]) &%$(d_m_usk[22]) &%$(m_m_sk[22]) &%$(d_m_sk[22]) &%$(m_w_usk[22]) &%$(d_w_usk[22]) &%$(m_w_sk[22]) &%$(d_w_sk[22]) \\
        $Pr[u|s]$ &%$(m_m_usk[23]) &%$(d_m_usk[23]) &%$(m_m_sk[23]) &%$(d_m_sk[23]) &%$(m_w_usk[23]) &%$(d_w_usk[23]) &%$(m_w_sk[23]) &%$(d_w_sk[23]) \\
        $Pr[e|s]$ &%$(m_m_usk[24]) &%$(d_m_usk[24]) &%$(m_m_sk[24]) &%$(d_m_sk[24]) &%$(m_w_usk[24]) &%$(d_w_usk[24]) &%$(m_w_sk[24]) &%$(d_w_sk[24]) \\
        $Pr[s|s]$ &%$(m_m_usk[25]) &%$(d_m_usk[25]) &%$(m_m_sk[25]) &%$(d_m_sk[25]) &%$(m_w_usk[25]) &%$(d_w_usk[25]) &%$(m_w_sk[25]) &%$(d_w_sk[25]) \\
        %\midrule
        $Pr[u|e,w < w^{median}]$ &%$(m_m_usk[26]) &%$(d_m_usk[26]) &%$(m_m_sk[26]) &%$(d_m_sk[26]) &%$(m_w_usk[26]) &%$(d_w_usk[26]) &%$(m_w_sk[26]) &%$(d_w_sk[26]) \\
        $Pr[u|e,w > w^{median}]$ &%$(m_m_usk[27]) &%$(d_m_usk[27]) &%$(m_m_sk[27]) &%$(d_m_sk[27]) &%$(m_w_usk[27]) &%$(d_w_usk[27]) &%$(m_w_sk[27]) &%$(d_w_sk[27]) \\
        $Pr[u|s,y < y^{median}]$ &%$(m_m_usk[28]) &%$(d_m_usk[28]) &%$(m_m_sk[28]) &%$(d_m_sk[28]) &%$(m_w_usk[28]) &%$(d_w_usk[28]) &%$(m_w_sk[28]) &%$(d_w_sk[28]) \\
        $Pr[u|s,y > y^{median}]$ &%$(m_m_usk[29]) &%$(d_m_usk[29]) &%$(m_m_sk[29]) &%$(d_m_sk[29]) &%$(m_w_usk[29]) &%$(d_w_usk[29]) &%$(m_w_sk[29]) &%$(d_w_sk[29]) \\
        %\midrule
        $E[\Delta \ln w | e]$ &%$(m_m_usk[30]) &%$(d_m_usk[30]) &%$(m_m_sk[30]) &%$(d_m_sk[30]) &%$(m_w_usk[30]) &%$(d_w_usk[30]) &%$(m_w_sk[30]) &%$(d_w_sk[30]) \\
        $E[\Delta \ln y | s]$ &%$(m_m_usk[31]) &%$(d_m_usk[31]) &%$(m_m_sk[31]) &%$(d_m_sk[31]) &%$(m_w_usk[31]) &%$(d_w_usk[31]) &%$(m_w_sk[31]) &%$(d_w_sk[31]) \\
        %\midrule
        $Pr[y^{\prime}<w \,|\, e \to s]$ &%$(m_m_usk[32]) &%$(d_m_usk[32]) &%$(m_m_sk[32]) &%$(d_m_sk[32]) &%$(m_w_usk[32]) &%$(d_w_usk[32]) &%$(m_w_sk[32]) &%$(d_w_sk[32]) \\
        $Med[\log(y^{\prime}/w) \,|\, e \to s]$ &%$(m_m_usk[33]) &%$(d_m_usk[33]) &%$(m_m_sk[33]) &%$(d_m_sk[33]) &%$(m_w_usk[33]) &%$(d_w_usk[33]) &%$(m_w_sk[33]) &%$(d_w_sk[33]) \\
        $Med[\log(w^{\prime}/y) \,|\, s \to e]$ &%$(m_m_usk[34]) &%$(d_m_usk[34]) &%$(m_m_sk[34]) &%$(d_m_sk[34]) &%$(m_w_usk[34]) &%$(d_w_usk[34]) &%$(m_w_sk[34]) &%$(d_w_sk[34]) \\
        \bottomrule
        \end{tabular}
        \begin{tablenotes}
        \footnotesize
        \item \textsc{Note:} Transition probabilities ($Pr[\cdot|\cdot]$) and the mean change in log hourly income of stayers ($E[\Delta \ln w|e]$, $E[\Delta \ln y|s]$) are annual: between interviews twelve months apart in the data and between simulated cross sections twelve months apart in the model. $Pr[u_{12}|u]$ is the share of the unemployed still in the same spell a year later (in the data, searching for at least 52 weeks at the second interview); $Pr[e|u,\,e \cup s]$ and $Pr[s|u,\,e \cup s]$ are the destinations of the unemployed who work a year later. $Pr[u|e,\cdot]$ and $Pr[u|s,\cdot]$ are the annual separation rates into unemployment below and above the median income of the state at the first date. All changes in log income are net of the change in the mean log income of the state (for movers, the average of the two states) between the two dates. $E[\cdot]$ and $SD[\cdot]$ are the mean and standard deviation of hourly income or of elapsed duration, and $P5$ is the mean of the bottom five percent of incomes. $E[w|e]$, $SD[w|e]$, $E[y|s]$, and $SD[y|s]$ leave out the top 0.1 percent of incomes of each state, in the data and in the model. The last three rows describe workers who move between wage employment and self-employment within the year: the share of moves into self-employment taken at a cut in hourly income, and the median change in log hourly income of movers in each direction.
        \end{tablenotes}
        \end{threeparttable}
    \end{table}
    """

    write(io, table)
    close(io)

end

function tables_lifetime_cross_section(data; dec = 3, file_name = "LifeTimeStartingSE")
    # The third column group is the majority of SPELLS in SE (most_spells_se).

    # `data` is a 5-tuple of 24 × 3 matrices in the order
    # (m_usk, m_sk, w_usk, w_sk, aggregated), each corresponding to the
    # `res_ineq` / `res_ineq_agg` layout written by `main_lifetime.jl`.
    # Columns: 1 = overall, 2 = first_job_se == 1, 3 = most_spells_se == 1
    # (the majority of the worker's spells, not of time, are in SE).
    # Rows read: 1-2 (cross-sectional income), 7-8 (lifetime income),
    # 13 (welfare), 21-22 (low-value share Π^β), 23-24 (income-only share Π^0).

    m_usk = fixed_dec.(data[1], dec)
    m_sk  = fixed_dec.(data[2], dec)
    w_usk = fixed_dec.(data[3], dec)
    w_sk  = fixed_dec.(data[4], dec)
    agg   = fixed_dec.(data[5], dec)

    # Panel A — cross-section income: mean (row 1), std (row 2).
    a_m_usk = [m_usk[1,1], m_usk[2,1], m_usk[1,2], m_usk[2,2], m_usk[1,3], m_usk[2,3]]
    a_m_sk  = [m_sk[1,1],  m_sk[2,1],  m_sk[1,2],  m_sk[2,2],  m_sk[1,3],  m_sk[2,3]]
    a_w_usk = [w_usk[1,1], w_usk[2,1], w_usk[1,2], w_usk[2,2], w_usk[1,3], w_usk[2,3]]
    a_w_sk  = [w_sk[1,1],  w_sk[2,1],  w_sk[1,2],  w_sk[2,2],  w_sk[1,3],  w_sk[2,3]]
    a_agg   = [agg[1,1],   agg[2,1],   agg[1,2],   agg[2,2],   agg[1,3],   agg[2,3]]

    # Panel B — lifetime income: mean (row 7), std (row 8).
    b_m_usk = [m_usk[7,1], m_usk[8,1], m_usk[7,2], m_usk[8,2], m_usk[7,3], m_usk[8,3]]
    b_m_sk  = [m_sk[7,1],  m_sk[8,1],  m_sk[7,2],  m_sk[8,2],  m_sk[7,3],  m_sk[8,3]]
    b_w_usk = [w_usk[7,1], w_usk[8,1], w_usk[7,2], w_usk[8,2], w_usk[7,3], w_usk[8,3]]
    b_w_sk  = [w_sk[7,1],  w_sk[8,1],  w_sk[7,2],  w_sk[8,2],  w_sk[7,3],  w_sk[8,3]]
    b_agg   = [agg[7,1],   agg[8,1],   agg[7,2],   agg[8,2],   agg[7,3],   agg[8,3]]

    # Panel C — welfare (row 13). Std columns are intentionally left blank
    # (rendered as "-") to keep the 6-column layout aligned with Panels A/B.
    c_m_usk = [m_usk[13,1], m_usk[13,2], m_usk[13,3]]
    c_m_sk  = [m_sk[13,1],  m_sk[13,2],  m_sk[13,3]]
    c_w_usk = [w_usk[13,1], w_usk[13,2], w_usk[13,3]]
    c_w_sk  = [w_sk[13,1],  w_sk[13,2],  w_sk[13,3]]
    c_agg   = [agg[13,1],   agg[13,2],   agg[13,3]]

    # Panel C - low-value share of self-employment time, amenity-inclusive Π^β:
    # rows 21 (mean) and 22 (std) of `res_ineq`.
    d_m_usk = [m_usk[21,1], m_usk[22,1], m_usk[21,2], m_usk[22,2], m_usk[21,3], m_usk[22,3]]
    d_m_sk  = [m_sk[21,1],  m_sk[22,1],  m_sk[21,2],  m_sk[22,2],  m_sk[21,3],  m_sk[22,3]]
    d_w_usk = [w_usk[21,1], w_usk[22,1], w_usk[21,2], w_usk[22,2], w_usk[21,3], w_usk[22,3]]
    d_w_sk  = [w_sk[21,1],  w_sk[22,1],  w_sk[21,2],  w_sk[22,2],  w_sk[21,3],  w_sk[22,3]]
    d_agg   = [agg[21,1],   agg[22,1],   agg[21,2],   agg[22,2],   agg[21,3],   agg[22,3]]

    # Panel D - income-only low-value share Π^0 (value functions re-solved at βs = 0):
    # rows 23 (mean) and 24 (std) of `res_ineq`.
    e_m_usk = [m_usk[23,1], m_usk[24,1], m_usk[23,2], m_usk[24,2], m_usk[23,3], m_usk[24,3]]
    e_m_sk  = [m_sk[23,1],  m_sk[24,1],  m_sk[23,2],  m_sk[24,2],  m_sk[23,3],  m_sk[24,3]]
    e_w_usk = [w_usk[23,1], w_usk[24,1], w_usk[23,2], w_usk[24,2], w_usk[23,3], w_usk[24,3]]
    e_w_sk  = [w_sk[23,1],  w_sk[24,1],  w_sk[23,2],  w_sk[24,2],  w_sk[23,3],  w_sk[24,3]]
    e_agg   = [agg[23,1],   agg[24,1],   agg[23,2],   agg[24,2],   agg[23,3],   agg[24,3]]

    file_full_path = "res/tables/" * file_name * ".tex"
    io = open(file_full_path, "w")

    table = L"""
    \begin{table}
        \centering
        \begin{threeparttable}
        \caption{Income and Welfare by First Job and by Majority of Spells in Self-Employment} \label{tab:lifetime_cross_section}
        \footnotesize
        \begin{tabular}{lcccccc}\toprule
        Worker type &\multicolumn{2}{c}{Overall} &\multicolumn{2}{c}{Start as SE} &\multicolumn{2}{c}{Most spells in SE} \\\cmidrule{2-7}
        &Mean &Std &Mean &Std &Mean &Std \\\midrule
        \multicolumn{7}{c}{Panel A. Cross-sectional Income (in Steady State)} \\ \midrule
        Men, unskilled   &%$(a_m_usk[1]) &%$(a_m_usk[2]) &%$(a_m_usk[3]) &%$(a_m_usk[4]) &%$(a_m_usk[5]) &%$(a_m_usk[6]) \\
        Men, skilled     &%$(a_m_sk[1])  &%$(a_m_sk[2])  &%$(a_m_sk[3])  &%$(a_m_sk[4])  &%$(a_m_sk[5])  &%$(a_m_sk[6])  \\
        Women, unskilled &%$(a_w_usk[1]) &%$(a_w_usk[2]) &%$(a_w_usk[3]) &%$(a_w_usk[4]) &%$(a_w_usk[5]) &%$(a_w_usk[6]) \\
        Women, skilled   &%$(a_w_sk[1])  &%$(a_w_sk[2])  &%$(a_w_sk[3])  &%$(a_w_sk[4])  &%$(a_w_sk[5])  &%$(a_w_sk[6])  \\
        Aggregated       &%$(a_agg[1])   &%$(a_agg[2])   &%$(a_agg[3])   &%$(a_agg[4])   &%$(a_agg[5])   &%$(a_agg[6])   \\ \midrule
        \multicolumn{7}{c}{Panel B. Lifetime Income} \\ \midrule
        Men, unskilled   &%$(b_m_usk[1]) &%$(b_m_usk[2]) &%$(b_m_usk[3]) &%$(b_m_usk[4]) &%$(b_m_usk[5]) &%$(b_m_usk[6]) \\
        Men, skilled     &%$(b_m_sk[1])  &%$(b_m_sk[2])  &%$(b_m_sk[3])  &%$(b_m_sk[4])  &%$(b_m_sk[5])  &%$(b_m_sk[6])  \\
        Women, unskilled &%$(b_w_usk[1]) &%$(b_w_usk[2]) &%$(b_w_usk[3]) &%$(b_w_usk[4]) &%$(b_w_usk[5]) &%$(b_w_usk[6]) \\
        Women, skilled   &%$(b_w_sk[1])  &%$(b_w_sk[2])  &%$(b_w_sk[3])  &%$(b_w_sk[4])  &%$(b_w_sk[5])  &%$(b_w_sk[6])  \\
        Aggregated       &%$(b_agg[1])   &%$(b_agg[2])   &%$(b_agg[3])   &%$(b_agg[4])   &%$(b_agg[5])   &%$(b_agg[6])   \\ \midrule
        \multicolumn{7}{c}{Panel C. Proportion of Self-Employment Time in Low-Value Positions, Amenity-Inclusive ($\Pi^{\beta}$)} \\ \midrule
        Men, unskilled   &%$(d_m_usk[1]) &%$(d_m_usk[2]) &%$(d_m_usk[3]) &%$(d_m_usk[4]) &%$(d_m_usk[5]) &%$(d_m_usk[6])  \\
        Men, skilled     &%$(d_m_sk[1])  &%$(d_m_sk[2])  &%$(d_m_sk[3])  &%$(d_m_sk[4])  &%$(d_m_sk[5])  &%$(d_m_sk[6])    \\
        Women, unskilled &%$(d_w_usk[1]) &%$(d_w_usk[2]) &%$(d_w_usk[3]) &%$(d_w_usk[4]) &%$(d_w_usk[5]) &%$(d_w_usk[6])  \\
        Women, skilled   &%$(d_w_sk[1])  &%$(d_w_sk[2])  &%$(d_w_sk[3])  &%$(d_w_sk[4])  &%$(d_w_sk[5])  &%$(d_w_sk[6])    \\
        Aggregated       &%$(d_agg[1])   &%$(d_agg[2])   &%$(d_agg[3])   &%$(d_agg[4])   &%$(d_agg[5])   &%$(d_agg[6])    \\ \midrule
        \multicolumn{7}{c}{Panel D. Proportion of Self-Employment Time in Low-Value Positions, Income Only ($\Pi^{0}$)} \\ \midrule
        Men, unskilled   &%$(e_m_usk[1]) &%$(e_m_usk[2]) &%$(e_m_usk[3]) &%$(e_m_usk[4]) &%$(e_m_usk[5]) &%$(e_m_usk[6])  \\
        Men, skilled     &%$(e_m_sk[1])  &%$(e_m_sk[2])  &%$(e_m_sk[3])  &%$(e_m_sk[4])  &%$(e_m_sk[5])  &%$(e_m_sk[6])    \\
        Women, unskilled &%$(e_w_usk[1]) &%$(e_w_usk[2]) &%$(e_w_usk[3]) &%$(e_w_usk[4]) &%$(e_w_usk[5]) &%$(e_w_usk[6])  \\
        Women, skilled   &%$(e_w_sk[1])  &%$(e_w_sk[2])  &%$(e_w_sk[3])  &%$(e_w_sk[4])  &%$(e_w_sk[5])  &%$(e_w_sk[6])    \\
        Aggregated       &%$(e_agg[1])   &%$(e_agg[2])   &%$(e_agg[3])   &%$(e_agg[4])   &%$(e_agg[5])   &%$(e_agg[6])    \\ \midrule
        \multicolumn{7}{c}{Panel E. Welfare of Participants (in Steady State)} \\ \midrule
        Men, unskilled   &%$(c_m_usk[1]) &$-$ &%$(c_m_usk[2]) &$-$ &%$(c_m_usk[3]) &$-$ \\
        Men, skilled     &%$(c_m_sk[1])  &$-$ &%$(c_m_sk[2])  &$-$ &%$(c_m_sk[3])  &$-$ \\
        Women, unskilled &%$(c_w_usk[1]) &$-$ &%$(c_w_usk[2]) &$-$ &%$(c_w_usk[3]) &$-$ \\
        Women, skilled   &%$(c_w_sk[1])  &$-$ &%$(c_w_sk[2])  &$-$ &%$(c_w_sk[3])  &$-$ \\
        Aggregated       &%$(c_agg[1])   &$-$ &%$(c_agg[2])   &$-$ &%$(c_agg[3])   &$-$ \\
        \bottomrule
        \end{tabular}
        \begin{tablenotes}
        \footnotesize
        \item \textsc{Note:} ``Start as SE'' restricts to individuals whose first job is self-employment; ``Most spells in SE'' restricts to those for whom the majority of their labor-market spells are in self-employment. Cross-sectional statistics are computed at the steady state; lifetime statistics are over the full simulated career. A low-value position is a self-employment position worth less than a wage job paying the mean accepted wage of the worker type; $\Pi^{\beta}$ values positions with the estimated non-pecuniary value of self-employment, $\Pi^{0}$ on income alone (value functions re-solved at $\beta^{s}=0$). Welfare includes the non-pecuniary value of self-employment.
        \end{tablenotes}
        \end{threeparttable}
    \end{table}
    """

    write(io, table)
    close(io)

end

function table_counterfactual_lm(data; dec = 3, file_name = "CounterfactualLM")
    
    # Counterfactual labor-market outcomes.
    #
    # Inputs:
    #   data_b, data_c : 36 × 4 matrices written to `res/outcomes_benchmark.txt`
    #                    and `res/outcomes_counterfactual.txt`. Column order
    #                    follows `labs` in main_counterfactual.jl:
    #                    (m_sk, m_usk, w_sk, w_usk) — different from the
    #                    (m_usk, m_sk, w_usk, w_sk) convention used elsewhere;
    #                    we reorder for display.
    #   data_tot       : 36 × 2 matrix from `res/outcomes_total.txt`
    #                    (col 1 = benchmark, col 2 = no-SE counterfactual).
    #                    Row layout matches `data_b`/`data_c`.
    #
    # Each cell shows "value (ratio)", ratio = no-SE / benchmark (2 decimals).
    # Cells undefined in the no-SE world (SE-specific statistics, NaNs) render
    # as "$-$".

    data_b   = data[1]
    data_c   = data[2]
    data_tot = data[3]

    perm = [2, 1, 4, 3]  # input cols -> display order (m_usk, m_sk, w_usk, w_sk)

    fmt(c, b) = (isnan(c) || isnan(b) || b == 0.0) ? raw"$-$" :
                "$(fixed_dec(c, dec)) ($(fixed_dec(c / b, 2)))"

    row_pt(r)     = join([fmt(data_c[r, j], data_b[r, j]) for j in perm], " &")
    fmt_agg(r_t)  = r_t === nothing ? raw"$-$" : fmt(data_tot[r_t, 2], data_tot[r_t, 1])
    row(lab, r_pt, r_t) = "$lab &" * row_pt(r_pt) * " &" * fmt_agg(r_t)

    # Row selections (shared row index for per-type and aggregated matrices).
    # Rows that are undefined without self-employment (its share, income and duration) are
    # not printed, and the durations header states the units (unemployment in months,
    # employment in years). The aggregate non-participation rate is available in
    # `outcomes_total_scenarios.txt`, but this table reads `outcomes_total.txt`, where it
    # is a placeholder.
    r_np = row("Non-participation",   1,  1)
    r_u  = row("Unemployment",        2,  2)
    r_e  = row("Employment",          3,  3)
    r_se = row("Self-Employment",     4,  4)
    r_mw = row("Mean",                5,  5)
    r_sw = row("Std",                 6,  6)
    r_my = row("Mean",                7,  7)
    r_sy = row("Std",                 8,  8)
    r_du = row("Unemployment",       11, 11)
    r_de = row("Employment",         12, 12)
    r_ds = row("Self-Employment",    13, 13)
    r_ml = row("Mean",                9,  9)
    r_sl = row("Std",                10, 10)

    file_full_path = "res/tables/" * file_name * ".tex"
    io = open(file_full_path, "w")

    table = L"""
    \begin{table}
        \centering
        \begin{threeparttable}
        \caption{Counterfactual: Labor-Market Outcomes without Self-Employment} \label{tab:counterfactual_lm}
        \footnotesize
        \begin{tabular}{lccccc}\toprule
        Statistic &\multicolumn{2}{c}{Men} &\multicolumn{2}{c}{Women} &Aggregated \\\cmidrule{2-5}
        &Unskilled &Skilled &Unskilled &Skilled & \\\midrule
        \multicolumn{6}{c}{Labor Market States (Proportions)} \\ \midrule
        %$(r_np) \\
        %$(r_u)  \\
        %$(r_e)  \\ \midrule
        \multicolumn{6}{c}{Accepted Wage for Employees (in US\$ per hour)} \\ \midrule
        %$(r_mw) \\
        %$(r_sw) \\ \midrule
        \multicolumn{6}{c}{Mean Durations (U in months, E in years)} \\ \midrule
        %$(r_du) \\
        %$(r_de) \\ \midrule
        \multicolumn{6}{c}{Lifetime Income} \\ \midrule
        %$(r_ml) \\
        %$(r_sl) \\
        \bottomrule
        \end{tabular}
        \begin{tablenotes}
        \footnotesize
        \item \textsc{Note:} Each cell shows the counterfactual (no self-employment) value and, in parentheses, its ratio to the benchmark value. ``$-$'' marks statistics that are undefined when self-employment is shut down.
        \end{tablenotes}
        \end{threeparttable}
    \end{table}
    """

    write(io, table)
    close(io)

end

function table_counterfactual_ineq(data_b, data_c, data_tot; dec = 3, file_name = "CounterfactualIneq")

    # Counterfactual inequality measures (cross-section and lifetime income).
    #
    # Inputs: same format as `table_counterfactual_lm`.
    #   data_b, data_c : 36 × 4 (per-type, col order (m_sk, m_usk, w_sk, w_usk))
    #   data_tot       : 36 × 2 (pooled, col 1 = bench, col 2 = no-SE);
    #                    row layout matches `data_b`/`data_c`.
    #
    # Cells: "value (ratio)", ratio = no-SE / benchmark.

    perm = [2, 1, 4, 3]

    fmt(c, b) = (isnan(c) || isnan(b) || b == 0.0) ? raw"$-$" :
                "$(fixed_dec(c, dec)) ($(fixed_dec(c / b, 2)))"

    row_pt(r)     = join([fmt(data_c[r, j], data_b[r, j]) for j in perm], " &")
    fmt_agg(r_t)  = r_t === nothing ? raw"$-$" : fmt(data_tot[r_t, 2], data_tot[r_t, 1])
    row(lab, r_pt, r_t) = "$lab &" * row_pt(r_pt) * " &" * fmt_agg(r_t)

    # Cross-sectional income inequality.
    r_gi_xu = row("Gini (excl. U)",     20, 20)
    r_gi_a  = row("Gini (all)",         21, 21)
    r_th_xu = row("Theil (excl. U)",    22, 22)
    r_th_a  = row("Theil (all)",        23, 23)
    r_pa_cs = row(raw"$P_{90}/P_{10}$", 14, 14)
    r_pu_cs = row(raw"$P_{90}/P_{50}$", 15, 15)
    r_pb_cs = row(raw"$P_{50}/P_{10}$", 16, 16)

    # Lifetime income inequality.
    r_gi_lt = row("Gini",               24, 24)
    r_th_lt = row("Theil",              25, 25)
    r_pa_lt = row(raw"$P_{90}/P_{10}$", 17, 17)
    r_pu_lt = row(raw"$P_{90}/P_{50}$", 18, 18)
    r_pb_lt = row(raw"$P_{50}/P_{10}$", 19, 19)

    file_full_path = "res/tables/" * file_name * ".tex"
    io = open(file_full_path, "w")

    table = L"""
    \begin{table}
        \centering
        \begin{threeparttable}
        \caption{Counterfactual: Income Inequality without Self-Employment} \label{tab:counterfactual_ineq}
        \footnotesize
        \begin{tabular}{lccccc}\toprule
        Statistic &\multicolumn{2}{c}{Men} &\multicolumn{2}{c}{Women} &Aggregated \\\cmidrule{2-5}
        &Unskilled &Skilled &Unskilled &Skilled & \\\midrule
        \multicolumn{6}{c}{Panel A. Cross-Sectional Income} \\ \midrule
        %$(r_gi_xu) \\
        %$(r_gi_a)  \\
        %$(r_th_xu) \\
        %$(r_th_a)  \\
        %$(r_pa_cs) \\
        %$(r_pu_cs) \\
        %$(r_pb_cs) \\ \midrule
        \multicolumn{6}{c}{Panel B. Lifetime Income} \\ \midrule
        %$(r_gi_lt) \\
        %$(r_th_lt) \\
        %$(r_pa_lt) \\
        %$(r_pu_lt) \\
        %$(r_pb_lt) \\
        \bottomrule
        \end{tabular}
        \begin{tablenotes}
        \footnotesize
        \item \textsc{Note:} Each cell shows the counterfactual (no self-employment) value and, in parentheses, its ratio to the benchmark value. ``Excl. U'' excludes unemployed workers from the cross-sectional income distribution. Inequality ratios $P_{90}/P_{10}$, $P_{90}/P_{50}$, and $P_{50}/P_{10}$ are computed as the mean of the top tail divided by the mean of the bottom tail (not strict quantile ratios).
        \end{tablenotes}
        \end{threeparttable}
    \end{table}
    """

    write(io, table)
    close(io)

end
# =====================================================================
# `table_scenarios` writes a table that compares the benchmark with a set of
# counterfactual scenarios produced by `main_counterfactual.jl`. One call
# produces each of: the headline channel-decomposition table, the headline
# policy-margins table, and their by-worker-type versions for the appendix.
#
# Referee 1's objection to the submitted results tables was that each one
# carried many worker categories and a "value (ratio)" pair in every cell, so
# the finding could not be located. This table therefore shows ONE number per
# cell, scenarios in columns (benchmark first), and only the panels asked for.
#
# Inputs
#   data_pt   Dict: scenario key => 42 × 4 matrix (`res/outcomes_scenario_<key>.txt`).
#             Column order is that of `main_counterfactual.jl`:
#             (m_sk, m_usk, w_sk, w_usk).
#   data_tot  42 × K pooled matrix (`res/outcomes_total_scenarios.txt`).
#   keys_tot  the K scenario keys, in the column order of `data_tot`
#             (`res/outcomes_scenarios_keys.txt`).
# Keyword arguments
#   cols        scenario keys to show, in display order.
#   col_labels  for each column, a tuple (first header line, second header line).
#   panels      any of :agg, :m_usk, :m_sk, :w_usk, :w_sk, in display order.
#   caption, label, note, file_name
#               LaTeX caption, label, text of the table note, output file name.
#
# Rows read:
#   1 non-participation, 2 unemployment, 4 self-employment share, 5 mean
#   accepted wage, 9 lifetime income of participants, 41 lifetime income per
#   capita, 24 Gini of lifetime income, 39 equivalent variation (US$/hour),
#   40 equivalent variation as a share of benchmark mean hourly income.
# =====================================================================
function table_scenarios(data_pt, data_tot, keys_tot;
                         cols, col_labels, panels = [:agg, :w_usk],
                         caption, label, note, file_name)

    # Column of each worker type in the per-type matrices.
    type_col   = Dict(:m_sk => 1, :m_usk => 2, :w_sk => 3, :w_usk => 4)
    panel_name = Dict(:agg => "All workers", :m_usk => "Unskilled men", :m_sk => "Skilled men",
                      :w_usk => "Unskilled women", :w_sk => "Skilled women")

    # (label, row, decimals, scale)
    rows = [
        ("Non-participation rate",                        1, 3, 1.0),
        ("Unemployment rate",                             2, 3, 1.0),
        ("Self-employment share",                         4, 3, 1.0),
        ("Accepted wage (US\\\$/hour)  ",              5, 2, 1.0),
        ("Lifetime income, participants",                 9, 1, 1.0),
        ("Lifetime income, per capita",                  41, 1, 1.0),
        ("Gini of lifetime income",                      24, 3, 1.0),
        ("Equivalent variation (US\\\$/hour)",           39, 2, 1.0),
        ("\\quad as \\% of hourly income",               40, 1, 100.0),
    ]

    value(panel, key, r) = panel == :agg ?
        data_tot[r, findfirst(==(key), keys_tot)] :
        data_pt[key][r, type_col[panel]]

    nc = length(cols)
    io = IOBuffer()

    println(io, "\\begin{table}")
    println(io, "    \\centering")
    println(io, "    \\begin{threeparttable}")
    println(io, "    \\caption{", caption, "} \\label{", label, "}")
    println(io, "    \\footnotesize")
    println(io, "    \\setlength{\\tabcolsep}{4pt}")
    println(io, "    \\begin{tabular}{l", "c"^nc, "}\\toprule")
    # Column headers may have any number of lines (the six channel columns use three).
    for i in 1:maximum(length, col_labels)
        println(io, "    &", join([i <= length(l) ? l[i] : "" for l in col_labels], " &"), " \\\\")
    end
    println(io, "    &", join(["(" * string(j) * ")" for j in 1:nc], " &"), " \\\\ \\midrule")

    for (ip, panel) in enumerate(panels)
        println(io, "    \\multicolumn{", nc + 1, "}{c}{Panel ", ('A':'Z')[ip], ". ", panel_name[panel], "} \\\\ \\midrule")
        for (lab, r, d, sc) in rows
            cells = String[]
            for key in cols
                # The equivalent variation is measured against the benchmark,
                # so it is not defined for the benchmark column.
                if key == "benchmark" && r in (39, 40)
                    push!(cells, raw"$-$")
                else
                    push!(cells, fixed_dec(sc * value(panel, key, r), d))
                end
            end
            println(io, "    ", lab, " &", join(cells, " &"), " \\\\")
        end
        println(io, ip == length(panels) ? "    \\bottomrule" : "    \\midrule")
    end

    println(io, "    \\end{tabular}")
    println(io, "    \\begin{tablenotes}")
    println(io, "    \\footnotesize")
    println(io, "    \\item \\textsc{Note:} ", note)
    println(io, "    \\end{tablenotes}")
    println(io, "    \\end{threeparttable}")
    println(io, "\\end{table}")

    open("res/tables/" * file_name * ".tex", "w") do f
        write(f, String(take!(io)))
    end

end
