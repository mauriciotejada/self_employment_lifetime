function table_descriptive_stats(data; dec = 3, file_name = "DescStats")

    # `data` is the 16 × 4 matrix written to `res/descriptive_stats.txt` by
    # `main_descriptive_stats.jl`. Columns are worker types in the order
    # (m_usk, m_sk, w_usk, w_sk); row layout is documented in
    # `notes/descriptive_stats.md`.
    d = round.(data, digits=dec)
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
        \caption{Descriptive Statistics of the Cross-Section}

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
        Std of Net Earnings in Self-Employment.  &%$(m_usk[8]) &%$(m_sk[8]) &%$(w_usk[8]) &%$(w_sk[8]) \\ \midrule
        \multicolumn{5}{c}{Durations (Years)} \\ \midrule
        Unemployment (in months)                 &%$(m_usk[9]) &%$(m_sk[9]) &%$(w_usk[9]) &%$(w_sk[9]) \\
        Employment &%$(m_usk[10])                &%$(m_sk[10]) &%$(w_usk[10]) &%$(w_sk[10]) \\
        Employment (with wages below the median) &%$(m_usk[11]) &%$(m_sk[11]) &%$(w_usk[11]) &%$(w_sk[11]) \\
        Employment (with wages above the median) &%$(m_usk[12]) &%$(m_sk[12]) &%$(w_usk[12]) &%$(w_sk[12]) \\
        Self-Employment                                  &%$(m_usk[13]) &%$(m_sk[13]) &%$(w_usk[13]) &%$(w_sk[13]) \\
        Self-Employment (with earnings below the median) &%$(m_usk[14]) &%$(m_sk[14]) &%$(w_usk[14]) &%$(w_sk[14]) \\
        Self-Employment (with earnings above the median) &%$(m_usk[15]) &%$(m_sk[15]) &%$(w_usk[15]) &%$(w_sk[15]) \\ \midrule
        Number of Observations                           &%$(n_m_usk) &%$(n_m_sk)  &%$(n_w_usk) &%$(n_w_sk) \\
        \bottomrule
        \end{tabular}

        \label{tab:desc_stats}
        \begin{tablenotes}
        \small
        \item \textsc{Note:}
        \end{tablenotes}
        \end{threeparttable}
    \end{table}
    """

    write(io, table)
    close(io)

end

function table_transition_matrices(data; dec = 3, file_name = "TransMatrix")

    # `data` is the 12 × 3 matrix written to `res/transition_matrices.txt` by
    # `main_descriptive_stats.jl`: four 3×3 row-normalized transition matrices
    # stacked in the order (m_usk, m_sk, w_usk, w_sk); within each block the
    # rows/cols index origin/destination in {U, E, SE}.
    d = round.(data, digits=dec)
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
        \small
        \item \textsc{Note:}
        \end{tablenotes}
        \end{threeparttable}
    \end{table}
    """

    write(io, table)
    close(io)

end

