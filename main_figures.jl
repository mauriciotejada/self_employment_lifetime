# ==================================================================== #
# main_figures.jl
#
# Purpose
# -------
# Plot the empirical earnings distributions for each worker type,
# distinguishing employees (E) from self-employed (SE) workers. One
# kernel-density figure is produced per type, overlaying the E and SE
# densities on a common axis.
#
# Inputs
# ------
# - Cross-sectional data returned by `read_data()`. For each type `i`,
#   `data[i].cs` is a matrix whose first column is the labor-market
#   state (1 = unemployed, 2 = employed, 3 = self-employed) and whose
#   second column is the earnings (wage if E, profit if SE).
#
# Worker-type index (matches `read_data()`):
#   1 = m_usk  (Male,   Unskilled)
#   2 = m_sk   (Male,   Skilled)
#   3 = w_usk  (Female, Unskilled)
#   4 = w_sk   (Female, Skilled)
#
# Outputs
# -------
# Four PDFs written to `res/plots/`:
#   - usk_m_income.pdf  (m_usk,  x ∈ [0, 15])
#   - sk_m_income.pdf   (m_sk,   x ∈ [0, 30])
#   - usk_w_income.pdf  (w_usk,  x ∈ [0, 15])
#   - sk_w_income.pdf   (w_sk,   x ∈ [0, 30])
#
# Notes
# -----
# - Unemployed observations (state == 1.0) are filtered out before
#   plotting; only E (state == 2.0) and SE (state == 3.0) densities are
#   drawn.
# - Skilled types use a wider x-axis (0–30) than unskilled types (0–15)
#   to accommodate the heavier right tail in skilled earnings.
# ==================================================================== #

using DelimitedFiles
using OccupationalChoiceInequality
using CairoMakie

# Reading data
data = read_data()

# ------------------------------------------------------------------ #
# Cross - sections 
# ------------------------------------------------------------------ #

m_usk = data[1].cs[:,1:2]
m_sk  = data[2].cs[:,1:2]
w_usk = data[3].cs[:,1:2]
w_sk  = data[4].cs[:,1:2]

# Distribution plot function
function plot_distributions(var_to_plot, var_to_filter, file_name, xmin, xmax)

    fig = Figure(size = (1000, 1000),
                fontsize = 23)
    ax1 = Axis(fig[1,1])

    density!(ax1, var_to_plot[(var_to_filter .== 2.0)]; 
    color = (:green, 0.2), strokecolor = :green, strokewidth = 3, strokearound = true,
    label = "Employment")

    density!(ax1, var_to_plot[(var_to_filter .== 3.0)]; 
    color = (:purple, 0.2), strokecolor = :purple, strokewidth = 3, strokearound = true,
    label = "Self-employment")

    xlims!(ax1, [xmin, xmax])

    #ax1.xlabel = var_label
    ax1.ylabel = "Density"

    axislegend(ax1, position = :rt, orientation = :vertical)

    save(file_name, fig, px_per_unit = 2) 

end

# ------------------------------------------------------------------ #
# Plots
# ------------------------------------------------------------------ #

plot_distributions(m_usk[m_usk[:,1] .> 1.0, 2], 
                m_usk[m_usk[:,1] .> 1.0, 1],
                "res/plots/usk_m_income.pdf", 0.0, 15.0)

plot_distributions(m_sk[m_sk[:,1] .> 1.0, 2], 
                m_sk[m_sk[:,1] .> 1.0, 1],
                "res/plots/sk_m_income.pdf", 0.0, 30.0)

plot_distributions(w_usk[w_usk[:,1] .> 1.0, 2], 
                w_usk[w_usk[:,1] .> 1.0, 1],
                "res/plots/usk_w_income.pdf", 0.0, 15.0)

plot_distributions(w_sk[w_sk[:,1] .> 1.0, 2], 
                w_sk[w_sk[:,1] .> 1.0, 1],
                "res/plots/sk_w_income.pdf", 0.0, 30.0)