function table_estimated_params(data; dec = 3, file_name = "EstimatedParameters")

    # Parameter point estimates (col 1) and bootstrap std. errors (col 2),
    # per worker type. Vectors of length 16 in the order used by
    # `loss_function.jl` / `SearchModel`.
    rates_in_monhs = ones(Float64, 16, 4)
    rates_in_monhs[1:8] .= 1.0/12.0 # for documentation: these are the parameters that are rates in months, not years
    p_m_usk = round.(rates_in_monhs.*data[1][:,1], digits=dec)
    s_m_usk = round.(rates_in_monhs.*data[1][:,2], digits=dec+1)
    p_m_sk  = round.(rates_in_monhs.*data[2][:,1], digits=dec)
    s_m_sk  = round.(rates_in_monhs.*data[2][:,2], digits=dec+1)
    p_w_usk = round.(rates_in_monhs.*data[3][:,1], digits=dec)
    s_w_usk = round.(rates_in_monhs.*data[3][:,2], digits=dec+1)
    p_w_sk  = round.(rates_in_monhs.*data[4][:,1], digits=dec)
    s_w_sk  = round.(rates_in_monhs.*data[4][:,2], digits=dec+1)

    # Loss values at the minimum, one per worker type (cast to Int so they
    # render as e.g. 33099 rather than 33099.0).
    loss_m_usk = Int(round(data[5][1], digits=0))
    loss_m_sk  = Int(round(data[6][1], digits=0))
    loss_w_usk = Int(round(data[7][1], digits=0))
    loss_w_sk  = Int(round(data[8][1], digits=0))

    # Fixed (non-estimated) parameters. fp[1] = ρ, monthly discount rate.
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
        %\resizebox{\textwidth}{!}{ % use this if the table is too large
        \begin{tabular}{lccccccccc}\toprule
        Parameter &\multicolumn{4}{c}{Men} &\multicolumn{4}{c}{Women} \\\cmidrule{2-9}
        &\multicolumn{2}{c}{Unskilled} &\multicolumn{2}{c}{Skilled} &\multicolumn{2}{c}{Unskilled} &\multicolumn{2}{c}{Skilled} \\\cmidrule{2-9}
        &Value &Std.Err. &Value &Std.Err. &Value &Std.Err. &Value &Std.Err. \\\midrule
        $\lambda^u$ &%$(p_m_usk[1])  &%$(s_m_usk[1])  &%$(p_m_sk[1])  &%$(s_m_sk[1])  &%$(p_w_usk[1])  &%$(s_w_usk[1])  &%$(p_w_sk[1])  &%$(s_w_sk[1])  \\
        $\lambda^e$ &%$(p_m_usk[2])  &%$(s_m_usk[2])  &%$(p_m_sk[2])  &%$(s_m_sk[2])  &%$(p_w_usk[2])  &%$(s_w_usk[2])  &%$(p_w_sk[2])  &%$(s_w_sk[2])  \\
        $\lambda^s$ &%$(p_m_usk[3])  &%$(s_m_usk[3])  &%$(p_m_sk[3])  &%$(s_m_sk[3])  &%$(p_w_usk[3])  &%$(s_w_usk[3])  &%$(p_w_sk[3])  &%$(s_w_sk[3])  \\
        $\delta^u$  &%$(p_m_usk[4])  &%$(s_m_usk[4])  &%$(p_m_sk[4])  &%$(s_m_sk[4])  &%$(p_w_usk[4])  &%$(s_w_usk[4])  &%$(p_w_sk[4])  &%$(s_w_sk[4])  \\
        $\delta^e$  &%$(p_m_usk[5])  &%$(s_m_usk[5])  &%$(p_m_sk[5])  &%$(s_m_sk[5])  &%$(p_w_usk[5])  &%$(s_w_usk[5])  &%$(p_w_sk[5])  &%$(s_w_sk[5])  \\
        $\delta^s$  &%$(p_m_usk[6])  &%$(s_m_usk[6])  &%$(p_m_sk[6])  &%$(s_m_sk[6])  &%$(p_w_usk[6])  &%$(s_w_usk[6])  &%$(p_w_sk[6])  &%$(s_w_sk[6])  \\
        $\eta^e_0$  &%$(p_m_usk[7])  &%$(s_m_usk[7])  &%$(p_m_sk[7])  &%$(s_m_sk[7])  &%$(p_w_usk[7])  &%$(s_w_usk[7])  &%$(p_w_sk[7])  &%$(s_w_sk[7])  \\
        $\eta^s_0$  &%$(p_m_usk[8])  &%$(s_m_usk[8])  &%$(p_m_sk[8])  &%$(s_m_sk[8])  &%$(p_w_usk[8])  &%$(s_w_usk[8])  &%$(p_w_sk[8])  &%$(s_w_sk[8])  \\
        $\eta^e_1$  &%$(p_m_usk[9])  &%$(s_m_usk[9])  &%$(p_m_sk[9])  &%$(s_m_sk[9])  &%$(p_w_usk[9])  &%$(s_w_usk[9])  &%$(p_w_sk[9])  &%$(s_w_sk[9])  \\
        $\eta^s_1$  &%$(p_m_usk[10]) &%$(s_m_usk[10]) &%$(p_m_sk[10]) &%$(s_m_sk[10]) &%$(p_w_usk[10]) &%$(s_w_usk[10]) &%$(p_w_sk[10]) &%$(s_w_sk[10]) \\
        $\mu_e$     &%$(p_m_usk[11]) &%$(s_m_usk[11]) &%$(p_m_sk[11]) &%$(s_m_sk[11]) &%$(p_w_usk[11]) &%$(s_w_usk[11]) &%$(p_w_sk[11]) &%$(s_w_sk[11]) \\
        $\sigma_e$  &%$(p_m_usk[12]) &%$(s_m_usk[12]) &%$(p_m_sk[12]) &%$(s_m_sk[12]) &%$(p_w_usk[12]) &%$(s_w_usk[12]) &%$(p_w_sk[12]) &%$(s_w_sk[12]) \\
        $\mu_s$     &%$(p_m_usk[13]) &%$(s_m_usk[13]) &%$(p_m_sk[13]) &%$(s_m_sk[13]) &%$(p_w_usk[13]) &%$(s_w_usk[13]) &%$(p_w_sk[13]) &%$(s_w_sk[13]) \\
        $\sigma_s$  &%$(p_m_usk[14]) &%$(s_m_usk[14]) &%$(p_m_sk[14]) &%$(s_m_sk[14]) &%$(p_w_usk[14]) &%$(s_w_usk[14]) &%$(p_w_sk[14]) &%$(s_w_sk[14]) \\
        $b$         &%$(p_m_usk[15]) &%$(s_m_usk[15]) &%$(p_m_sk[15]) &%$(s_m_sk[15]) &%$(p_w_usk[15]) &%$(s_w_usk[15]) &%$(p_w_sk[15]) &%$(s_w_sk[15]) \\
        $\gamma$    &%$(p_m_usk[16]) &%$(s_m_usk[16]) &%$(p_m_sk[16]) &%$(s_m_sk[16]) &%$(p_w_usk[16]) &%$(s_w_usk[16]) &%$(p_w_sk[16]) &%$(s_w_sk[16]) \\
        \midrule
        Loss &\multicolumn{2}{c}{%$(loss_m_usk)} &\multicolumn{2}{c}{%$(loss_m_sk)} &\multicolumn{2}{c}{%$(loss_w_usk)} &\multicolumn{2}{c}{%$(loss_w_sk)} \\
        \bottomrule
        \end{tabular}
        \begin{tablenotes}
        \small
        \item \textsc{Note:} Standard errors are computed using the bootstrap method. In the estimation procedure, 15,000 individuals are simulated over a 50-year period. The discount rate $\rho$ is set to %$(fp[1]).
        \end{tablenotes}
        \end{threeparttable}
    \end{table}
    """

    write(io, table)
    close(io)

end

function table_implied_values(data; dec = 3, file_name = "ImpliedValues")

    # `data[i][:,1]` is the length-16 parameter vector for worker type `i`
    # in the order (m_usk, m_sk, w_usk, w_sk), matching `table_estimated_params`.
    # Indexing follows `SearchModel` / `loss_function.jl`:
    #   1-3  : λU, λE, λSE   (job-offer arrival rates, by state)
    #   4-6  : δU, δE, δSE   (SE-opportunity arrival rates, by state)
    #   7-10 : ηE_0, ηSE_0, ηE_1, ηSE_1  (termination-rate params)
    #   11-12: μE, σE        (log-wage-offer LN params)
    #   13-14: μSE, σSE      (log-SE-earnings LN params)
    #   15-16: b, γ
    p_m_usk = data[1][:,1]
    p_m_sk  = data[2][:,1]
    p_w_usk = data[3][:,1]
    p_w_sk  = data[4][:,1]

    # Average arrival times (= 1 / rate, in years)*12 for job offers and SE
    # opportunities. Rows are origin state (U, E, SE); columns are worker
    # types in the order (m_usk, m_sk, w_usk, w_sk).
    arrival_offers = round.([1.0./p_m_usk[1:3] 1.0./p_m_sk[1:3] 1.0./p_w_usk[1:3] 1.0./p_w_sk[1:3]]*12,
                     digits = dec)
    arrival_se_opt = round.([1.0./p_m_usk[4:6] 1.0./p_m_sk[4:6] 1.0./p_w_usk[4:6] 1.0./p_w_sk[4:6]]*12,
                     digits = dec)

    # Mean and std of the log-normal wage-offer distribution LN(μE, σE):
    #   mean = exp(μ + σ²/2),  std = sqrt((exp(σ²)-1) · exp(2μ + σ²)).
    # Row 1 = mean, row 2 = std.
    wage_offers = zeros(Float64, 2, 4)
    wage_offers[1,1] = round(exp(p_m_usk[11] + 0.5*p_m_usk[12]^2),                              digits = dec)
    wage_offers[2,1] = round(sqrt((exp(p_m_usk[12]^2)-1)*exp(2*p_m_usk[11] + p_m_usk[12]^2)),   digits = dec)
    wage_offers[1,2] = round(exp(p_m_sk[11]  + 0.5*p_m_sk[12]^2),                               digits = dec)
    wage_offers[2,2] = round(sqrt((exp(p_m_sk[12]^2)-1)*exp(2*p_m_sk[11] + p_m_sk[12]^2)),      digits = dec)
    wage_offers[1,3] = round(exp(p_w_usk[11] + 0.5*p_w_usk[12]^2),                              digits = dec)
    wage_offers[2,3] = round(sqrt((exp(p_w_usk[12]^2)-1)*exp(2*p_w_usk[11] + p_w_usk[12]^2)),   digits = dec)
    wage_offers[1,4] = round(exp(p_w_sk[11]  + 0.5*p_w_sk[12]^2),                               digits = dec)
    wage_offers[2,4] = round(sqrt((exp(p_w_sk[12]^2)-1)*exp(2*p_w_sk[11] + p_w_sk[12]^2)),      digits = dec)

    # Mean and std of the log-normal SE-earnings distribution LN(μSE, σSE).
    eran_opport = zeros(Float64, 2, 4)
    eran_opport[1,1] = round(exp(p_m_usk[13] + 0.5*p_m_usk[14]^2),                              digits = dec)
    eran_opport[2,1] = round(sqrt((exp(p_m_usk[14]^2)-1)*exp(2*p_m_usk[13] + p_m_usk[14]^2)),   digits = dec)
    eran_opport[1,2] = round(exp(p_m_sk[13]  + 0.5*p_m_sk[14]^2),                               digits = dec)
    eran_opport[2,2] = round(sqrt((exp(p_m_sk[14]^2)-1)*exp(2*p_m_sk[13] + p_m_sk[14]^2)),      digits = dec)
    eran_opport[1,3] = round(exp(p_w_usk[13] + 0.5*p_w_usk[14]^2),                              digits = dec)
    eran_opport[2,3] = round(sqrt((exp(p_w_usk[14]^2)-1)*exp(2*p_w_usk[13] + p_w_usk[14]^2)),   digits = dec)
    eran_opport[1,4] = round(exp(p_w_sk[13]  + 0.5*p_w_sk[14]^2),                               digits = dec)
    eran_opport[2,4] = round(sqrt((exp(p_w_sk[14]^2)-1)*exp(2*p_w_sk[13] + p_w_sk[14]^2)),      digits = dec)

    # Average duration until a termination shock (in years), evaluated at the
    # mean wage / mean SE earnings. The instantaneous (monthly) termination
    # rate is
    #   ηE_0  + ηE_1  · exp(-ηE_1  · mean_wage)
    #   ηSE_0 + ηSE_1 · exp(-ηSE_1 · mean_earn)
    # so expected duration in years is 1 / (12 · rate). Row 1 = employees,
    # row 2 = self-employed.
    termi_rates = zeros(Float64, 2, 4)
    termi_rates[1,1] = round(1.0 / ( (p_m_usk[7] + p_m_usk[9]  * exp(-p_m_usk[9]  * wage_offers[1,1]))), digits = dec)
    termi_rates[2,1] = round(1.0 / ( (p_m_usk[8] + p_m_usk[10] * exp(-p_m_usk[10] * eran_opport[1,1]))), digits = dec)
    termi_rates[1,2] = round(1.0 / ( (p_m_sk[7]  + p_m_sk[9]   * exp(-p_m_sk[9]   * wage_offers[1,2]))), digits = dec)
    termi_rates[2,2] = round(1.0 / ( (p_m_sk[8]  + p_m_sk[10]  * exp(-p_m_sk[10]  * eran_opport[1,2]))), digits = dec)
    termi_rates[1,3] = round(1.0 / ( (p_w_usk[7] + p_w_usk[9]  * exp(-p_w_usk[9]  * wage_offers[1,3]))), digits = dec)
    termi_rates[2,3] = round(1.0 / ( (p_w_usk[8] + p_w_usk[10] * exp(-p_w_usk[10] * eran_opport[1,3]))), digits = dec)
    termi_rates[1,4] = round(1.0 / ( (p_w_sk[7]  + p_w_sk[9]   * exp(-p_w_sk[9]   * wage_offers[1,4]))), digits = dec)
    termi_rates[2,4] = round(1.0 / ( (p_w_sk[8]  + p_w_sk[10]  * exp(-p_w_sk[10]  * eran_opport[1,4]))), digits = dec)

    file_full_path = "res/tables/" * file_name * ".tex"
    io = open(file_full_path, "w")

    table = L"""
    \begin{table}
        \centering
        \begin{threeparttable}
        \caption{Implied Values} \label{tab:implied_values}
        \begin{tabular}{lccccc}\toprule
        Labor Market State &\multicolumn{2}{c}{Men} &\multicolumn{2}{c}{Women} \\\cmidrule{2-5}
        &Unskilled &Skilled &Unskilled &Skilled \\\midrule
        \multicolumn{5}{c}{Average arrival of job offers (months)} \\
        \midrule
        Unemployed    &%$(arrival_offers[1,1]) &%$(arrival_offers[1,2]) &%$(arrival_offers[1,3]) &%$(arrival_offers[1,4]) \\
        Employees     &%$(arrival_offers[2,1]) &%$(arrival_offers[2,2]) &%$(arrival_offers[2,3]) &%$(arrival_offers[2,4]) \\
        Self-Employed &%$(arrival_offers[3,1]) &%$(arrival_offers[3,2]) &%$(arrival_offers[3,3]) &%$(arrival_offers[3,4]) \\
        \midrule
        \multicolumn{5}{c}{Average arrival of self-employed opportunities (months)} \\
        \midrule
        Unemployed    &%$(arrival_se_opt[1,1]) &%$(arrival_se_opt[1,2]) &%$(arrival_se_opt[1,3]) &%$(arrival_se_opt[1,4]) \\
        Employees     &%$(arrival_se_opt[2,1]) &%$(arrival_se_opt[2,2]) &%$(arrival_se_opt[2,3]) &%$(arrival_se_opt[2,4]) \\
        Self-Employed &%$(arrival_se_opt[3,1]) &%$(arrival_se_opt[3,2]) &%$(arrival_se_opt[3,3]) &%$(arrival_se_opt[3,4]) \\
        \midrule
        \multicolumn{5}{c}{Average arrival of termination shocks (years)} \\
        \midrule
        Employees     &%$(termi_rates[1,1]) &%$(termi_rates[1,2]) &%$(termi_rates[1,3]) &%$(termi_rates[1,4]) \\
        Self-Employed &%$(termi_rates[2,1]) &%$(termi_rates[2,2]) &%$(termi_rates[2,3]) &%$(termi_rates[2,4]) \\
        \midrule
        \multicolumn{5}{c}{Offered wages (U.S. dollars per hour)} \\
        \midrule
        Mean               &%$(wage_offers[1,1]) &%$(wage_offers[1,2]) &%$(wage_offers[1,3]) &%$(wage_offers[1,4]) \\
        Standard Deviation &%$(wage_offers[2,1]) &%$(wage_offers[2,2]) &%$(wage_offers[2,3]) &%$(wage_offers[2,4]) \\
        \midrule
        \multicolumn{5}{c}{Potential self-employment income (U.S. dollars per hour)} \\
        \midrule
        Mean               &%$(eran_opport[1,1]) &%$(eran_opport[1,2]) &%$(eran_opport[1,3]) &%$(eran_opport[1,4]) \\
        Standard Deviation &%$(eran_opport[2,1]) &%$(eran_opport[2,2]) &%$(eran_opport[2,3]) &%$(eran_opport[2,4]) \\
        \bottomrule
        \end{tabular}
        %\begin{tablenotes}
        %\small
        %\item \textsc{Note:}
        %\end{tablenotes}
        \end{threeparttable}
    \end{table}
    """

    write(io, table)
    close(io)

end


function table_fit(data; dec = 3, file_name = "MomentsFit")

    # `data[i]` is the 31-row moments matrix for worker type `i`, in the order
    # (m_usk, m_sk, w_usk, w_sk) — same layout written to `res/moments_*.txt`
    # by the estimation driver. Column 1 is the model moment and column 2 is
    # the data moment (columns 3-4 hold the residual and its weight and are
    # not used here). Row order matches `compute_moments_model` /
    # `compute_moments_data`:
    #   1-4   : labor-market shares (np, u, e, s)
    #   5-10  : wage / SE-income mean, std, P5 (E, SE)
    #   11-16 : state-duration mean/std (U, E, SE)
    #   17-25 : 3×3 transition probabilities (rows U/E/SE to cols U/E/SE)
    #   26-29 : durations below/above-median income in E and SE
    #   30-31 : wage/earnings growth within spell (E, SE)
    m_m_usk = round.(data[1][:, 1], digits = dec)  # model
    d_m_usk = round.(data[1][:, 2], digits = dec)  # data
    m_m_sk  = round.(data[2][:, 1], digits = dec)
    d_m_sk  = round.(data[2][:, 2], digits = dec)
    m_w_usk = round.(data[3][:, 1], digits = dec)
    d_w_usk = round.(data[3][:, 2], digits = dec)
    m_w_sk  = round.(data[4][:, 1], digits = dec)
    d_w_sk  = round.(data[4][:, 2], digits = dec)

    file_full_path = "res/tables/" * file_name * ".tex"
    io = open(file_full_path, "w")

    table = L"""
    \begin{table}
        \centering
        \begin{threeparttable}
        \caption{Moments Fit} \label{tab:moments_fit}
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
        $E[y|e]$  &%$(m_m_usk[8])  &%$(d_m_usk[8])  &%$(m_m_sk[8])  &%$(d_m_sk[8])  &%$(m_w_usk[8])  &%$(d_w_usk[8])  &%$(m_w_sk[8])  &%$(d_w_sk[8])  \\
        $SD[y|e]$ &%$(m_m_usk[9])  &%$(d_m_usk[9])  &%$(m_m_sk[9])  &%$(d_m_sk[9])  &%$(m_w_usk[9])  &%$(d_w_usk[9])  &%$(m_w_sk[9])  &%$(d_w_sk[9])  \\
        $P5[y|e]$ &%$(m_m_usk[10]) &%$(d_m_usk[10]) &%$(m_m_sk[10]) &%$(d_m_sk[10]) &%$(m_w_usk[10]) &%$(d_w_usk[10]) &%$(m_w_sk[10]) &%$(d_w_sk[10]) \\
        %\midrule
        $E[t|u]$  &%$(m_m_usk[11]) &%$(d_m_usk[11]) &%$(m_m_sk[11]) &%$(d_m_sk[11]) &%$(m_w_usk[11]) &%$(d_w_usk[11]) &%$(m_w_sk[11]) &%$(d_w_sk[11]) \\
        $SD[t|u]$ &%$(m_m_usk[12]) &%$(d_m_usk[12]) &%$(m_m_sk[12]) &%$(d_m_sk[12]) &%$(m_w_usk[12]) &%$(d_w_usk[12]) &%$(m_w_sk[12]) &%$(d_w_sk[12]) \\
        $E[t|e]$  &%$(m_m_usk[13]) &%$(d_m_usk[13]) &%$(m_m_sk[13]) &%$(d_m_sk[13]) &%$(m_w_usk[13]) &%$(d_w_usk[13]) &%$(m_w_sk[13]) &%$(d_w_sk[13]) \\
        $SD[t|e]$ &%$(m_m_usk[14]) &%$(d_m_usk[14]) &%$(m_m_sk[14]) &%$(d_m_sk[14]) &%$(m_w_usk[14]) &%$(d_w_usk[14]) &%$(m_w_sk[14]) &%$(d_w_sk[14]) \\
        $E[t|s]$  &%$(m_m_usk[15]) &%$(d_m_usk[15]) &%$(m_m_sk[15]) &%$(d_m_sk[15]) &%$(m_w_usk[15]) &%$(d_w_usk[15]) &%$(m_w_sk[15]) &%$(d_w_sk[15]) \\
        $SD[t|s]$ &%$(m_m_usk[16]) &%$(d_m_usk[16]) &%$(m_m_sk[16]) &%$(d_m_sk[16]) &%$(m_w_usk[16]) &%$(d_w_usk[16]) &%$(m_w_sk[16]) &%$(d_w_sk[16]) \\
        %\midrule
        $Pr[u|u]$ &%$(m_m_usk[17]) &%$(d_m_usk[17]) &%$(m_m_sk[17]) &%$(d_m_sk[17]) &%$(m_w_usk[17]) &%$(d_w_usk[17]) &%$(m_w_sk[17]) &%$(d_w_sk[17]) \\
        $Pr[e|u]$ &%$(m_m_usk[18]) &%$(d_m_usk[18]) &%$(m_m_sk[18]) &%$(d_m_sk[18]) &%$(m_w_usk[18]) &%$(d_w_usk[18]) &%$(m_w_sk[18]) &%$(d_w_sk[18]) \\
        $Pr[s|u]$ &%$(m_m_usk[19]) &%$(d_m_usk[19]) &%$(m_m_sk[19]) &%$(d_m_sk[19]) &%$(m_w_usk[19]) &%$(d_w_usk[19]) &%$(m_w_sk[19]) &%$(d_w_sk[19]) \\
        $Pr[u|e]$ &%$(m_m_usk[20]) &%$(d_m_usk[20]) &%$(m_m_sk[20]) &%$(d_m_sk[20]) &%$(m_w_usk[20]) &%$(d_w_usk[20]) &%$(m_w_sk[20]) &%$(d_w_sk[20]) \\
        $Pr[e|e]$ &%$(m_m_usk[21]) &%$(d_m_usk[21]) &%$(m_m_sk[21]) &%$(d_m_sk[21]) &%$(m_w_usk[21]) &%$(d_w_usk[21]) &%$(m_w_sk[21]) &%$(d_w_sk[21]) \\
        $Pr[s|e]$ &%$(m_m_usk[22]) &%$(d_m_usk[22]) &%$(m_m_sk[22]) &%$(d_m_sk[22]) &%$(m_w_usk[22]) &%$(d_w_usk[22]) &%$(m_w_sk[22]) &%$(d_w_sk[22]) \\
        $Pr[u|s]$ &%$(m_m_usk[23]) &%$(d_m_usk[23]) &%$(m_m_sk[23]) &%$(d_m_sk[23]) &%$(m_w_usk[23]) &%$(d_w_usk[23]) &%$(m_w_sk[23]) &%$(d_w_sk[23]) \\
        $Pr[e|s]$ &%$(m_m_usk[24]) &%$(d_m_usk[24]) &%$(m_m_sk[24]) &%$(d_m_sk[24]) &%$(m_w_usk[24]) &%$(d_w_usk[24]) &%$(m_w_sk[24]) &%$(d_w_sk[24]) \\
        $Pr[s|s]$ &%$(m_m_usk[25]) &%$(d_m_usk[25]) &%$(m_m_sk[25]) &%$(d_m_sk[25]) &%$(m_w_usk[25]) &%$(d_w_usk[25]) &%$(m_w_sk[25]) &%$(d_w_sk[25]) \\
        %\midrule
        $E[t|e,w \in M1]$ &%$(m_m_usk[26]) &%$(d_m_usk[26]) &%$(m_m_sk[26]) &%$(d_m_sk[26]) &%$(m_w_usk[26]) &%$(d_w_usk[26]) &%$(m_w_sk[26]) &%$(d_w_sk[26]) \\
        $E[t|e,w \in M2]$ &%$(m_m_usk[27]) &%$(d_m_usk[27]) &%$(m_m_sk[27]) &%$(d_m_sk[27]) &%$(m_w_usk[27]) &%$(d_w_usk[27]) &%$(m_w_sk[27]) &%$(d_w_sk[27]) \\
        $E[t|s,y \in M1]$ &%$(m_m_usk[28]) &%$(d_m_usk[28]) &%$(m_m_sk[28]) &%$(d_m_sk[28]) &%$(m_w_usk[28]) &%$(d_w_usk[28]) &%$(m_w_sk[28]) &%$(d_w_sk[28]) \\
        $E[t|s,y \in M2]$ &%$(m_m_usk[29]) &%$(d_m_usk[29]) &%$(m_m_sk[29]) &%$(d_m_sk[29]) &%$(m_w_usk[29]) &%$(d_w_usk[29]) &%$(m_w_sk[29]) &%$(d_w_sk[29]) \\
        %\midrule
        $E[\Delta w | e]$ &%$(m_m_usk[30]) &%$(d_m_usk[30]) &%$(m_m_sk[30]) &%$(d_m_sk[30]) &%$(m_w_usk[30]) &%$(d_w_usk[30]) &%$(m_w_sk[30]) &%$(d_w_sk[30]) \\
        $E[\Delta y | s]$ &%$(m_m_usk[31]) &%$(d_m_usk[31]) &%$(m_m_sk[31]) &%$(d_m_sk[31]) &%$(m_w_usk[31]) &%$(d_w_usk[31]) &%$(m_w_sk[31]) &%$(d_w_sk[31]) \\
        \bottomrule
        \end{tabular}
        \begin{tablenotes}
        \small
        \item \textsc{Note:} $M1$ and $M2$ represent below and above the median, respectively.
        \end{tablenotes}
        \end{threeparttable}
    \end{table}
    """

    write(io, table)
    close(io)

end

function tables_lifetime_cross_section(data; dec = 3, file_name = "LifeTimeStartingSE")

    # `data` is a 5-tuple of 20 × 3 matrices in the order
    # (m_usk, m_sk, w_usk, w_sk, aggregated), each corresponding to the
    # `res_ineq` / `res_ineq_agg` layout written by `main_lifetime.jl`.
    # Columns: 1 = overall, 2 = first_job_se == 1, 3 = most_spells_se == 1.
    # Rows consumed here:
    #    1  mean(income)           — Panel A
    #    6  mean(lifetime_income)  — Panel B
    #   11  welfare                — Panel C
    #   19  std(income)            — Panel A  (added to `res_ineq`)
    #   20  std(lifetime_income)   — Panel B  (added to `res_ineq`)
    m_usk = round.(data[1], digits=dec)
    m_sk  = round.(data[2], digits=dec)
    w_usk = round.(data[3], digits=dec)
    w_sk  = round.(data[4], digits=dec)
    agg   = round.(data[5], digits=dec)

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

    # Panel D - Proportion of SE jobs that are below the mean wage of E jobs. Row 14 of `res_ineq` (added to `res_ineq`).
    d_m_usk = [m_usk[21,1], m_usk[22,1], m_usk[21,2], m_usk[22,2], m_usk[21,3], m_usk[22,3]]
    d_m_sk  = [m_sk[21,1],  m_sk[22,1],  m_sk[21,2],  m_sk[22,2],  m_sk[21,3],  m_sk[22,3]]
    d_w_usk = [w_usk[21,1], w_usk[22,1], w_usk[21,2], w_usk[22,2], w_usk[21,3], w_usk[22,3]]
    d_w_sk  = [w_sk[21,1],  w_sk[22,1],  w_sk[21,2],  w_sk[22,2],  w_sk[21,3],  w_sk[22,3]]
    d_agg   = [agg[21,1],   agg[22,1],   agg[21,2],   agg[22,2],   agg[21,3],   agg[22,3]]

    file_full_path = "res/tables/" * file_name * ".tex"
    io = open(file_full_path, "w")

    table = L"""
    \begin{table}
        \centering
        \begin{threeparttable}
        \caption{Income and Welfare by First-Job and Most-Time Self-Employment Status} \label{tab:lifetime_cross_section}
        \begin{tabular}{lcccccc}\toprule
        Worker type &\multicolumn{2}{c}{Overall} &\multicolumn{2}{c}{Start as SE} &\multicolumn{2}{c}{Most time as SE} \\\cmidrule{2-7}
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
        \multicolumn{7}{c}{Panel C. Welfare (in Steady State)} \\ \midrule
        Men, unskilled   &%$(c_m_usk[1]) &$-$ &%$(c_m_usk[2]) &$-$ &%$(c_m_usk[3]) &$-$ \\
        Men, skilled     &%$(c_m_sk[1])  &$-$ &%$(c_m_sk[2])  &$-$ &%$(c_m_sk[3])  &$-$ \\
        Women, unskilled &%$(c_w_usk[1]) &$-$ &%$(c_w_usk[2]) &$-$ &%$(c_w_usk[3]) &$-$ \\
        Women, skilled   &%$(c_w_sk[1])  &$-$ &%$(c_w_sk[2])  &$-$ &%$(c_w_sk[3])  &$-$ \\
        Aggregated       &%$(c_agg[1])   &$-$ &%$(c_agg[2])   &$-$ &%$(c_agg[3])   &$-$ \\ \midrule
       \multicolumn{7}{c}{Panel D. Proportion of SE jobs with low value with respect of E jobs} \\ \midrule
        Men, unskilled   &%$(d_m_usk[1]) &%$(d_m_usk[2]) &%$(d_m_usk[3]) &%$(d_m_usk[4]) &%$(d_m_usk[5]) &%$(d_m_usk[6])  \\
        Men, skilled     &%$(d_m_sk[1])  &%$(d_m_sk[2])  &%$(d_m_sk[3])  &%$(d_m_sk[4])  &%$(d_m_sk[5])  &%$(d_m_sk[6])    \\
        Women, unskilled &%$(d_w_usk[1]) &%$(d_w_usk[2]) &%$(d_w_usk[3]) &%$(d_w_usk[4]) &%$(d_w_usk[5]) &%$(d_w_usk[6])  \\
        Women, skilled   &%$(d_w_sk[1])  &%$(d_w_sk[2])  &%$(d_w_sk[3])  &%$(d_w_sk[4])  &%$(d_w_sk[5])  &%$(d_w_sk[6])    \\
        Aggregated       &%$(d_agg[1])   &%$(d_agg[2])   &%$(d_agg[3])   &%$(d_agg[4])   &%$(d_agg[5])   &%$(d_agg[6])    \\  
        \bottomrule
        \end{tabular}
        \begin{tablenotes}
        \small
        \item \textsc{Note:} ``Start as SE'' restricts to individuals whose first job is self-employment; ``Most time as SE'' restricts to those who spend the majority of their labor-market spells in self-employment. Cross-sectional statistics are computed at the steady state; lifetime statistics are over the full simulated career.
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
    # Row layouts are documented in `notes/counterfactual_outcomes.md`.
    #
    # Each cell shows "value (ratio)", ratio = no-SE / benchmark (2 decimals).
    # Cells undefined in the no-SE world (SE-specific statistics, NaNs) render
    # as "$-$".

    data_b   = data[1]
    data_c   = data[2]
    data_tot = data[3]

    perm = [2, 1, 4, 3]  # input cols -> display order (m_usk, m_sk, w_usk, w_sk)

    fmt(c, b) = (isnan(c) || isnan(b) || b == 0.0) ? raw"$-$" :
                "$(round(c, digits=dec)) ($(round(c/b, digits=2)))"

    row_pt(r)     = join([fmt(data_c[r, j], data_b[r, j]) for j in perm], " &")
    fmt_agg(r_t)  = r_t === nothing ? raw"$-$" : fmt(data_tot[r_t, 2], data_tot[r_t, 1])
    row(lab, r_pt, r_t) = "$lab &" * row_pt(r_pt) * " &" * fmt_agg(r_t)

    # Row selections (shared row index for per-type and aggregated matrices).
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
        \begin{tabular}{lccccc}\toprule
        Statistic &\multicolumn{2}{c}{Men} &\multicolumn{2}{c}{Women} &Aggregated \\\cmidrule{2-5}
        &Unskilled &Skilled &Unskilled &Skilled & \\\midrule
        \multicolumn{6}{c}{Labor Market States (Proportions)} \\ \midrule
        %$(r_np) \\
        %$(r_u)  \\
        %$(r_e)  \\
        %$(r_se) \\ \midrule
        \multicolumn{6}{c}{Accepted Wage for Employees (in US\$ per hour)} \\ \midrule
        %$(r_mw) \\
        %$(r_sw) \\ \midrule
        \multicolumn{6}{c}{Accepted Earnings for Self-Employees (in US\$ per hour)} \\ \midrule
        %$(r_my) \\
        %$(r_sy) \\ \midrule
        \multicolumn{6}{c}{Mean Durations (in months)} \\ \midrule
        %$(r_du) \\
        %$(r_de) \\
        %$(r_ds) \\ \midrule
        \multicolumn{6}{c}{Lifetime Income (in US\$ per hour)} \\ \midrule
        %$(r_ml) \\
        %$(r_sl) \\
        \bottomrule
        \end{tabular}
        \begin{tablenotes}
        \small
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
    # Row layouts in `notes/counterfactual_outcomes.md`.
    #
    # Cells: "value (ratio)", ratio = no-SE / benchmark.

    perm = [2, 1, 4, 3]

    fmt(c, b) = (isnan(c) || isnan(b) || b == 0.0) ? raw"$-$" :
                "$(round(c, digits=dec)) ($(round(c/b, digits=2)))"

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
        \small
        \item \textsc{Note:} Each cell shows the counterfactual (no self-employment) value and, in parentheses, its ratio to the benchmark value. ``Excl. U'' excludes unemployed workers from the cross-sectional income distribution. Inequality ratios $P_{90}/P_{10}$, $P_{90}/P_{50}$, and $P_{50}/P_{10}$ are computed as the mean of the top tail divided by the mean of the bottom tail (not strict quantile ratios).
        \end{tablenotes}
        \end{threeparttable}
    \end{table}
    """

    write(io, table)
    close(io)

end